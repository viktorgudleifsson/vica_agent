#!/bin/bash
# Catches if some command fails to run
set -Eeuo pipefail
trap 'echo "ERROR: Script failed at line $LINENO (exit code $?)"' ERR

# uv is not installed!
if ! command -v uv >/dev/null 2>&1; then
    echo "uv is not installed"
    echo "To install uv run: 'curl -LsSf https://astral.sh/uv/0.13.12/install.sh | sh'"
    exit 1
fi

CURRENT_PATH=$(pwd)

mkdir -p config
echo "Fetching config!"
curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/config/swebench.env \
    -o config/swebench.env > ./setup.log 2>&1

printf "\nPROJECT_PATH=%q\n" "$CURRENT_PATH" >> config/swebench.env
source ./config/swebench.env

mkdir -p "$PROJECT_PATH/$SWEBENCH_FOLDER/results" \
    "$PROJECT_PATH/$SWEBENCH_FOLDER/scripts"

mv config "$PROJECT_PATH/$SWEBENCH_FOLDER/config"
mv setup.log "$PROJECT_PATH/$SWEBENCH_FOLDER/"
cd "$PROJECT_PATH/$SWEBENCH_FOLDER"

echo "Fetching pyproject.toml and uv.lock!"
curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/uv.lock \
    -o uv.lock >> ./setup.log 2>&1

curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/pyproject.toml \
    -o pyproject.toml >> ./setup.log 2>&1

echo "Fetching venv using uv sync!"
uv sync --frozen >> ./setup.log 2>&1

source "$SWEBENCH_VENV_NAME/bin/activate"

echo "Fetching configuration files!"
curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/config/vica_testing_enabled.yaml \
    -o config/vica_testing_enabled.yaml >> ./setup.log 2>&1
curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/config/vica_testing_disabled.yaml \
    -o config/vica_testing_disabled.yaml >> ./setup.log 2>&1

echo "Fetching scripts!"
curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/scripts/run_swebench.sh \
    -o scripts/run_swebench.sh >> ./setup.log 2>&1

curl -fL -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/scripts/eval_swebench.sh \
    -o scripts/eval_swebench.sh >> ./setup.log 2>&1

chmod +x scripts/eval_swebench.sh
chmod +x scripts/run_swebench.sh

printf "\n--------------------------------------------\n"
printf "Setup of SWE-bench Lite complete at %s!\n" \
    "$PROJECT_PATH/$SWEBENCH_FOLDER"
printf "Environment created: %s\n\n" \
    "$PROJECT_PATH/$SWEBENCH_FOLDER/$SWEBENCH_VENV_NAME"