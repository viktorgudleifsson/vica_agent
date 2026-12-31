import json

from fastmcp import FastMCP
from fastmcp.tools import tool
from fastmcp.exceptions import ToolError
from minisweagent.environments.docker import DockerEnvironment

from shlex import quote
from textwrap import dedent

from .test_commands import REPO_TEST_COMMAND_KEYS, TEST_COMMAND_VALUES

"""
FastMCP reference: https://gofastmcp.com/
https://gofastmcp.com/docs/getting-started/quickstart
"""

"""
Notes:
    - Docstrings, as well as types and descriptions of args will be included in
      JSON tool description. This requires the docstrings to be properly
      formatted. This module follows Google's docstring style.
    - The `quote(str)`-call is used to escape strings so that the environment's
      shell interprets them as single, literal arguments. This prevents
      arguments in model output from being interpreted as additional commands.
      - The ViCaTools class primarily serves as a way to make the SWE-bench task
      instance Docker env visible to the MCP tools without interfering with the
      MCP tool schema (i.e., ensures that 'env' is not visible as a tool arg).
    - The double dashes, `--`, explicitly marks the end of command-line options
      (flags), and everything that follows will be interpreted as positional
      arguments (e.g., `pattern` and `path` for the `grep` command).
    - Several of the bash commands in this file require characters in their
      arguments to be escaped to avoid uninted behavior due to special
      characters. Which characters need to be escaped depends on the bash
      command.

"""


