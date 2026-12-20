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

echo "The setup will be logged to $HOME/logs/vllm_setup.log"
echo "Creating directory!"
mkdir -p $HOME/config $HOME/logs

curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/config/vllm.env -o $HOME/config/vllm.env

source $HOME/config/vllm.env

mkdir "$HOME/$VLLM_FOLDER"
cd "$HOME/$VLLM_FOLDER"

curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/uv.lock -o $HOME/$VLLM_FOLDER/uv.lock
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/pyproject.toml -o $HOME/$VLLM_FOLDER/pyproject.toml


echo "Fetching packages with uv sync"
uv sync --locked > $HOME/logs/setup_vllm.log 2>&1

source .venv/bin/activate

echo "Downloading kernels for vllm"
# Install kernels
vllm download-kernels >> $HOME/logs/setup_vllm.log 2>&1

echo "Fetching parsers!"

# Fetching qwen2_5_coder parser (FOR NOW OUTDATED)
# mkdir -p $QWEN2_5_PARSER_FOLDER 
# curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
#     https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/parser/qwen2_5_coder/qwen2_5_coder_tool_parser.py -o $QWEN2_5_PARSER_FOLDER/qwen2_5_coder_tool_parser.py
# curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
#     https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/parser/qwen2_5_coder/tool_chat_template_qwen2_5_coder.jinja -o $QWEN2_5_PARSER_FOLDER/tool_chat_template_qwen2_5_coder.jinja

# Fetching Hermes_custom parser
mkdir -p $HERMES_CUSTOM_PARSER_FOLDER
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/parser/hermes_custom/chat_template.jinja -o $HERMES_CUSTOM_PARSER_FOLDER/chat_template.jinja
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/parser/hermes_custom/config.json -o $HERMES_CUSTOM_PARSER_FOLDER/config.json
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/parser/hermes_custom/tokenizer.json -o $HERMES_CUSTOM_PARSER_FOLDER/tokenizer.json
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/parser/hermes_custom/tokenizer_config.json -o $HERMES_CUSTOM_PARSER_FOLDER/tokenizer_config.json


curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/script/$RUN_SCRIPT_NAME.sh -o $HOME/$RUN_SCRIPT_NAME.sh
chmod +x $HOME/$RUN_SCRIPT_NAME.sh

printf "\n--------------------------------------------
vllm setup completed successfully!"
printf "\nEnvironment: $VLLM_FOLDER/$VLLM_VENV_NAME\n\n"