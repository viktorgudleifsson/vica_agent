# Instructions for the different scripts, how to run them and what they do!

## vLLM

### setup_dgx_spark_vllm
`setup_dgx_spark_vllm` sets up the vllm and required packages for the *DGX Spark* using `uv sync`. This setup is specific for the *DGX Spark* if you are using another machine use `setup_generic_vllm.sh`. `setup_dgx_spark_vllm` can be fetched using: 
```
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/script/setup_dgx_spark_vllm.sh -o $HOME/setup_dgx_spark_vllm.sh
chmod +x $HOME/setup_dgx_spark_vllm.sh
```

### setup_generic_vllm
`setup_generic_vllm` is more generic and can be used for machines other than *DGX_Spark*. The download is done using uv and pip. Fetching the setup can be done using the following:
```
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/script/setup_generic_vllm.sh -o $HOME/setup_generic_vllm.sh
chmod +x $HOME/setup_generic_vllm.sh
```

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