class ViCaTools:
    def __init__(self, env: DockerEnvironment,
                 use_syntax_guard: bool,
                 max_output_chars: int):
        self.env = env
        self.test_command_key = REPO_TEST_COMMAND_KEYS[env.repo]
        self.test_command = TEST_COMMAND_VALUES[self.test_command_key]
        self.use_syntax_guard = use_syntax_guard
        self.max_output_chars = max_output_chars

    def _read_file(
        self,
        path: str,
        start_line: int = 1,
        end_line: int | None = None
    ) -> str:
        """Internal method for reading a file and adding line numbers."""
        if start_line < 1:
            raise ToolError("Line numbering starts at 1.")

        if end_line is not None and end_line < start_line:
            raise ToolError("End line must not be less than start line.")

        if start_line == end_line:
            line_pattern = f"{start_line}p"
        elif end_line is None:
            line_pattern = f"{start_line},$p"
        else:
            line_pattern = f"{start_line},{end_line}p"

        result = self.env.execute({
            "command": f"sed -n '{line_pattern}' -- {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when reading file: {result['output']}"
            )

        if not result['output']:
            return (
                "No lines to display. The file is empty or the start line "
                "exceeds the file length."
            )

        # Add line numbers to read output
        output = "\n".join(
            f"{line_number}: {line}"
            for line_number, line in enumerate(
                result['output'].splitlines(),
                start=start_line
            )
        )

        # Truncate long read outputs and prepend a warning message.
        if len(output) > self.max_output_chars:
            truncated_output = output[:self.max_output_chars]
            output = (
                f"<warning>File read output truncated. Specify a smaller line "
                f"range, or continue reading by increasing both start_line and "
                f"end_line. Use search_text to locate lines containing "
                f"specific text. Showing the first {self.max_output_chars} "
                f"characters, starting from line {start_line}.</warning>\n"
                f"{truncated_output}"
            )

        return output

    def _get_edit_preview(
        self,
        path: str,
        start_line: int,
        end_line: int
    ) -> str:
        """Internal method for showing results of edits along with surrounding
        lines."""
        return self._read_file(
            path,
            max(1, start_line - 2),
            end_line + 2
        )

    def _validate_path(self, path: str, flag: str) -> None:
        """Verify that the path points to an existing file or directory.

        Use flags to specify if target path is a file, directory or either.

        Raises ToolError if path is incorrect.

        Args:
            path: The path to the file or directory.
            flag: Specifies whether the path must be a file ('-f'),
                directory ('-d'), or any existing path ('-e').
        """
        errors = {
            "-f": "File does not exist or is not a regular file",
            "-d": "Directory does not exist or is not a directory",
            "-e": "Path does not exist",
        }

        if flag not in errors:
            raise ValueError(f"Invalid flag: {flag}")

        if self.env.execute({
            "command": f"test {flag} {quote(path)}"
        })["returncode"] != 0:
            raise ToolError(
                f"{errors[flag]}: {path}. "
                "Use find_files or list_directory to locate the correct path."
            )

    def _syntax_warning(self, path) -> tuple[str | None, bool]:
        """Internal method using Python's `compile()` function to generate a
        warning message on basic syntax errors. Call at the end of an editing
        tool call.
        Note: The `compile()`function only reports the first detected syntax
        error."""
        # Script to compile text provided through a sys arg.
        # Prints error attributes as JSON within the Docker environment.
        script = dedent("""
            import sys
            import json

            try:
                with open(sys.argv[1], "rb") as f:
                    compile(f.read(), sys.argv[1], "exec")
            except SyntaxError as e:
                print(json.dumps({
                    "type": type(e).__name__,
                    "filename": e.filename,
                    "lineno": e.lineno,
                    "offset": e.offset,
                    "text": e.text,
                    "msg": e.msg,
                    "end_lineno": getattr(e, "end_lineno", None),
                    "end_offset": getattr(e, "end_offset", None),
                }))
                sys.exit(1)
        """)
        # Run script and pass code in path as a string
        command = f"python -c {quote(script)} {quote(path)}"
        compile_result = self.env.execute({"command": command})

        syntax_error = False

        if compile_result["returncode"] == 0:
            return None, syntax_error

        try:
            error = json.loads(compile_result["output"])
        except json.JSONDecodeError:
            # This logic branch is currently unused
            return (
                "\n<WARNING>Syntax validation could not be completed:\n"
                f"{compile_result['output']}"
                f"{compile_result['exception_info']}"
                "</WARNING>\n", syntax_error
            )

        # Error found, JSON validation successful
        syntax_error = True

        warning_message = (
            "\n<WARNING>The edited file contains a syntax error.\n"
            f"Error Type: {error['type']}\n"
            f"Error Description: {error['msg']}\n"
            f"Error Line: {error['lineno']}\n"
        )
        # Guard against 'text' being None.
        # Strip trailing whitespace chars from 'text'.
        if error['text']:
            warning_message += f"Error Source: {error['text'].rstrip()}\n"

        warning_message += (
            "\n<CRITICAL>Read the current file around the reported Error Line "
            "before attempting another edit. Previous edits may have changed "
            "line numbers.</CRITICAL>\n"
            "</WARNING>\n"
        )

        return warning_message, syntax_error

    @tool
    def list_directory(self, path: str = ".") -> str:
        """List directory contents, including hidden files and file metadata.

        Args:
            path: Path to directory to list contents of.

        Returns:
            Contents of target directory.
        """
        self._validate_path(path, "-d")

        result = self.env.execute({
            "command": f"ls -la -- {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when listing directory: {result['output']}")

        return result['output']

    @tool
    def find_files(self,
                   pattern: str,
                   path: str = ".",
                   exact_match: bool = False,
                   literal_match: bool = False,
                   include_directories: bool = False
                   ) -> str:
        """Recursively search for filenames matching a pattern.

        Searches are always recursive. The pattern matches filenames, not
        directory paths.

        Args:
            pattern: Filename search pattern. Supports wildcards by default.
            path: Path to directory to search recursively from.
            exact_match: Match the entire filename instead of a substring.
            literal_match: Disable wildcard interpretation in the pattern.
            include_directories: Also include directories matching the pattern.

        Returns:
            Search results.
        """
        self._validate_path(path, "-d")

        search_pattern = pattern

        # Optionally escape special characters in search pattern.
        if literal_match:
            for char in ['\\', '*', '?', '[']:
                search_pattern = search_pattern.replace(char, '\\' + char)

        # Add surrounding wildcards unless exact matching is requested or the
        # pattern already contains explicit wildcards.
        if not exact_match and (literal_match or not any(
            char in pattern for char in ['*', '?', '[']
        )):
            search_pattern = f'*{search_pattern}*'

        command = f'find {quote(path)} -name {quote(search_pattern)}'

        # Optionally (default) limit search to files only.
        if not include_directories:
            command += " -type f"

        result = self.env.execute({"command": command})

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when searching for files: {result['output']}"
            )
        if not result['output'].strip():
            return "No matches found."

        return result['output']

    @tool
    def search_text(self,
                    pattern: str,
                    path: str = ".",
                    recursive: bool = True,
                    regex: bool = True,
                    filenames_only: bool = False,
                    line_numbers: bool = True,
                    lines_before: int = 0,
                    lines_after: int = 0
                    ) -> str:
        """Search a directory or file for text matching a pattern.

        Returns entire lines containing matches by default.
        Long results will be truncated.

        Args:
            pattern: Search pattern. Supports extended regular expressions.
            path: Path to directory or file to search. Does not support wildcard
                patterns.
            recursive: Recursively search subdirectories. If False, path must
                refer to a file.
            regex: Interpret the pattern as an extended regular expression. Set
                to False for literal text matching.
            filenames_only: Return only the names of files containing matches.
                Ignores line_numbers, lines_before, and lines_after.
            line_numbers: Include line numbers for matches.
            lines_before: Number of lines to include before each match.
            lines_after: Number of lines to include after each match.

        Returns:
            Search results formatted according to the provided arguments.
        """
        if any(char in path for char in ("*", "?", "[")):
            raise ToolError(
                "Wildcard paths are not supported. Specify a single directory "
                "or file path, or use find_files to locate matching files."
            )

        # Normalize Windows-style path separators
        path = path.replace("\\", "/")

        # Validate path for both files and dirs if recursive flag is active,
        # else files only.
        self._validate_path(path, "-e" if recursive else "-f")

        command = "grep -"
        # Build grep arguments, booleans first
        if recursive:
            command += "r"
        if regex:
            command += "E"
        else:
            command += "F"
        if filenames_only:
            command += "l"
        # Only add line number flags if 'filenames_only' is False
        else:
            if line_numbers:
                command += "n"
            if lines_before < 0:
                raise ToolError(
                    f"Argument 'lines_before' must not be negative.")
            elif lines_before > 0:
                command += f" -B {lines_before}"
            if lines_after < 0:
                raise ToolError(
                    f"Argument 'lines_after' must not be negative.")
            elif lines_after > 0:
                command += f" -A {lines_after}"

        result = self.env.execute({
            "command": f"{command} -- {quote(pattern)} {quote(path)}"
        })

        if result['returncode'] == 1:
            return "No matches found."
        if result['returncode'] != 0:
            raise ToolError(
                f"Error when searching for text: {result['output']}"
            )

        # Truncate long search results and prepend a warning message.
        if len(result['output']) > self.max_output_chars:
            result['output'] = (
                f"<warning>Search results truncated. Use a more specific "
                f"search pattern, restrict the search path, or reduce the "
                f"number of surrounding lines. Showing the first "
                f"{self.max_output_chars} characters.</warning>\n"
                f"{result['output'][:self.max_output_chars]}"
            )

        return result['output']

    @tool
    def read_file(
        self,
        path: str,
        start_line: int = 1,
        end_line: int | None = None
    ) -> str:
        """Read lines from a file, including line numbers.

        Start and end lines can be specified to refine read.
        Long outputs will be truncated.

        Args:
            path: Path to the file to read.
            start_line: The first line to read (1-based).
            end_line: The last line to read. If unspecified, will read from
                start line to end of file.
        """
        self._validate_path(path, "-f")

        return self._read_file(path, start_line, end_line)

    @tool
    def create_file(self, path: str, content: str = "") -> str:
        """Create a file with the specified path.

        Fails if the file already exists or its parent directory does not exist.

        Args:
            path: Path to the new file. Must end with a filename.
            content: Content of the new file. Defaults to empty file.

        Returns:
            Confirmation of successful file creation.
        """
        # Note: 'set -C' prevents overwrite. Using this, as we want file editing
        # to be done with the editing tool.
        result = self.env.execute({
            "command": f"set -C; printf '%s' {quote(content)} > {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when creating file: {result['output']}"
            )

        return f"Successfully created file: {path}"

    @tool
    def remove_file(self, path: str) -> str:
        """Remove file at the specified path.

        Args:
            path: Path to existing file to remove.

        Returns:
            Confirmation of successful file removal.

        """
        self._validate_path(path, "-f")

        result = self.env.execute({
            "command": f"rm -- {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when removing file: {result['output']}"
            )

        return f"Successfully removed file: {path}"

    @tool
    def replace_text(
        self,
        path: str,
        line_number: int,
        old_text: str,
        new_text: str
    ) -> str:
        """Replace the first occurrence of matching text on a single line.

        Leaves the file unchanged if no match is found on the specified line.

        Args:
            path: Path to the file to edit.
            line_number: Line number on which to replace text (1-based).
            old_text: Non-empty literal text to replace. Must be single-line.
            new_text: Literal replacement text. Must be single-line. Can be
                empty.

        Returns:
            Result of the text replacement operation.
        """
        self._validate_path(path, "-f")

        if line_number < 1:
            raise ToolError("Line numbering starts at 1.")

        if not old_text:
            raise ToolError("Text to replace must not be empty.")
        if "\n" in old_text or "\n" in new_text:
            raise ToolError("Multiline replacement is not supported.")

        # Verify that target text can be found
        read_result = self.env.execute({
            "command": f"sed -n '{line_number}p' -- {quote(path)}"
        })
        if read_result['returncode'] != 0:
            raise ToolError(
                f"Error when reading line: {read_result['output']}"
            )
        if old_text not in read_result['output']:
            raise ToolError(
                f"Text to replace was not found on line {line_number}. "
                "Read the relevant lines and verify the line number and text."
            )

        # Escape special characters in old text (search pattern)
        for char in ['\\', '.', '^', '$', '*', '[', '/']:
            old_text = old_text.replace(char, '\\' + char)

        # Escape special characters in replacement text
        for char in ['\\', '&', '/']:
            new_text = new_text.replace(char, '\\' + char)

        replace_arg = f"{line_number}s/{old_text}/{new_text}/"
        result = self.env.execute({
            "command": f"sed -i {quote(replace_arg)} -- {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when replacing text: {result['output']}"
            )

        return_message = (f"Replacement command completed for {path}, "
                          f"line {line_number}.\n")

        # Append warning in case of basic syntax errors in path
        if self.use_syntax_guard and path.endswith(".py"):
            syntax_warning, syntax_error = self._syntax_warning(path)
            if syntax_error:
                return return_message + syntax_warning

        # Append preview of edit if no syntax error
        edit_preview = self._get_edit_preview(path, line_number, line_number)
        return (
            return_message +
            f"File content after replacement:\n{edit_preview}"
        )

    @tool
    def replace_lines(
        self,
        path: str,
        start_line: int,
        end_line: int,
        new_text: str
    ) -> str:
        """Replace lines of text in an already existing file.

        Args:
            path: Path to the existing file to edit.
            start_line: First line to replace (1-based).
            end_line: Last line to replace (inclusive).
            new_text: Non-empty literal replacement text.
                Can be single-line or multi-line.

        Returns:
            Result of the line replacement operation.
        """
        self._validate_path(path, "-f")

        if start_line < 1:
            raise ToolError("Line numbering starts at 1.")

        if end_line < start_line:
            raise ToolError("End line must not be less than start line.")

        # Ensure that 'end_line' is within bound for the file.
        # Note: If 'end_line' exceeds the number of lines in the file, the sed
        # operation will remove all lines starting with 'start_line', but not
        # insert any replacement text.
        line_count_result = self.env.execute({
            "command": f"sed -n '$=' -- {quote(path)}"
        })
        if line_count_result['returncode'] != 0:
            raise ToolError(
                f"Error when counting lines: {line_count_result['output']}"
            )
        line_count = int(line_count_result['output'].strip() or "0")
        if end_line > line_count:
            raise ToolError(
                f"End line exceeds file length ({line_count} lines)."
            )

        if not new_text:
            raise ToolError("Replacement text must not be empty.")

        # Build line pattern for 'sed' command
        if start_line == end_line:
            line_pattern = f"{start_line}c"
        else:
            line_pattern = f"{start_line},{end_line}c"

        # Escape special characters in replacement text
        for char in ['\\', '\n']:
            new_text = new_text.replace(char, '\\' + char)

        replace_arg = f"{line_pattern}\\\n{new_text}"
        result = self.env.execute({
            "command": f"sed -i {quote(replace_arg)} -- {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when replacing lines: {result['output']}"
            )

        return_message = (f"Replacement command completed for {path}, "
                          f"lines {start_line}-{end_line}.\n")

        # Append warning in case of basic syntax errors in path
        if self.use_syntax_guard and path.endswith(".py"):
            syntax_warning, syntax_error = self._syntax_warning(path)
            if syntax_error:
                return return_message + syntax_warning

        # Adjust end_line based on replacement length
        new_end_line = start_line + new_text.count("\n")
        # Append preview of edit if no syntax error
        edit_preview = self._get_edit_preview(path, start_line, new_end_line)
        return (
            return_message +
            f"File content after replacement:\n{edit_preview}"
        )

    @tool
    def insert_lines(
        self,
        path: str,
        line_number: int,
        new_text: str
    ) -> str:
        """Insert lines of text in an already existing file.

        Args:
            path: Path to the existing file to edit.
            line_number: Line number before which to insert text (1-based).
                Specify the last line number plus one to append text.
            new_text: Non-empty literal text to insert. Can be single-line or
                multi-line.

        Returns:
            Result of the line insertion operation.
        """
        self._validate_path(path, "-f")

        if line_number < 1:
            raise ToolError("Line numbering starts at 1.")

        # Count the number of lines in target file before insertion.
        # The 'sed -i' operation fails silently if insertion line exceeds the
        # number of lines in the file.
        line_count_result = self.env.execute({
            "command": f"sed -n '$=' -- {quote(path)}"
        })
        if line_count_result['returncode'] != 0:
            raise ToolError(
                f"Error when counting lines: {line_count_result['output']}"
            )

        line_count = int(line_count_result['output'].strip() or "0")

        if line_number > line_count + 1:
            raise ToolError(
                f"Invalid insertion line (max {line_count+1})."
            )
        if not new_text:
            raise ToolError("Insertion text must not be empty.")

        if line_count:
            # Handle appending vs. inserting
            if line_number == line_count + 1:
                line_pattern = f"{line_count}a"
            else:
                line_pattern = f"{line_number}i"

            # Escape special characters in insertion text
            for char in ['\\', '\n']:
                new_text = new_text.replace(char, '\\' + char)
            insert_arg = f"{line_pattern}\\\n{new_text}"

            result = self.env.execute({
                "command": f"sed -i {quote(insert_arg)} -- {quote(path)}"
            })
        # If file is empty (line_count == 0), simply overwrite it.
        # The 'sed -i' command does not insert lines in empty files.
        else:
            result = self.env.execute({
                "command": f"printf '%s' {quote(new_text)} > {quote(path)}"
            })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when inserting lines: {result['output']}"
            )

        return_message = (f"Line insertion command completed for {path}, "
                          f"line {line_number}.\n")

        # Append warning in case of basic syntax errors in path
        if self.use_syntax_guard and path.endswith(".py"):
            syntax_warning, syntax_error = self._syntax_warning(path)
            if syntax_error:
                return return_message + syntax_warning

        # Adjust end_line based on replacement length
        end_line = line_number + new_text.count("\n")
        # Append preview of edit if no syntax error
        edit_preview = self._get_edit_preview(path, line_number, end_line)
        return (
            return_message +
            f"File content after line insertion:\n{edit_preview}"
        )

    @tool
    def remove_lines(
        self,
        path: str,
        start_line: int,
        end_line: int
    ) -> str:
        """Remove lines of text from a file.

        Args:
            path: Path to the file to edit.
            start_line: First line to remove (1-based).
            end_line: Last line to remove (inclusive).

        Returns:
            Result of the removal operation.
        """
        self._validate_path(path, "-f")

        if start_line < 1:
            raise ToolError("Line numbering starts at 1.")

        if end_line < start_line:
            raise ToolError("End line must not be less than start line.")

        # Count the number of lines in target file before removal.
        # The 'sed -i' operation fails silently if removal line exceeds the
        # number of lines in the file.
        line_count_result = self.env.execute({
            "command": f"sed -n '$=' -- {quote(path)}"
        })
        if line_count_result['returncode'] != 0:
            raise ToolError(
                f"Error when counting lines: {line_count_result['output']}"
            )

        line_count = int(line_count_result['output'].strip() or "0")
        if end_line > line_count:
            raise ToolError(
                f"End line exceeds file length ({line_count} lines)."
            )

        delete_arg = f"{start_line},{end_line}d"

        result = self.env.execute({
            "command": f"sed -i {quote(delete_arg)} -- {quote(path)}"
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when removing lines: {result['output']}"
            )

        return_message = (f"Line removal command completed for {path}, "
                          f"lines {start_line}-{end_line}.\n")

        # Add warning in case of basic syntax errors in path
        if self.use_syntax_guard and path.endswith(".py"):
            syntax_warning, syntax_error = self._syntax_warning(path)
            if syntax_error:
                return return_message + syntax_warning

        # Append preview of edit if no syntax error
        edit_preview = self._get_edit_preview(path, start_line, start_line)
        return (
            return_message +
            f"File content after line removal:\n{edit_preview}"
        )

    @tool
    def check_git_diff(self, paths: list[str] | None = None) -> str:
        """Inspect unstaged changes to tracked repository files.

        Shows all edits, or optionally only edits in selected files. Newly
        created files are NEVER tracked and CANNOT be included.

        Args:
            paths: Paths to files to inspect. If omitted, show all unstaged
                changes to tracked files in the repository.

        Returns:
            Repository changes, or a message if no changes are found.
        """
        command = "git diff"

        if paths:
            if any(not path for path in paths):
                raise ToolError("Path must not be empty.")
            command += " --"
            for path in paths:
                command += f" {quote(path)}"

        result = self.env.execute({"command": command})

        output = result['output']

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when checking git diff: {output}"
            )

        if not output.strip():
            return (
                "No changes found in tracked files. Verify that your edits "
                "were applied before submitting."
            )

        return output

    # TODO: If agents get confused by failing tests unrelated to the PR issue,
    # consider changing this to target specific tests (at the cost of added
    # complexity!).
    @tool
    def run_tests(self, test_files: list[str]) -> str:
        """Run tests from specified Python test files.

        Identify test files relevant to the issue or your edits
        before invoking this tool.

        Args:
            test_files: Paths to existing Python test files. Specify at least
                one file. Use exact file paths, not wildcard patterns.

        Returns:
            Test results and error messages.
        """
        if not test_files:
            raise ToolError("Specify at least one test file.")

        if any(char in path for path in test_files for char in ("*", "?", "[")):
            raise ToolError(
                "Wildcard patterns are not supported. Use find_files to locate "
                "test files and provide their exact paths."
            )
        if any(not path.endswith(".py") for path in test_files):
            raise ToolError("All test file paths must end with '.py'.")
        # Ensure path exists
        for path in test_files:
            result = self.env.execute({
                "command": f"test -f {quote(path)}"
            })
            if result['returncode'] != 0:
                raise ToolError(
                    f"Test file not found: {path}. "
                    "Use find_files or search_text to locate test files "
                    "relevant to the reported issue or your edits."
                )

        test_command = self.test_command
        # Handle Django tests expecting MODULE.FILE when specifying tests
        if self.test_command_key == "TEST_DJANGO":
            for path in test_files:
                if not path.startswith("tests/"):
                    raise ToolError(
                        "Django test file paths must start with 'tests/'."
                    )
                # Split and omit 'tests
                split = path.split('/')[1:]
                # Join remaining substrings and remove '.py' tail
                test_input = '.'.join(split)[:-3]
                test_command += f" {quote(test_input)}"
        else:
            for path in test_files:
                test_command += f" {quote(path)}"

        result = self.env.execute({"command": test_command})

        returncode = result["returncode"]
        output = result["output"]
        exception_info = result.get("exception_info", "")

        # More info than other tools to help agents identify issues.
        # Consider
        # https://docs.pytest.org/en/stable/reference/exit-codes.html
        if exception_info:
            status = f"Test execution failed: {exception_info}"
        elif returncode == 0:
            status = "All tests passed successfully."
        else:
            status = (
                "Test run unsuccessful. Inspect the output for failed tests or "
                "test execution errors."
            )

        return (
            f"<status>{status}</status>\n"
            f"<test_output>\n{output}\n</test_output>"
        )

    @tool
    def submit_patch(self, paths: list[str]) -> str:
        """Submit target repository changes as the final patch.

        The repair agent calls this tool when it has completed the repair
        attempt.

        <CRITICAL>Submission terminates the task. The agent CANNOT continue
        reading, editing, or testing after submission.</CRITICAL>

        Args:
            paths: Paths to modified files to include in the patch. Specify at
            least one file. Use exact file paths, not wildcard patterns.

        Returns:
            The Git diff containing the submitted changes. Used internally
            for submission handling and not exposed to the agent.
        """
        if not paths:
            raise ToolError("Specify at least one file with relevant edits to "
                            "submit.")
        if any("*" in path or "?" in path for path in paths):
            raise ToolError(
                "Wildcard patterns are not supported."
            )

        result = self.env.execute({
            "command": "git diff -- " + " ".join(quote(path) for path in paths)
        })

        if result['returncode'] != 0:
            raise ToolError(
                f"Error when submitting patch: {result['output']}")

        if not result['output'].strip():
            raise ToolError(
                "No changes found in the specified files. "
                "Verify that your edits were applied and submit the correct "
                "modified files."
            )

        return result['output']

    # TODO:
    # REMOVE THIS TOOL AFTER DEV IS FINISHED
    # Function body is empty, but functionality and reasoning will still be
    # visible in the task instance trajectory.
    @tool
    def request_tool(self, functionality: str, reason: str) -> str:
        """Request functionality not supported by currently available tools.

        Requests are logged for future development but will not make additional
        functionality available during the current task.

        Args:
            functionality: Description of the requested functionality.
            reason: Why the functionality would help solve the task.

        Returns:
            Confirmation that the request has been logged.
        """
        return "Request logged. Continue using the available tools."


def create_mcp_server(
        env: DockerEnvironment,
        use_syntax_guard: bool,
        max_output_chars: int
) -> FastMCP:
    """Create an MCP server with a set of specified tools.

    Returns:
        A new MCP server with specified tools.
    """
    mcp = FastMCP("ViCa MCP Server")

    tools = ViCaTools(env, use_syntax_guard, max_output_chars)
    mcp.add_tool(tools.list_directory)
    mcp.add_tool(tools.find_files)
    mcp.add_tool(tools.search_text)
    mcp.add_tool(tools.read_file)
    # Disabled. Redundant without allowing agent script running.
    # mcp.add_tool(tools.create_file)
    # Disabled. Redundant without allowing agent script running.
    # mcp.add_tool(tools.remove_file)
    mcp.add_tool(tools.replace_text)
    mcp.add_tool(tools.replace_lines)
    mcp.add_tool(tools.insert_lines)
    mcp.add_tool(tools.remove_lines)
    mcp.add_tool(tools.run_tests)
    mcp.add_tool(tools.check_git_diff)
    mcp.add_tool(tools.submit_patch)
    # mcp.add_tool(tools.request_tool)

    return mcp
