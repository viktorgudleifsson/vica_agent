#!/bin/bash
echo "Enter the desired size! (Either '7B', '14B' or '32B')"
read size

case "$size" in
    7B)
        export MODEL_NAME=Qwen/Qwen2.5-Coder-7B-Instruct
        ;;
    14B)
        export MODEL_NAME=Qwen/Qwen2.5-Coder-14B-Instruct
        ;;
    32B)
        export MODEL_NAME=Qwen/Qwen2.5-Coder-32B-Instruct
        ;;
    *)
        echo "$size is an invalid size"
        exit 1
        ;;
esac

export MODEL_NAME

source $HOME/config/vllm.env
source $HOME/$VLLM_FOLDER/$VLLM_VENV_NAME/bin/activate

nohup vllm serve $MODEL_NAME \
    --enable-auto-tool-choice \
    --tool-parser-plugin parser/qwen2_5_coder_tool_parser.py \
    --tool-call-parser qwen2_5_coder \
    --chat-template tool_chat_template_qwen2_5_coder.jinja \
    --host 127.0.0.1 \
    --port 8000 \
    > ~/logs/vllm.log 2>&1 &