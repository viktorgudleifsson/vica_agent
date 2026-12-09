from fastmcp import Client, FastMCP


def create_mcp_client(server: FastMCP) -> Client:
    """
    Create an MCP client for the specified MCP server.

    Args:
        server: The MCP server to communicate with.

    Returns:
        A new MCP client configured to use the specified server.
    """
    return Client(server)


async def discover_tools(client: Client):
    """
    Discover available tools registered with the MCP server.

    Args:
        client: The MCP client used to communicate with the server.

    Returns:
        A list of available MCP tool definitions, including their
        names, descriptions, and schemas.
    """
    async with client:
        return await client.list_tools()


def mcp_tools_to_openai(tools: list) -> list[dict]:
    """
    Convert MCP tool definitions into OpenAI-compatible tool definitions.

    Args:
        tools: A list of MCP tool definitions (returned during tool discovery).

    Returns:
        A list of OpenAI-compatible tool definitions containing
        function names, descriptions, and parameter schemas.
    """
    return [
        {
            "type": "function",
            "function": {
                "name": tool.name,
                "description": tool.description,
                "parameters": tool.input_schema,
            },
        }
        for tool in tools
    ]


async def execute_mcp_actions(client: Client, actions: list[dict]) -> list[dict]:
    """Execute MCP tool calls and return their results as agent observations."""
    outputs = []

    async with client:
        for action in actions:
            result = await client.call_tool(
                action["name"],
                action["arguments"],
                raise_on_error=False,
            )

            outputs.append({
                "output": str(result.data) if not result.is_error else str(result.content),
                "returncode": 1 if result.is_error else 0,
                "exception_info": str(result.content) if result.is_error else "",
            })

    return outputs
