"""
This module contains repository-specific test commands. Not all SWE-bench
repositories utilize the same test structure, and specific commands are required
based on task instance source.

Source:
https://github.com/SWE-bench/SWE-bench/blob/v4.1.0/swebench/harness/constants/python.py
The COMMAND/KEY dict structure follows the structure in the linked file.
"""
REPO_TEST_COMMAND_KEYS = {
    # dev set
    "marshmallow-code/marshmallow": "TEST_PYTEST",
    "pvlib/pvlib-python": "TEST_PYTEST",
    "pydicom/pydicom": "TEST_PYTEST",
    "pylint-dev/astroid": "TEST_PYTEST",
    "pyvista/pyvista": "TEST_PYVISTA",
    "sqlfluff/sqlfluff": "TEST_SQLFLUFF",
    # test set
    "astropy/astropy": "TEST_ASTROPY",
    "django/django": "TEST_DJANGO",
    "matplotlib/matplotlib": "TEST_PYTEST",
    "mwaskom/seaborn": "TEST_SEABORN",
    "pallets/flask": "TEST_PYTEST",
    "psf/requests": "TEST_PYTEST",
    "pydata/xarray": "TEST_PYTEST",
    "pylint-dev/pylint": "TEST_PYTEST",
    "pytest-dev/pytest": "TEST_PYTEST",
    "scikit-learn/scikit-learn": "TEST_PYTEST",
    "sphinx-doc/sphinx": "TEST_SPHINX",
    "sympy/sympy": "TEST_SYMPY"
}

TEST_COMMAND_VALUES = {
    "TEST_PYTEST": "pytest -q --tb=short -rf --disable-warnings",
    "TEST_ASTROPY": (
        "/usr/local/bin/vica-astropy-pytest "
        "-q --tb=short -rf --disable-warnings"
    ),
    "TEST_DJANGO": (
        "./tests/runtests.py --verbosity 1 --settings=test_sqlite "
        "--parallel 1"
    ),
    "TEST_PYVISTA": (
        "LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "
        "env LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libstdc++.so.6 "
        "pytest -q --tb=short -rf --disable-warnings"
    ),
    "TEST_SEABORN": "pytest --no-header -q --tb=short -rf --disable-warnings",
    "TEST_SPHINX": (
        "tox --current-env -epy39 -- -q --tb=short -rf --disable-warnings"
    ),
    "TEST_SQLFLUFF": (
        "pytest -q --tb=short -rf --disable-warnings "
        "-o verbosity_assertions=2 -m 'not dbt' "
        "--ignore=plugins/sqlfluff-templater-dbt"
    ),
    "TEST_SYMPY": (
        "PYTHONWARNINGS='ignore::UserWarning,ignore::SyntaxWarning' "
        "bin/test -C --tb=short"
    )
}

# Old / Original
# TEST_COMMAND_VALUES = {
#     "TEST_PYTEST": "pytest -q --tb=short -rf --disable-warnings",
#     "TEST_DJANGO": "./tests/runtests.py --verbosity 2 --settings=test_sqlite --parallel 1",
#     "TEST_SEABORN": "pytest --no-header -rA",
#     "TEST_SPHINX": "tox --current-env -epy39 -v --",
#     "TEST_SYMPY": (
#         "PYTHONWARNINGS='ignore::UserWarning,ignore::SyntaxWarning' "
#         "bin/test -C --verbose"
#     )
# }
# Adjusted for reduced output
