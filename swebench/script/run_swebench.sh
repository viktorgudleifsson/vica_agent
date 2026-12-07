#!/bin/bash
export MSWEA_COST_TRACKING=ignore_errors

set -Eeuo pipefail
trap 'echo "ERROR: Script failed at line $LINENO (exit code $?)"' ERR


SWEBENCH_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$SWEBENCH_PATH/config/swebench.env"
source "$SWEBENCH_PATH/$SWEBENCH_VENV_NAME/bin/activate"

cd "$SWEBENCH_PATH"


WORKERS=1
SLICE=0:
SPLIT=dev
SUBSET=lite
SIZE=7B
PROMPT=swebench


HELP_MSG="
Usage: $0 
    --size SIZE (Size of the model)
    --subset SUBSET (Which subset of SWE-bench [default: lite])
    --split SPLIT (dev: for development set, test: for full set [default:dev])
    --slice SLICE (Slice the dataset)
    --workers WORKERS (Amount of workers)
    --prompt PROMPT (What prompt configuration to use)
    \n
    "

while [[ $# -gt 0 ]]; do
    case "$1" in
        --subset)
            SUBSET="$2"
            shift 2
            ;;
        --split)
            SPLIT="$2"
            shift 2
            ;;
        --slice)
            SLICE="$2"
            shift 2
            ;;
        --workers)
            WORKERS="$2"
            shift 2
            ;;
        --size)
            SIZE="$2"
            shift 2
            ;;
        --prompt)
            PROMPT="$2"
            shift 2
            ;;
        -h|--help)
            printf "$HELP_MSG"
            exit 0
            ;;
        *)
            printf "Unknown argument: $1\n"
            printf "$HELP_MSG"
            exit 1
            ;;
    esac
done

case "$PROMPT" in
    swebench) PROMPT_CONFIG=$SWEBENCH_PATH/$PROMPT_FOLDER/swebench.yaml;;
    hermes_custom)  PROMPT_CONFIG=$SWEBENCH_PATH/$PROMPT_FOLDER/swebench_hermes_custom.yaml ;;
    *) 
        echo "Prompt configuration does not exist!"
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
        printf "\n$SIZE is an invalid size!\nChoose between '7B', '14B' and '32B'"
        exit 1
        ;;
esac

OUTPUT_DIR="$SWEBENCH_PATH/results/${MODEL_NAME//./_}/output_$(date +%Y%m%d_%H%M)"


printf "
\nRunning $MODEL_NAME
With these settings:
--subset $SUBSET 
--split $SPLIT 
--config $PROMPT_CONFIG 
--model "$MODEL_PROVIDER/$MODEL_NAME" 
--workers $WORKERS 
--slice $SLICE 
--environment-class "$ENVIRONMENT_CLASS" 
--output $OUTPUT_DIR
\n"

"$SWEBENCH_PATH/$SWEBENCH_VENV_NAME/bin/vica-extra" swebench \
    --subset $SUBSET \
    --split $SPLIT \
    --config $PROMPT_CONFIG \
    --model "$MODEL_PROVIDER/$MODEL_NAME" \
    --workers $WORKERS \
    --slice $SLICE \
    --environment-class "$ENVIRONMENT_CLASS" \
    --output $OUTPUT_DIR

rm -rf ./results/latest_output
cp -r $OUTPUT_DIR ./results/latest_output
