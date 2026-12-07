#!/bin/bash
set -Eeuo pipefail
trap 'echo "ERROR: Script failed at line $LINENO (exit code $?)"' ERR

if ! command -v uv >/dev/null 2>&1; then
    echo "uv is not installed"
    exit 1
fi

SWEBENCH_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$SWEBENCH_PATH"

mkdir -p results

uv sync --locked --python 3.12.3

echo "Setup complete!"
echo "Environment: $SWEBENCH_PATH/.venv"
