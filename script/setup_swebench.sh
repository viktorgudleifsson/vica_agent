#!/bin/bash
# Catches if some command fails to run
set -Eeuo pipefail
trap 'echo "ERROR: Script failed at line $LINENO (exit code $?)"' ERR

mkdir -p config
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/config/swebench.env -o config/swebench.env

source ./config/swebench.env

mkdir -p $SWEBENCH_FOLDER/results $SWEBENCH_FOLDER/prompt
mv config $SWEBENCH_FOLDER/config
cd $SWEBENCH_FOLDER

echo "Creating venv!"
python3 -m venv $SWEBENCH_VENV_NAME > ./setup.log 2>&1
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
Setup of SWE-bench Lite complete!"
printf "Environment created: $SWEBENCH_FOLDER/$SWEBENCH_VENV_NAME"