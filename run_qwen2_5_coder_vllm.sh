#!/bin/bash
echo "Enter the desired size! (Either '7B', '14B' or '32B')"
read size

source $HOME/config/vllm.env
source $HOME/$VLLM_FOLDER/$VLLM_VENV_NAME/bin/activate

nohup vllm serve $MODEL_NAME \
    --enable-auto-tool-choice \
     --tool-call-parser hermes \
     --host 127.0.0.1 \
     --port 8000 \
     > ~/logs/vllm.log 2>&1 &