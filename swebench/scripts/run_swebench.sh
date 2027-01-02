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
CONFIG=vica_testing_enabled
OUTPUT_DIR=""

HELP_MSG="
Usage:
$0
    --size SIZE (Size of the model)
    --subset SUBSET (Which subset of SWE-bench [default: lite])
    --split SPLIT (dev: for development set, test: for full set [default:dev])
    --slice SLICE (Slice the dataset)
    --workers WORKERS (Amount of workers)
    --config CONFIG (Configuration to use [default: vica_testing_enabled])
    --output OUTPUT_DIR (Custom output directory [default: timestamp-based])
    \n"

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
        --config)
            CONFIG="$2"
            shift 2
            ;;
        --output)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        -h|--help)
            printf "$HELP_MSG"
            exit 0
            ;;
        *)
            printf "Unknown argument: %s\n" "$1"
            printf "$HELP_MSG"
            exit 1
            ;;
    esac
done

CONFIG_PATH="$SWEBENCH_PATH/config/$CONFIG.yaml"

if [[ ! -f "$CONFIG_PATH" ]]; then
    printf "Configuration does not exist: %s\n" "$CONFIG_PATH" >&2
    exit 1
fi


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

if [[ -z "$OUTPUT_DIR" ]]; then
    OUTPUT_DIR="$SWEBENCH_PATH/results/${MODEL_NAME//./_}/output_$(date +%Y%m%d_%H%M)"
fi

OUTPUT_DIR="$(realpath -m "$OUTPUT_DIR")"

if [[ "$OUTPUT_DIR" == "$SWEBENCH_PATH/results/latest_output" ||
      "$OUTPUT_DIR" == "$SWEBENCH_PATH/results/latest_output/"* ]]; then
    printf "Cannot use latest_output as the output directory.\n" >&2
    exit 1
fi


printf "\nRunning %s
With these settings:
--subset %s
--split %s
--config %s
--model %s
--workers %s
--slice %s
--environment-class %s
--output %s\n\n" \
    "$MODEL_NAME" \
    "$SUBSET" \
    "$SPLIT" \
    "$CONFIG_PATH" \
    "$MODEL_PROVIDER/$MODEL_NAME" \
    "$WORKERS" \
    "$SLICE" \
    "$ENVIRONMENT_CLASS" \
    "$OUTPUT_DIR"

"$SWEBENCH_PATH/$SWEBENCH_VENV_NAME/bin/vica-extra" swebench \
    --subset "$SUBSET" \
    --split "$SPLIT" \
    --config "$CONFIG_PATH" \
    --model "$MODEL_PROVIDER/$MODEL_NAME" \
    --workers "$WORKERS" \
    --slice "$SLICE" \
    --environment-class "$ENVIRONMENT_CLASS" \
    --output "$OUTPUT_DIR"

rm -rf ./results/latest_output
cp -r "$OUTPUT_DIR" ./results/latest_output