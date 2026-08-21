"""Unit tests for AI Developer Context OS."""

import pytest
from pathlib import Path
from memory.conflict import ConflictDetector
from memory.compressor import ContextCompressor
from memory.store import MemoryStore


def test_memory_store_and_conflict_detection(tmp_path: Path):
    db_path = tmp_path / "test_memory.db"
    store = MemoryStore(db_path=db_path)
    detector = ConflictDetector(store=store)
    compressor = ContextCompressor()

    # 1. Add Memory
    entry_id = store.add_memory(
        title="Test ADR",
        category="adr",
        content="Test content for database migration",
        affected_files=["db/migration.py"],
    )
    assert entry_id.startswith("mem_")
    assert len(store.get_all_memories()) == 1

    # 2. Start Active Session
    sess_id = store.start_session(
        agent_name="claude_code",
        developer_name="Pratik",
        task_description="Refactoring Auth",
        stated_intent="Updating auth tokens",
        files_accessed=["core/auth.py", "server/main.py"],
    )
    assert sess_id.startswith("sess_")
    assert len(store.get_active_sessions()) == 1

    # 3. Detect Conflict on Overlapping File
    conflicts = detector.detect_conflicts(["core/auth.py", "other/file.py"])
    assert len(conflicts) == 1
    assert conflicts[0].file_path == "core/auth.py"
    assert conflicts[0].risk_level == "HIGH"
    assert conflicts[0].stated_intent == "Updating auth tokens"

    # 4. Token Compression
    mems = store.get_all_memories()
    packed, used, saved = compressor.pack_memories(mems, token_budget=500)
    assert len(packed) == 1
    assert used > 0

    # 5. End Session
    store.end_session(sess_id)
    assert len(store.get_active_sessions()) == 0
    assert len(detector.detect_conflicts(["core/auth.py"])) == 0
