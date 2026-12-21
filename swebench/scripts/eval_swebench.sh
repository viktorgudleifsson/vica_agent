#!/usr/bin/env bash
set -euo pipefail

SWEBENCH_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SWEBENCH_PATH/config/swebench.env"

EVAL_FILE="$SWEBENCH_PATH/results/latest_output/preds.json"
OUTPUT_DIR="$SWEBENCH_PATH/evaluations"
NAME=""
SPLIT=dev
WORKERS=2

HELP_MSG="
Usage: $0
-e|--eval FILE          Predictions file [default: results/latest_output/preds.json]
-o|--output OUTPUT_DIR  Evaluation report directory [default: evaluations/]
-n|--name NAME          Evaluation run ID [default: prediction directory + timestamp]
-s|--split SPLIT        Dataset split [default: dev]
-w|--workers WORKERS    Number of evaluation workers [default: 2]
-h|--help               Show usage
"

while [[ $# -gt 0 ]]; do
    case "$1" in
        -e|--eval)
            EVAL_FILE="$2"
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
        -w|--workers)
            WORKERS="$2"
            shift 2
            ;;
        -h|--help)
            printf '%s\n' "$HELP_MSG"
            exit 0
            ;;
        *)
            printf "Unknown argument: %s\n" "$1"
            printf '%s\n' "$HELP_MSG"
            exit 1
            ;;
    esac
done

# Verify that the predictions file exists.
if [[ ! -f "$EVAL_FILE" ]]; then
    printf "Predictions file does not exist: %s\n" "$EVAL_FILE" >&2
    exit 1
fi

# Generate a default run ID unless explicitly specified.
if [[ -z "$NAME" ]]; then
    NAME="$(basename "$(dirname "$EVAL_FILE")")_$(date +%Y%m%d_%H%M%S)"
fi

# Resolve absolute paths before changing working directory.
EVAL_FILE="$(realpath "$EVAL_FILE")"
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(realpath "$OUTPUT_DIR")"

cd "$SWEBENCH_PATH"

"$SWEBENCH_PATH/$SWEBENCH_VENV_NAME/bin/swebench" eval SWE-bench/SWE-bench_Lite \
    -p "$EVAL_FILE" \
    --split "$SPLIT" \
    --workers "$WORKERS" \
    --report-dir "$OUTPUT_DIR" \
    --run-id "$NAME"