# Description of experiments performed in fixing Qwen2.5-Coder not performing Hermes-style tool calls
**Carl Thölén**
This document briefly describes the experiments performed when fixing the tool calling capabilities of Qwen2.5-Coder. All experiments ran using the `Qwen2.5-Coder-7B-Instruct` model with 16k context length and a `step_limit` of 20. To speed up testing, most experiments targeted the task instance `sqlfluff__sqlfluff-1733`. The choice of task instance was made somewhat arbitrarily, the selection not being based on some specific characteristic of the task.

## Problem description
The model displayed an inability to follow structured `Hermes`-style tool calling. This requires the model to use JSON formatted `bash` commands wrapped in delimiters `<tool_call></tool_call>`. It was these delimiters that were the primary issue, with the model opting to use either delimiters `<tools></tools>`, or nothing at all, resulting in SWE-bench Lite task instances being terminated due to `RepeatedFormatError` after 3 failed attempts.

## Primary Solution
The issue is solved by running the model with a modified tokenizer. The modification ablates dedicated `Hermes`-style tool calling delimiter tokens, `<tool_call>` and `</tool_call>` (token IDs **151657** and **151658**, respectively) from the token vocabulary. This is done by setting them to some arbitrary unused strings, here
`<|ablation_unused_151657|>` and `<|ablation_unused_151658|>`.

This solution appears to work well, and has not, as far as I have been able to tell during (limited) testing, caused other issues. With this, `vLLM` should run with a `--tokenizer PATH-TO-MODIFIED-TOKENIZER-DIR` flag when serving the model. The tokenizer directory must contain files:

 - `tokenizer.json`, the modified tokenizer.
 - `tokenizer_config.json`, tokenizer config.
 - `chat_template.jinja`, chat template.
 - `config.json`, model config.

These files can be copied from the original tokenizer directory (likely at
`~/.cache/huggingface/hub/models--Qwen--Qwen2.5-Coder-7B-Instruct/snapshots/<commit_hash>/`), but only the tokenizer needs to be modified from the original version. Additionally, the chat template and model config files can be supplied using flags in the vLLM call if one wishes to use alternate versions.

Example call for starting with modified tokenizer, pointing to the new directory (i.e., not the `.json`-file):
```bash
nohup env TMPDIR="$HOME/.tmp" ~/.venvs/vllm/bin/vllm serve Qwen/Qwen2.5-Coder-7B-Instruct \
    --enable-auto-tool-choice \
    --tool-call-parser hermes \
    --max-model-len 16384 \
    --max-num-seqs 1 \
    --gpu-memory-utilization 0.45 \
    --host 127.0.0.1 \
    --port 8001 \
    --tokenizer ~/qwen_modified_tokenizer \
    > ~/logs/vllm_7b_tokenizer_ablated_original_template.log 2>&1 &
```

### Why tokenizer modification appears solves the issue
As mentioned, the original tokenizer vocabulary for `Qwen2.5-Coder-7B-Instruct` contains dedicated tokens for `<tool_call>` and `</tool_call>`. According to a [Hugging Face post](https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct/discussions/33), the weights for these tokens are nearly identical to those of unused tokens in the vocabulary, making the model highly unlikely to generate them during inference. The author of the post reasons that they do not seem to have been trained for the `Coder` version of the model, while they appear to be properly trained and distinct in the regular model version (`Qwen2.5-7B-Instruct`).

When testing, it appeared as if the presence of these dedicated tokens blocked the model from outputting the proper delimiters, even as sets of smaller tokens (i.e., something like `<` + `to` + `ol` + `_call` + `ing` + `>`). When these tokens were altered, the model was able to properly use the required `<tool_call>` delimiters, and tool calls were generally not rejected due to delimiter formatting errors. This worked without other modifications to prompts or chat template. Furthermore, despite only using a default `swebench_hermes.yaml`, model also stopped utilizing the previous, incorrect, `<tools>` delimiters. This is notable, as that `yaml` file, containing prompt configurations, did not provide explicit instructions to only use the `<tool_call>` delimiters.

## Other experiments
In the course of figuring out the tool calling problem and experimenting with various angles to solve the problem, I tested a few different configurations. **Most importantly, the custom `yaml` file** with prompt configurations modified to attempt to mitigate agent weaknesses, seemed to produce better results. Granted, it was not tested on a larger sample size, but I would still suggest we continue to build on that file rather than using the default one. 

This short list of examples of what had little to no effect may help to guide further testing of agent configurations.

 - **Adding explicit instructions for response structure to the model's chat template `.jinja` file on the remote:**<br>
 In an early attempt to force the model to use the `<tool_call>` delimiters, I tested putting information about the required response structure (reasoning -> tool call) in the model's chat template. This had no clear effect on the model's output. Later, when the tool calling was working thanks to the tokenizer modification, I tested this again to see if it had an effect on output quality. Once again, it did not seem to notably affect the generated responses.

 - **Changing the `<tool_call>` dedicated tokens to `<tools>` instead of ablating:**<br>
 While the model was unable to generate the `<tool_call>` delimiter, it instead often generated `<tools>`. The modification described in this item header was made to see if it would produce the opposite of the then current behavior, i.e., the model being unable to generate `<tools>` delimiters and instead producing `<tool_call>`. Despite being explicitly told to generate `<tools>`, the model would use `<tool_call>` delimiters with this configuration.

 - **Combinations of listed configurations:**<br>
 The above configurations were tested in different combinations, along with variations on the tokenizer modification. This yielded no notable results, and leaving the tokenizer with the ablation modification and using the default model chat template on the remote seems like the proper choice for now.

## Final notes
The modified tokenizer seems to allow for properly structured tool calls. However, the 7B model was still not able to solve any tested task instances with any of the interventions described here. Submitted patches were either incorrect or empty. Still, being able to view the model's reasoning as a part of the `THOUGHT` portion of the output is useful, and may assist us in choosing what adjustments to make next.

The model still occasionally gets stuck in output loops, seemingly due to poor reasoning decisions, and it sometimes does not properly follow the required structure for the JSON portion of tool calls. Further adjustments to the prompt and harness structure should be aimed at addressing this.
Another behavior that should be prevented is the model trying to read entire files using the `cat` command. This quickly fills up the model context, and we should instead give additional explicit instructions to avoid this behavior. The preferable approach is to search for and then read select rows, and providing examples of this in our prompts could help guide the model.

During some steps in the experiment run, the model seemed to get stuck on reasoning tasks. This presented as the model still clearly working on a problem, but never sending anything back to the local framework. The local framework timing out after 10 minutes (default behavior) and retrying the previous request allows the task to progress. This, however, seems to cause the model to drop whatever reasoning it was doing and start the current step anew. This is not a major problem, but could warrant further investigation. If we can not find the cause, we may be able to determine a suitable, shorter, timeout duration.

The VPN disconnecting is a somewhat annoying occurrence. Reconnecting has been possible when this happens, as long as vLLM was launched with the `nohup` command, but this requires paying close attention to the terminal. An auto-reconnect solution would be preferable.

## Suggested next steps
Test above solution on a larger portion (or all) of the `dev` dataset.

Compare post-fix performance with 14B and 32B models.

If performance is good on the larger models, experiment with explictly stating in the instructions to test code before handing in a solution (vs not).

Make `.yaml` adjustments to assist the model with the issues listed above (primarily JSON structure, reasoning loops, empty submissions, `cat` usage). If `.yaml` adjustments don't help, evaluate other framework interventions (blocking commands, warnings on repeated commands, etc.).