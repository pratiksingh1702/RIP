import pytest
import json
from unittest.mock import AsyncMock, patch, MagicMock
from gateway.mcp.handlers import (
    handle_get_context,
    handle_search_codebase,
    handle_explain_architecture,
    handle_validate_change,
    handle_record_action,
)
from gateway.core.pipeline import ContextPackage
from gateway.server.schemas.common import ContextItem

@pytest.fixture
def mock_pipeline():
    with patch("gateway.mcp.handlers.pipeline") as mock:
        yield mock

@pytest.fixture
def mock_memory():
    with patch("gateway.core.workspace.memory.get_workspace_memory") as mock:
        memory_instance = AsyncMock()
        mock.return_value = memory_instance
        yield memory_instance

@pytest.fixture
def mock_rip():
    with patch("gateway.mcp.handlers.RIPSource") as mock:
        rip_instance = AsyncMock()
        mock.return_value = rip_instance
        yield rip_instance


@pytest.mark.asyncio
async def test_get_context_happy_path(mock_pipeline):
    mock_pipeline.get_context = AsyncMock(return_value=ContextPackage(
        task="Test task",
        intent="investigation",
        domain="general",
        session_id="test-session-123",
        tokens_used=150,
        conflicts=[],
        warnings=[],
        context=[
            ContextItem(source="code_ast", query_type="find", content="def test(): pass", score=0.95, metadata={})
        ]
    ))
    
    result = await handle_get_context({"task": "Test task", "mode": "fast"})
    
    # Verify mock was called correctly
    mock_pipeline.get_context.assert_called_once_with("Test task", 12000, "developer", effort="fast")
    
    # Verify formatting
    assert "## Context for: Test task" in result
    assert "Intent: investigation" in result
    assert "Tokens used: 150" in result
    assert "1. [code_ast/find]" in result
    assert "def test(): pass" in result

@pytest.mark.asyncio
async def test_get_context_with_conflicts_and_warnings(mock_pipeline):
    mock_pipeline.get_context = AsyncMock(return_value=ContextPackage(
        task="Test task",
        intent="investigation",
        domain="general",
        session_id="123",
        tokens_used=0,
        conflicts=[{"agent_type": "coding", "session_id": "abc", "overlapping_files": ["main.py"]}],
        warnings=["Source timeout: jira"],
        context=[]
    ))
    result = await handle_get_context({"task": "Test task"})
    
    assert "### Active Conflicts:" in result
    assert "coding session abc overlaps: main.py" in result
    assert "### Source Warnings:" in result
    assert "Source timeout: jira" in result

@pytest.mark.asyncio
async def test_get_context_exception_handling(mock_pipeline):
    mock_pipeline.get_context.side_effect = Exception("Database connection failed")
    
    result = await handle_get_context({"task": "Crash me"})
    assert "Error retrieving context: Database connection failed" in result

@pytest.mark.asyncio
async def test_get_context_missing_task_key():
    # If the LLM omits the required 'task' argument, it should raise KeyError
    # which is caught by the broad Exception handler
    result = await handle_get_context({"mode": "auto"})
    assert "Error retrieving context" in result
    assert "task" in result

@pytest.mark.asyncio
async def test_record_action_happy_path(mock_memory):
    mock_memory.record.return_value = "mem-uuid-123"
    
    result = await handle_record_action({
        "workspace_id": "test-ws",
        "category": "execution",
        "summary": "Fixed a bug",
        "query": "fix bug",
        "files_changed": ["main.py"]
    })
    
    mock_memory.record.assert_called_once_with(
        workspace_id="test-ws",
        category="execution",
        summary="Fixed a bug",
        query="fix bug",
        files_changed=["main.py"]
    )
    
    assert "success" in result
    assert "mem-uuid-123" in result

@pytest.mark.asyncio
async def test_record_action_exception_handling(mock_memory):
    mock_memory.record.side_effect = Exception("Storage full")
    
    result = await handle_record_action({"category": "execution", "summary": "fail"})
    assert "Error recording action: Storage full" in result


# --- Repetitive memory save-and-get edge case ---
@pytest.mark.asyncio
async def test_record_and_retrieve_memory_flow():
    # We will simulate the developer POV: saving an action, then getting context which searches memory.
    # Since handlers rely on singletons, we can inject an in-memory list.
    storage = []
    
    async def fake_record(**kwargs):
        entry_id = f"mem-{len(storage)}"
        storage.append({"id": entry_id, **kwargs})
        return entry_id
        
    async def fake_get_context(*args, **kwargs):
        # Simulate pipeline hitting memory
        return ContextPackage(
            task="Retrieve",
            intent="memory",
            domain="general",
            session_id="1",
            tokens_used=10,
            conflicts=[],
            warnings=[],
            context=[
                ContextItem(
                    source="workspace_memory", 
                    query_type="search", 
                    content=f"Memory: {item['summary']}", 
                    score=1.0, 
                    metadata={}
                ) for item in storage
            ]
        )
        
    with patch("gateway.core.workspace.memory.get_workspace_memory") as mock_mem, \
         patch("gateway.mcp.handlers.pipeline.get_context", new_callable=AsyncMock) as mock_pipeline:
         
        mock_mem.return_value.record = AsyncMock(side_effect=fake_record)
        mock_pipeline.side_effect = fake_get_context
        
        # Developer records action 1
        res1 = await handle_record_action({"category": "execution", "summary": "Fixed login page"})
        assert "success" in res1
        
        # Developer records action 2
        res2 = await handle_record_action({"category": "decision", "summary": "Chose SQLite for tests"})
        assert "success" in res2
        
        # Developer asks for context
        result = await handle_get_context({"task": "What did I do today?"})
        
        assert "Memory: Fixed login page" in result
        assert "Memory: Chose SQLite for tests" in result
        assert len(storage) == 2

@pytest.mark.asyncio
async def test_search_codebase_success(mock_rip):
    mock_rip.query.return_value = MagicMock(success=True, content="def search(): pass", error=None)
    result = await handle_search_codebase({"query": "search"})
    assert "def search(): pass" in result

@pytest.mark.asyncio
async def test_search_codebase_failure(mock_rip):
    mock_rip.query.return_value = MagicMock(success=False, content="", error="Timeout")
    result = await handle_search_codebase({"query": "search"})
    assert "Search failed: Timeout" in result

@pytest.mark.asyncio
async def test_explain_architecture_success(mock_rip):
    mock_rip.query.return_value = MagicMock(success=True, content="Architecture block", error=None)
    result = await handle_explain_architecture({"topic": "gateway"})
    assert "## Architecture: gateway" in result
    assert "Architecture block" in result

@pytest.mark.asyncio
async def test_validate_change_success(mock_rip):
    mock_rip.query.return_value = MagicMock(success=True, content="No breaking changes", error=None)
    result = await handle_validate_change({"diff": "+ print('hello')"})
    assert "## Change Validation" in result
    assert "No breaking changes" in result
