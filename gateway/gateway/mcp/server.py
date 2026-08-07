"""MCP stdio server (Phase 9)."""

import asyncio
import os
from typing import Any

import structlog
from mcp.server.stdio import stdio_server
from mcp.types import Tool, TextContent

from mcp.server import Server

from .handlers import (
    handle_explain_architecture,
    handle_get_context,
    handle_search_codebase,
    handle_validate_change,
    handle_record_action,
)
from .middleware import with_logging
from .tools import get_tools

import sys
import logging

logging.basicConfig(stream=sys.stderr, level=logging.INFO)
structlog.configure(
    processors=[
        structlog.stdlib.add_logger_name,
        structlog.stdlib.add_log_level,
        structlog.stdlib.PositionalArgumentsFormatter(),
        structlog.processors.TimeStamper(fmt="iso"),
        structlog.processors.StackInfoRenderer(),
        structlog.processors.format_exc_info,
        structlog.dev.ConsoleRenderer()
    ],
    wrapper_class=structlog.stdlib.BoundLogger,
    logger_factory=structlog.stdlib.LoggerFactory(),
    cache_logger_on_first_use=True,
)
logger = structlog.get_logger(__name__)

async def main():
    """Run the MCP server."""
    server = Server("context-gateway")

    @server.list_tools()
    async def list_tools() -> list[Tool]:
        """List available tools."""
        logger.info("Listing tools")
        return get_tools()

    @server.call_tool()
    async def call_tool(name: str, arguments: dict[str, Any]) -> list[TextContent]:
        """Call a tool."""
        logger.info("Calling tool", tool_name=name, arguments=arguments)
        _verify_mcp_api_key(arguments)

        if name == "get_context":
            result = await with_logging(name, arguments, handle_get_context)
        elif name == "search_codebase":
            result = await with_logging(name, arguments, handle_search_codebase)
        elif name == "explain_architecture":
            result = await with_logging(name, arguments, handle_explain_architecture)
        elif name == "validate_change":
            result = await with_logging(name, arguments, handle_validate_change)
        elif name == "record_action":
            result = await with_logging(name, arguments, handle_record_action)
        else:
            raise ValueError(f"Unknown tool: {name}")
            
        return [TextContent(type="text", text=str(result))]

    async with stdio_server() as (read_stream, write_stream):
        logger.info("Starting MCP server")
        await server.run(
            read_stream,
            write_stream,
            server.create_initialization_options()
        )

def _verify_mcp_api_key(arguments: dict[str, Any]) -> None:
    """Require a RIP API key for MCP calls when API keys are configured."""
    configured = {
        key.strip()
        for key in os.getenv("RIP_API_KEYS", "").split(",")
        if key.strip()
    }
    if not configured:
        return
    provided = str(arguments.pop("api_key", "") or "")
    if provided not in configured:
        raise PermissionError("Invalid or missing api_key for Context Gateway MCP tool call")


if __name__ == "__main__":
    asyncio.run(main())
