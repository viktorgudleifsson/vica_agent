# Instructions for the different scripts, how to run them and what they do!

## vLLM

### setup_vllm
The `setup_vllm.sh` creates and installs relevant libraries and packages, along with creating or fetching relevant folders for logging, configuration and run script. The structure of the setup script is the following:
- Fetch the `config file` for vllm from git and export environment variables.
- Create `vllm folder`, `venv` and install `vllm` using pip.
- Fetch custom parsers and run script from git.

### run_qwen2_5_coder
The `run_qwen2_5_coder.sh` is used to run the Qwen/Qwen2.5-Coder-XB-Instruct models for model sizes (7B, 14B, 32B). The script can be run using different flags seen below along with the `vllm serve` command:
```
nohup vllm serve $MODEL_NAME \
    --enable-auto-tool-choice \
    $PARSER_OPTIONS \
    --host $HOST \
    --port $PORT \
    --max-model-len $MAX_MODEL_LEN \
    --max-num-active-seqs $MAX_NUM_SEQ \
    --gpu-memory-utilization $GPU_UTIL
    > ~/logs/vllm.log 2>&1 &
```
*Flags:*
```
--size SIZE (Size of the model)
--parser PARSER (Tool parser)
--host HOST (Host name)
--port PORT (Port number)
--gpu-util GPU_UTILIZATION (GPU memory to be used)
--max-model-len MAX_MODEL_LEN (Model context length)
--max-seq MAX_NUM_SEQ (Maximum number of requests the scheduler admits into RUNNING)
```


## SWE-bench

### setup_swebench
The `setup_swebench.sh` creates and fetches the `minisweagent`. The structure of the setup script is the following:
- Fetch the `config file` for swebench from git and export environment variables.
- Create `swebench folder`, `venv` and install `mini-swe-agent` using pip.
- Fetching prompt instructions and run script from git.

### run_swebench
The `run_swebench.sh` runs the benchmark SWE-bench Lite and sends requests to `http://localhost:8000/v1`. The benchmark run looks like below:

```
mini-extra swebench \
    --subset $SUBSET \
    --split $SPLIT \
    --config ./swebench.yaml \
    --model "$MODEL_PROVIDER/$MODEL_NAME" \
    --workers WORKERS \
    --slice 0:1 \
    --environment-class "$ENVIRONMENT_CLASS" \
    --output $OUTPUT_DIR
```