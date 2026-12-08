from fastmcp import FastMCP
from fastmcp.tools import tool

"""
FastMCP reference:
https://gofastmcp.com/
https://gofastmcp.com/docs/getting-started/quickstart
"""


@tool
def test_tool(test_arg: str) -> str:
    """Test MCP communication."""
    return f"MCP test tool received arg {test_arg}."


def create_mcp_server() -> FastMCP:
    mcp = FastMCP("ViCa MCP Server")
    mcp.add_tool(test_tool)
    
    return mcp