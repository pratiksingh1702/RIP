"""Lightweight MCP request middleware helpers."""

from __future__ import annotations

from collections.abc import Awaitable, Callable
from typing import Any

import structlog

logger = structlog.get_logger(__name__)

ToolHandler = Callable[[dict[str, Any]], Awaitable[str]]


import time
import sys
import json

async def with_logging(tool_name: str, arguments: dict[str, Any], handler: ToolHandler) -> str:
    """Run a tool handler with consistent structured logging."""
    start_time = time.time()
    
    # Visual CLI Banner for Request
    sys.stderr.write(f"\n{'='*80}\n")
    sys.stderr.write(f"🟢 [MCP REQUEST INCOMING] Tool: {tool_name}\n")
    sys.stderr.write(f"📥 Inputs: {json.dumps(arguments, indent=2)}\n")
    sys.stderr.write(f"{'='*80}\n")
    sys.stderr.flush()
    
    logger.info(f">>> MCP TOOL REQUEST: {tool_name}", inputs=arguments)
    try:
        result = await handler(arguments)
        duration = round(time.time() - start_time, 3)
        
        # Visual CLI Banner for Response
        sys.stderr.write(f"\n{'-'*80}\n")
        sys.stderr.write(f"✅ [MCP REQUEST COMPLETE] Tool: {tool_name} | Duration: {duration}s\n")
        
        # Truncate output for the terminal banner to avoid flooding, but show enough to be useful
        display_out = str(result)
        if len(display_out) > 1000:
            display_out = display_out[:1000] + "\n... [TRUNCATED FOR TERMINAL] ..."
            
        sys.stderr.write(f"📤 Output preview:\n{display_out}\n")
        sys.stderr.write(f"{'='*80}\n\n")
        sys.stderr.flush()
        
        logger.info(f"<<< MCP TOOL RESPONSE: {tool_name}", 
            duration_sec=duration,
            bytes=len(result),
            output=result
        )
        return result
    except Exception as exc:
        duration = round(time.time() - start_time, 3)
        
        # Visual CLI Banner for Error
        sys.stderr.write(f"\n{'='*80}\n")
        sys.stderr.write(f"❌ [MCP REQUEST FAILED] Tool: {tool_name} | Duration: {duration}s\n")
        sys.stderr.write(f"⚠️ Error: {str(exc)}\n")
        sys.stderr.write(f"{'='*80}\n\n")
        sys.stderr.flush()
        
        logger.exception(f"!!! MCP TOOL FAILED: {tool_name}", 
            duration_sec=duration,
            error=str(exc)
        )
        raise
