# SWE-bench

## Scripts

### setup_swebench
`setup_swebench.sh` creates the structure needed for benchmarking and evaluation. The setup is done using `uv sync`. To fetch the `setup_swebench.sh`:
```
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/script/setup_swebench.sh -o setup_swebench.sh
chmod +x setup_swebench.sh
```

### run_swebench
`run_swebench.sh` runs the benchmark SWE-bench Lite and can be run with the following flags:

```
--size SIZE (Size of the model) [default: 7B]
--subset SUBSET (Which subset of SWE-bench) [default: lite]
--split SPLIT (dev: for development set, test: for full set) [default: dev]
--slice SLICE (Slice the dataset) [default: all]
--workers WORKERS (Amount of workers) [default: 1]
--prompt PROMPT (What prompt configuration to use) [default: swebench]
```
Example usage (executed from `/swebench`):
```
bash scripts/run_swebench.sh \
    --size 14B \
    --subset lite \
    --split dev \
    --slice 0:5 \
    --workers 1 \
    --config vica_testing_enabled
```

### eval_swebench
`eval_swebench.sh` evaluates benchmark predictions, the following flags can be used:
```
-e|--eval FILE (File to evaluate) [default: swebench-lite/results/latest_output]
-o|--output OUTPUT_DIR (Output directory for evaluation results) [default: swebench-lite/evaluations/]
-n|--name NAME (Name for evaluation file) [default: EVAL_FILE basedirectory]
-s|--split SPLIT (dev: for development set, test: for full set [default:dev])
-h|--help
```