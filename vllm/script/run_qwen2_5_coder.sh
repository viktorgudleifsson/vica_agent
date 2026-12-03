#!/bin/bash
source $HOME/config/vllm.env

PARSER_OPTIONS="--tool-call-parser hermes"
SIZE="7B"
PARSER="hermes"
PORT=8000
HOST=127.0.0.1
GPU_UTIL=0.45
MAX_MODEL_LEN=16384
MAX_NUM_SEQ=1

HELP_MSG="Usage: $0 
            --size SIZE (Size of the model)
            --parser PARSER (Tool parser)
            --host HOST (Host name)
            --port PORT (Port number)
            --gpu-util GPU_MEMORY_UTILIZATION (Percentage of GPU memory to be used)
            --max-model-len MAX_MODEL_LEN (Model context length)
            --max-seq MAX_NUM_SEQ (Maximum number of requests the scheduler admits into RUNNING)" 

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
        --gpu-util)
            GPU_UTIL="$2"
            shift 2
            ;;
        --max-model-len)
            MAX_MODEL_LEN="$2"
            shift 2
            ;;
        --max-seq)
            MAX_NUM_SEQ="$2"
            shift 2
            ;;
        -h|--help)
            printf "$HELP_MSG"
            exit 0
            ;;
        *)
            echo "Unknown argument: $1"
            printf "$HELP_MSG"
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
    --max-model-len $MAX_MODEL_LEN \
    --max-num-active-seqs $MAX_NUM_SEQ \
    --gpu-memory-utilization $GPU_UTIL
    > ~/logs/vllm.log 2>&1 &