#!/bin/bash
# Catches if some command fails to run
set -Eeuo pipefail
trap 'echo "ERROR: Script failed at line $LINENO (exit code $?)"' ERR

echo "Creating directory!"
mkdir -p $HOME/config $HOME/logs

curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/config/vllm.env -o $HOME/config/vllm.env

source $HOME/config/vllm.env

mkdir "$HOME/$VLLM_FOLDER"
cd "$HOME/$VLLM_FOLDER"

python3 -m venv $VLLM_VENV_NAME > ./setup.log 2>&1
source $VLLM_VENV_NAME/bin/activate

echo "Installing vllm!"
pip install --upgrade pip > ./setup.log 2>&1
pip install vllm > ./setup.log 2>&1

echo "Fetching parsers!"
mkdir -p $QWEN2_5_PARSER_FOLDER $HERMES_CUSTOM_PARSER_FOLDER
# Fetching qwen2_5_coder parser (FOR NOW OUTDATED)
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/qwen2_5_coder/qwen2_5_coder_tool_parser.py -o $QWEN2_5_PARSER_FOLDER/qwen2_5_coder_tool_parser.py
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/qwen2_5_coder/tool_chat_template_qwen2_5_coder.jinja -o $QWEN2_5_PARSER_FOLDER/tool_chat_template_qwen2_5_coder.jinja

# Fetching Hermes_custom parser
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/hermes_custom/chat_template.jinja -o $HERMES_CUSTOM_PARSER_FOLDER/chat_template.jinja
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/hermes_custom/config.json -o $HERMES_CUSTOM_PARSER_FOLDER/config.json
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/hermes_custom/tokenizer.json -o $HERMES_CUSTOM_PARSER_FOLDER/tokenizer.json
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/hermes_custom/tokenizer_config.json -o $HERMES_CUSTOM_PARSER_FOLDER/tokenizer_config.json


curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/script/$RUN_SCRIPT_NAME.sh -o $RUN_SCRIPT_NAME.sh
chmod +x $RUN_SCRIPT_NAME.sh

printf "\n--------------------------------------------
vllm setup completed successfully!"
printf "\nEnvironment: $VLLM_FOLDER/$VLLM_VENV_NAME"
