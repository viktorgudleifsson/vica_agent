#!/bin/bash
mkdir -p $HOME/config
mkdir -p $HOME/logs
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/config/vllm.env -o $HOME/config/vllm.env


source ./config/vllm.env

folder="$VLLM_FOLDER"

mkdir "$folder"
cd "$folder"

python3 -m venv $VLLM_VENV_NAME > ./setup.log 2>&1
source $VLLM_VENV_NAME/bin/activate

echo "Installing mini-swe-agent"
pip install --upgrade pip > ./setup.log 2>&1
pip install vllm > ./setup.log 2>&1

echo "Fetching files!"
mkdir -p parser
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/script/run_qwen2_5_coder_vllm.sh -o run_qwen2_5_coder_vllm.sh
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/qwen2_5_coder_tool_parser.py -o parser/qwen2_5_coder_tool_parser.py
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/parser/tool_chat_template_qwen2_5_coder.jinja -o parser/tool_chat_template_qwen2_5_coder.jinja
chmod +x run_qwen2_5_coder_vllm.sh

echo "vllm setup completed successfully!"
echo "Environment: $folder/.venv_$folder"
