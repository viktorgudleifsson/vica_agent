#!/bin/bash
# Catches if some command fails to run
set -Eeuo pipefail
trap 'echo "ERROR: Script failed at line $LINENO (exit code $?)"' ERR

# uv is not installed!
if !command -v uv >/dev/null 2>&1; then
    echo "uv is not installed"
    echo "To install uv run: 'curl -LsSf https://astral.sh/uv/0.13.12/install.sh | sh'"
    exit 1
fi

CURRENT_PATH=$(pwd)

mkdir -p config
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/config/swebench.env -o config/swebench.env

printf "\nPROJECT_PATH=$CURRENT_PATH" >> config/swebench.env
source ./config/swebench.env

mkdir -p $PROJECT_PATH/$SWEBENCH_FOLDER/results $PROJECT_PATH/$SWEBENCH_FOLDER/prompt
mv config $PROJECT_PATH/$SWEBENCH_FOLDER/config
cd $PROJECT_PATH/$SWEBENCH_FOLDER

echo "Creating venv!"
uv venv $SWEBENCH_VENV_NAME --python 3.12.3 > ./setup.log 2>&1
source $SWEBENCH_VENV_NAME/bin/activate

echo "Installing mini-swe-agent"
pip install --upgrade pip > ./setup.log 2>&1
pip install mini-swe-agent > ./setup.log 2>&1

echo "Fetching files!"
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/prompt/swebench.yaml -o $PROMPT_FOLDER/swebench.yaml
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/prompt/swebench_hermes_custom.yaml -o $PROMPT_FOLDER/swebench_hermes_custom.yaml
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/script/run_swebench.sh -o $HOME/run_swebench.sh

chmod +x run_swebench.sh

printf "\n--------------------------------------------
Setup of SWE-bench Lite complete at $PROJECT_PATH/$SWEBENCH_FOLDER!"
printf "Environment created: $SWEBENCH_FOLDER/$SWEBENCH_VENV_NAME"