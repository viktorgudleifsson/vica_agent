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
echo "Fetching config!"
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/config/swebench.env -o config/swebench.env > ./setup.log 2>&1


printf "\nPROJECT_PATH=$CURRENT_PATH\n" >> config/swebench.env
source ./config/swebench.env

printf "\nSWEBENCH_PATH=$PROJECT_PATH/$SWEBENCH_FOLDER\n" >> $HOME/.config/mini-swe-agent/.env

mkdir -p $PROJECT_PATH/$SWEBENCH_FOLDER/results $PROJECT_PATH/$SWEBENCH_FOLDER/prompt
mv config $PROJECT_PATH/$SWEBENCH_FOLDER/config
mv setup.log $PROJECT_PATH/$SWEBENCH_FOLDER/
cd $PROJECT_PATH/$SWEBENCH_FOLDER

echo "Fetching pyproject.toml and uv.lock!"
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/uv.lock -o $PROJECT_PATH/$SWEBENCH_FOLDER/uv.lock >> ./setup.log 2>&1
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/pyproject.toml -o $PROJECT_PATH/$SWEBENCH_FOLDER/pyproject.toml >> ./setup.log 2>&1


echo "Fetching venv using uv sync!"
uv sync --frozen >> ./setup.log 2>&1

source .venv/bin/activate

echo "Fetching prompt files!"
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/prompt/swebench.yaml -o $PROMPT_FOLDER/swebench.yaml >> ./setup.log 2>&1
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/prompt/swebench_hermes_custom.yaml -o $PROMPT_FOLDER/swebench_hermes_custom.yaml >> ./setup.log 2>&1

echo "Fetching scripts!"
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/script/run_swebench.sh -o $HOME/run_swebench.sh >> ./setup.log 2>&1
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/script/eval_swebench.sh -o $HOME/eval_swebench.sh >> ./setup.log 2>&1

chmod +x $HOME/eval_swebench.sh
chmod +x $HOME/run_swebench.sh



printf "\n--------------------------------------------
Setup of SWE-bench Lite complete at $PROJECT_PATH/$SWEBENCH_FOLDER!\n"
printf "Environment created: $PROJECT_PATH/$SWEBENCH_FOLDER/$SWEBENCH_VENV_NAME\n\n"