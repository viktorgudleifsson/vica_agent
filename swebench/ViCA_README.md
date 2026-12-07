# SWE-bench with ViCa-agent
TODO: Improve README and align with others in project.


### Run ViCa example
From `root/swebench`:

```
uv run vica-extra swebench \
    --subset lite \
    --split dev \
    --slice 0:10 \
    --model hosted_vllm/Qwen/Qwen2.5-Coder-14B-Instruct \
    --model-class litellm \
    --config prompt/swebench_hermes_custom.yaml \
    --config model.model_kwargs.api_base=http://localhost:8000/v1 \
    --config agent.step_limit=20 \
    --config agent.cost_limit=0 \
    --environment-class docker \
    --workers 1 \
    --output results/vica_14b_test
```