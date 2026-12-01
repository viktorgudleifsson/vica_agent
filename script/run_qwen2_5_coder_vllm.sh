#!/bin/bash
source $HOME/config/vllm.env

PARSER_OPTIONS="--tool-call-parser hermes"
SIZE="7B"
PARSER="hermes"

while getopts "s:p:" opt; do
    case "$opt" in
        s) SIZE="$OPTARG" ;;
        p) PARSER="$OPTARG";;
        *)
            echo "Usage: $0 [-s size of model] [-p parser ('hermes', 'qwen2_5_coder')]"
            exit 1
            ;;
    esac
done


case "$PARSER" in
    hermes) ;;
    qwen2_5_coder)  PARSER_OPTIONS="--tool-parser-plugin $HOME/$VLLM_FOLDER/parser/qwen2_5_coder_tool_parser.py \
                --tool-call-parser qwen2_5_coder \
                --chat-template $HOME/$VLLM_FOLDER/parser/tool_chat_template_qwen2_5_coder.jinja"
                ;;
    *) 
        echo "Usage: $0 [-s size of model] [-p parser ('hermes', 'qwen2_5_coder')]"
        exit 1
        ;;
esac

case "$SIZE" in
    7B)
        export MODEL_NAME=Qwen/Qwen2.5-Coder-7B-Instruct-GPTQ-Int4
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

echo "Chosen model: ${MODEL_NAME}"
echo "Chosen parser: ${PARSER}"

nohup vllm serve $MODEL_NAME \
    --enable-auto-tool-choice \
    $PARSER_OPTIONS \
    --host 127.0.0.1 \
    --port 8000 \
    > ~/logs/vllm.log 2>&1 &