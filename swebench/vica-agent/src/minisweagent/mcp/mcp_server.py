from fastmcp import FastMCP
from fastmcp.tools import tool

"""
FastMCP reference:
https://gofastmcp.com/
https://gofastmcp.com/docs/getting-started/quickstart
"""

# Note: Docstrings, as well as types and descriptions of args will be included in JSON tool description.

@tool
def test_tool(test_arg: str) -> str:
    """
    Test MCP communication.
    
    Args:
        test_arg: The text to echo back.

    Returns:
        A confirmation message containing the provided text.
    """
    return f"MCP test tool received arg {test_arg}."

@tool
def test_tool2(test_arg2: str) -> str:
    """
    Test MCP communication 2.
    
    Args:
        test_arg2: The text to echo back for the second test.

    Returns:
        A confirmation message containing the provided text 2.


    """
    return f"MCP test tool 2 received arg {test_arg2}."


def create_mcp_server() -> FastMCP:
    """
    Create an MCP server with a set of specified tools.

    Returns:
        A new MCP server with specified tools.
    """
    mcp = FastMCP("ViCa MCP Server")

    mcp.add_tool(test_tool)
    mcp.add_tool(test_tool2)
    # Add more tools
    
    return mcp