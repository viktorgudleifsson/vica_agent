#!/usr/bin/env bash
set -euo pipefail

source $HOME/.config/mini-swe-agent/.env

EVAL_FILE=$SWEBENCH_PATH/results/latest_output/preds.json
OUTPUT=$SWEBENCH_PATH/evaluations/
NAME="$(basename "$(dirname $EVAL_FILE)")"
SPLIT=dev
while [[ $# -gt 0 ]]; do
    case "$1" in
        -e|--eval)
            EVAL_FILE="$2"
            NAME="$(basename "$(dirname $EVAL_FILE)")"
            shift 2
            ;;
        -o|--output)
            OUTPUT="$2"
            shift 2
            ;;
        -n|--name)
            NAME="$2"
            shift 2
            ;;
        -s|--split)
            SPLIT="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [-e|--eval FILE] [-o|--output DIR] []"
            exit 0
            ;;
        *)
            echo "Unknown argument: $1"
            exit 1
            ;;
    esac
done

source $SWEBENCH_PATH/.venv/bin/activate

swebench eval lite \
    -p $EVAL_FILE \
    --split $SPLIT \
    --report-dir $OUTPUT \
    --run-id $NAME