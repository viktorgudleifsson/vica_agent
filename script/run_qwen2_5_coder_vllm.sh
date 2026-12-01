#!/bin/bash
source $HOME/config/vllm.env

PARSER_OPTIONS="--tool-call-parser hermes"
SIZE="7B"
PARSER="hermes"
PORT=8000
HOST=127.0.0.1

while [[ $# -gt 0 ]]; do
    case "$1" in
        --size)
            SIZE="$2"
            shift 2
            ;;
        --parser)
            PARSER="$2"
            shift 2
            ;;
        --host)
            HOST="$2"
            shift 2
            ;;
        --port)
            PORT="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 --size SIZE --parser PARSER --host HOST --port PORT"
            exit 0
            ;;
        *)
            echo "Unknown argument: $1"
            exit 1
            ;;
    esac
done



case "$PARSER" in
    hermes) ;;
    qwen2_5_coder)  PARSER_OPTIONS="--tool-parser-plugin $QWEN2_5_PARSER_FOLDER/qwen2_5_coder_tool_parser.py \
                --tool-call-parser qwen2_5_coder \
                --chat-template $QWEN2_5_PARSER_FOLDER/tool_chat_template_qwen2_5_coder.jinja"
                ;;
    hermes_custom) PARSER_OPTIONS="--tokenizer $HERMES_CUSTOM_PARSER_FOLDER \
                --tool-call-parser hermes"
                ;;
    *) 
        echo "Usage: $0 [-s size of model] [-p parser ('hermes', 'qwen2_5_coder')]"
        exit 1
        ;;
esac

case "$SIZE" in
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

echo "$HOME/$VLLM_FOLDER/$VLLM_VENV_NAME"

echo "Chosen model: ${MODEL_NAME}"
echo "Chosen parser: ${PARSER}"

nohup vllm serve $MODEL_NAME \
    --enable-auto-tool-choice \
    $PARSER_OPTIONS \
    --host $HOST \
    --port $PORT \
    > ~/logs/vllm.log 2>&1 &