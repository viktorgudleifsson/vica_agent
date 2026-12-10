import shlex

from fastmcp import FastMCP
from fastmcp.tools import tool
from minisweagent import Environment
from pathlib import Path

"""
FastMCP reference:
https://gofastmcp.com/
https://gofastmcp.com/docs/getting-started/quickstart
"""

"""
Notes: 
    - Docstrings, as well as types and descriptions of args will be included in JSON tool description.
    - `shlex.quote` is used to escape strings so that the environment's shell interprets them as single, literal
    arguments. This prevents arguments in model output from being interpreted as additional commands.
    - The ViCaTools class primarily serves as a way to make the SWE-bench task instance Docker env visible to the
    MCP tools without interfering with the MCP tool schema (i.e., ensures that 'env' is not visible as a tool arg).
"""


class ViCaTools:
    def __init__(self, env: Environment):
        self.env = env
        self.root = "."
    
    #Used to get path and make sure path is within testbed
    def get_path(self, path: str):
        if path[0]==".":
            target=path
        else:
            target = f"{self.root}/{path}"
        
        if not Path(target).resolve().is_relative_to(Path(self.root).resolve()):
            raise ValueError
        else:
            return target
    
    @tool
    def test_tool(self, test_arg: str) -> str:
        """
        Test MCP communication and environment execution of 'echo' command.

        Args:
            test_arg: The text to echo within the environment.

        Returns:
            A confirmation message containing the provided text and the output from the environment.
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
    def look(self, path: str=".") -> str:
        """
        Checks current directory using 'ls'
        
        Args:
            path: which path to check current directory for
        
        Returns:
            What the current directory contains.
        """
        try:
            target = self.get_path(path)
        except:
            return f"That path is outside your repository! Please select a viable path"
        
        ls_result = self.env.execute({
            "command": f"ls -- {target}"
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
            path: what directory to look in or file to search
            search_term: A string or regex to search for
    
        Returns:
            The results of the search
        """
        try:
            target = self.get_path(path)
        except:
            return f"That path is outside your repository! Please select a viable path"
        
        grep_command = f"grep -Rn {search_term}  {target}"
        
        if file_types:
            for file_type in file_types:
                grep_command += f" --include={file_type}"
        
        grep_result = self.env.execute({
            "command": grep_command
        })
        
        return f"grep output: {grep_result['output']}"

    # @tool
    # def write_file(self, file_path: str, text: str) -> str:
        

def create_mcp_server(env: Environment) -> FastMCP:
    """
    Create an MCP server with a set of specified tools.

    Returns:
        A new MCP server with specified tools.
    """
    mcp = FastMCP("ViCa MCP Server")

    tools = ViCaTools(env)
    mcp.add_tool(tools.test_tool)
    mcp.add_tool(tools.look)
    mcp.add_tool(tools.search_files)
    # Add more tools

    return mcp
