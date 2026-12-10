import shlex

from fastmcp import FastMCP
from fastmcp.tools import tool
from minisweagent import Environment


"""
FastMCP reference: https://gofastmcp.com/
https://gofastmcp.com/docs/getting-started/quickstart
"""

"""
Notes: 
    - Docstrings, as well as types and descriptions of args will be included in
      JSON tool description.
    - `shlex.quote` is used to escape strings so that the environment's shell
      interprets them as single, literal
    arguments. This prevents arguments in model output from being interpreted as
    additional commands. - The ViCaTools class primarily serves as a way to make
    the SWE-bench task instance Docker env visible to the MCP tools without
    interfering with the MCP tool schema (i.e., ensures that 'env' is not
    visible as a tool arg).
"""


class ViCaTools:
    def __init__(self, env: Environment):
        self.env = env

    @tool
    def test_tool(self, test_arg: str) -> str:
        """Test MCP communication and environment execution of 'echo' command.

        Args:
            test_arg: The text to echo within the environment.

        Returns:
            A confirmation message containing the provided text and the output
            from the environment.
        """
        echo_result = self.env.execute({
            "command": f"echo {shlex.quote(test_arg)}"
        })

        ls_result = self.env.execute({
            "command": f"ls -- ."
        })

        return (
            f"MCP Test tool: MCP test tool received arg {test_arg}.\n"
            f"MCP Test tool: Environment echo output: {echo_result['output']}\n"
            f"MCP Test tool: Environment ls output: {ls_result['output']}"
        )

    @tool
    def list_directory(self, path: str = ".") -> str:
        """List contents of a directory.

        Args:
            path: Path to list contents of, relative to the repository root
            (/testbed).

        Returns:
            What the current directory contains.
        """

        ls_result = self.env.execute({
            "command": f"ls -- {path}"
        })

        return f"ls output: {ls_result['output']}"

    @tool
    def search_files(self,
                     path: str,
                     search_term: str,
                     file_types: list[str] = []) -> str:
        """
        Searches a directory or file for a certain search term.

        Args:
            path: what directory to look in or file to search search_term: A
            string or regex to search for

        Returns:
            The results of the search
        """

        grep_command = f"grep -Rn {search_term}  {path}"

        if file_types:
            for file_type in file_types:
                grep_command += f" --include={file_type}"

        grep_result = self.env.execute({
            "command": grep_command
        })

        return f"grep output: {grep_result['output']}"

    # @tool def write_file(self, file_path: str, text: str) -> str:

    @tool
    def submit_patch(self, paths: list[str]) -> str:
        """Submit the current repository changes as the final patch.
        The repair agent calls this tool when it is completed with the repair
        attempt.

        <CRITICAL> Submission terminates the task. The agent CAN NOT continue
        reading, editing, or testing after submission. </CRITICAL>

        Args:
            paths: Paths to modified files to include in the patch, relative to
            the repository root (/testbed).

        Returns:
            The Git diff containing the submitted changes, only for internal
            submission handling. No result is returned to the agent.
        """
        result = self.env.execute(
            {"command": "git diff -- " + " ".join(shlex.quote(path) for path in paths)})

        if result['returncode'] != 0:
            raise RuntimeError(
                f"Error when submitting patch: {result['output']}")

        return result['output']


def create_mcp_server(env: Environment) -> FastMCP:
    """Create an MCP server with a set of specified tools.

    Returns:
        A new MCP server with specified tools.
    """
    mcp = FastMCP("ViCa MCP Server")

    tools = ViCaTools(env)
    mcp.add_tool(tools.test_tool)
    mcp.add_tool(tools.submit_patch)
    # Add more tools

    return mcp
