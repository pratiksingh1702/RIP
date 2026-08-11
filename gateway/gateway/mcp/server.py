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

class DualLogger:
    def __init__(self, filepath="mcp_debug.log"):
        self.filepath = filepath
        
    def write(self, message):
        sys.stderr.write(message)
        sys.stderr.flush()
        try:
            with open(self.filepath, "a", encoding="utf-8") as f:
                f.write(message)
        except Exception:
            pass

    def flush(self):
        sys.stderr.flush()

dual_output = DualLogger()

# Setup standard library root logger to capture all core gateway loggers
root_logger = logging.getLogger()
root_logger.setLevel(logging.INFO)
for h in list(root_logger.handlers):
    root_logger.removeHandler(h)

handler = logging.StreamHandler(dual_output)
formatter = logging.Formatter("%(asctime)s [%(levelname)-8s] %(name)s: %(message)s", datefmt="%Y-%m-%dT%H:%M:%SZ")
handler.setFormatter(formatter)
root_logger.addHandler(handler)

structlog.configure(
    processors=[
        structlog.processors.add_log_level,
        structlog.stdlib.PositionalArgumentsFormatter(),
        structlog.processors.TimeStamper(fmt="iso"),
        structlog.processors.StackInfoRenderer(),
        structlog.processors.format_exc_info,
        structlog.dev.ConsoleRenderer()
    ],
    wrapper_class=structlog.make_filtering_bound_logger(logging.INFO),
    logger_factory=structlog.PrintLoggerFactory(file=dual_output),
    cache_logger_on_first_use=True,
)
logger = structlog.get_logger(__name__)

async def main():
    """Run the MCP server."""
    server = Server("context-gateway")

    tools = get_tools()
    tool_names = [t.name for t in tools]

    logger.info("================================================================================")
    logger.info("CONTEXT GATEWAY MCP SERVER INITIALIZING")
    logger.info("================================================================================")
    logger.info("Process Info", pid=os.getpid(), cwd=os.getcwd(), python_version=sys.version.split()[0])
    logger.info("API Key Auth", required=bool(os.getenv("RIP_API_KEYS")))
    logger.info("Registered MCP Tools", count=len(tools), tools=tool_names)
    for tool in tools:
        logger.info(f"  - Tool: {tool.name}", description=tool.description.split('.')[0] if tool.description else "")

    @server.list_tools()
    async def list_tools() -> list[Tool]:
        """List available tools."""
        logger.info(">>> MCP LIST_TOOLS REQUEST RECEIVED")
        return get_tools()

    @server.call_tool()
    async def call_tool(name: str, arguments: dict[str, Any]) -> list[TextContent]:
        """Call a tool."""
        logger.info(">>> MCP CALL_TOOL REQUEST RECEIVED", tool=name, args=arguments)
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
        logger.info("================================================================================")
        logger.info("MCP SERVER READY & LISTENING FOR JSON-RPC REQUESTS ON STDIO")
        logger.info("================================================================================")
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
