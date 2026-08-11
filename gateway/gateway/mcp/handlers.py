"""MCP tool handlers."""

from typing import Any

import structlog

from gateway.core.pipeline import GatewayPipeline
from gateway.core.sources.rip_client import RIPSource

logger = structlog.get_logger(__name__)

pipeline = GatewayPipeline()


async def handle_get_context(arguments: dict[str, Any]) -> str:
    """Handle get_context tool call."""
    try:
        task = arguments["task"]
        max_tokens = arguments.get("max_tokens", 12000)
        role = arguments.get("role", "developer")
        mode = arguments.get("mode", "auto")

        logger.info("[get_context] Executing context retrieval", task=task, max_tokens=max_tokens, role=role, mode=mode)

        result = await pipeline.get_context(task, max_tokens, role, effort=mode)

        logger.info(
            "[get_context] Pipeline completed",
            intent=result.intent,
            domain=result.domain,
            session_id=result.session_id,
            tokens_used=result.tokens_used,
            conflicts_count=len(result.conflicts or []),
            warnings_count=len(result.warnings or []),
            context_items_count=len(result.context or [])
        )

        output = [
            f"## Context for: {task[:100]}",
            f"Intent: {result.intent} | Domain: {result.domain}",
            f"Session ID: {result.session_id}",
            f"Tokens used: {result.tokens_used}",
            "",
        ]

        if result.conflicts:
            output.append("### Active Conflicts:")
            for conflict in result.conflicts:
                files = ", ".join(conflict.get("overlapping_files", []))
                output.append(
                    f"- {conflict.get('agent_type', 'agent')} session "
                    f"{conflict.get('session_id')} overlaps: {files}"
                )
            output.append("")

        if result.warnings:
            output.append("### Source Warnings:")
            for warning in result.warnings:
                output.append(f"- {warning}")
            output.append("")

        output.append("### Context Items:")
        for index, item in enumerate(result.context, 1):
            output.append(f"{index}. [{item.source}/{item.query_type}] (Score: {item.score:.2f})")
            output.append(item.content)
            output.append("")

        final_text = "\n".join(output)
        logger.info("[get_context] Successfully formatted response payload", output_length=len(final_text))
        return final_text

    except Exception as e:
        logger.error("[get_context] Exception occurred during context retrieval", error=str(e), exc_info=True)
        return f"Error retrieving context: {str(e)}"


async def handle_search_codebase(arguments: dict[str, Any]) -> str:
    """Handle search_codebase tool call."""
    try:
        query = arguments["query"]
        limit = arguments.get("limit", 10)

        logger.info("[search_codebase] Executing codebase search", query=query, limit=limit)

        rip = RIPSource()
        response = await rip.query("search", {"query": query, "limit": limit})

        logger.info("[search_codebase] RIP response received", success=response.success, content_length=len(response.content or ""))

        if response.success:
            return response.content
        return f"Search failed: {response.error}"
    except Exception as e:
        logger.error("[search_codebase] Exception occurred", error=str(e), exc_info=True)
        return f"Error searching codebase: {str(e)}"


async def handle_explain_architecture(arguments: dict[str, Any]) -> str:
    """Handle explain_architecture tool call."""
    try:
        topic = arguments["topic"]

        logger.info("[explain_architecture] Requesting architecture explanation", topic=topic)

        rip = RIPSource()
        response = await rip.query("architecture", {"topic": topic})

        logger.info("[explain_architecture] RIP response received", success=response.success, content_length=len(response.content or ""))

        if response.success:
            return "\n".join([f"## Architecture: {topic}", "", response.content])
        return f"Architecture explanation failed: {response.error}"
    except Exception as e:
        logger.error("[explain_architecture] Exception occurred", error=str(e), exc_info=True)
        return f"Error explaining architecture: {str(e)}"


async def handle_validate_change(arguments: dict[str, Any]) -> str:
    """Handle validate_change tool call."""
    try:
        diff = arguments["diff"]
        files = arguments.get("files")

        logger.info("[validate_change] Validating change diff", diff_preview=diff[:100], files=files)

        rip = RIPSource()
        response = await rip.query("impact", {"diff": diff, "files": files})

        logger.info("[validate_change] RIP response received", success=response.success)

        output = ["## Change Validation"]
        if response.success:
            output.append(response.content)
        else:
            output.append(f"Validation failed: {response.error}")

        return "\n".join(output)
    except Exception as e:
        logger.error("[validate_change] Exception occurred", error=str(e), exc_info=True)
        return f"Error validating change: {str(e)}"


async def handle_record_action(arguments: dict[str, Any]) -> str:
    """Handle record_action tool call."""
    try:
        ws = arguments.get("workspace_id", "default")
        category = arguments["category"]
        summary = arguments["summary"]
        query = arguments.get("query")
        files_changed = arguments.get("files_changed")

        logger.info("[record_action] Recording workspace action", workspace_id=ws, category=category, summary=summary, query=query, files_changed=files_changed)

        from gateway.core.workspace.memory import get_workspace_memory
        
        entry_id = await get_workspace_memory().record(
            workspace_id=ws,
            category=category,
            summary=summary,
            query=query,
            files_changed=files_changed
        )
        logger.info("[record_action] Action recorded successfully", memory_id=entry_id)

        import json
        return json.dumps({
            "status": "success", 
            "memory_id": entry_id, 
            "message": "Action permanently recorded to workspace memory."
        })
    except Exception as e:
        logger.error("[record_action] Exception occurred", error=str(e), exc_info=True)
        return f"Error recording action: {str(e)}"

