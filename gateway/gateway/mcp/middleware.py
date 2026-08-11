"""Lightweight MCP request middleware helpers."""

from __future__ import annotations

from collections.abc import Awaitable, Callable
from typing import Any

import structlog

logger = structlog.get_logger(__name__)

ToolHandler = Callable[[dict[str, Any]], Awaitable[str]]


import time

async def with_logging(tool_name: str, arguments: dict[str, Any], handler: ToolHandler) -> str:
    """Run a tool handler with consistent structured logging."""
    start_time = time.time()
    logger.info(f">>> MCP TOOL REQUEST: {tool_name}", inputs=arguments)
    try:
        result = await handler(arguments)
        duration = round(time.time() - start_time, 3)
        logger.info(f"<<< MCP TOOL RESPONSE: {tool_name}", 
            duration_sec=duration,
            bytes=len(result),
            output=result
        )
        return result
    except Exception as exc:
        duration = round(time.time() - start_time, 3)
        logger.exception(f"!!! MCP TOOL FAILED: {tool_name}", 
            duration_sec=duration,
            error=str(exc)
        )
        raise
