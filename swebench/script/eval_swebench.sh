#!/usr/bin/env bash
set -euo pipefail

SWEBENCH_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SWEBENCH_PATH/config/swebench.env"

EVAL_FILE=$SWEBENCH_PATH/results/latest_output/preds.json
OUTPUT_DIR=$SWEBENCH_PATH/evaluations/
NAME="$(basename "$(dirname $EVAL_FILE)")"
SPLIT=dev

HELP_MSG="
Usage $0
-e|--eval FILE (File to evaluate) [default: swebench-lite/results/latest_output]
-o|--output OUTPUT_DIR (Output directory for evaluation results) [default: swebench-lite/evaluations/]
-n|--name NAME (Name for evaluation file) [default: EVAL_FILE basedirectory]
-s|--split SPLIT (dev: for development set, test: for full set [default:dev])
-h|--help
"
while [[ $# -gt 0 ]]; do
    case "$1" in
        -e|--eval)
            EVAL_FILE="$2"
            NAME="$(basename "$(dirname $EVAL_FILE)")"
            shift 2
            ;;
        -o|--output)
            OUTPUT_DIR="$2"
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
            printf '%s\n' "$HELP_MSG"
            exit 0
            ;;
        *)
            echo "Unknown argument: $1"
            printf '%s\n' "$HELP_MSG"
            exit 1
            ;;
    esac
done


mkdir -p "$OUTPUT_DIR"

"$SWEBENCH_PATH/$SWEBENCH_VENV_NAME/bin/swebench" eval princeton-nlp/SWE-bench_Lite \
    -p "$EVAL_FILE" \
    --split "$SPLIT" \
    --report-dir "$OUTPUT_DIR" \
    --run-id "$NAME"
