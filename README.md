# vica_agent
There are two main projects!
- vllm project that runs the model inference on a DGX Spark.
- swebench that is for running the benchmark and evaluation.

uv version used is `0.13.12`!
To download `uv 0.13.12` use the following command: `curl -LsSf https://astral.sh/uv/0.13.12/install.sh | sh`

To fetch the setup scripts use the following commands:
*setup_dgx_spark_vllm (setup file sent to home directory):* 
```
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/script/setup_dgx_spark_vllm.sh -o $HOME/setup_dgx_spark_vllm.sh
chmod +x $HOME/setup_dgx_spark_vllm.sh
```

*setup_generic_vllm (setup file sent to home directory):* 
```
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/vllm/script/setup_generic_vllm.sh -o $HOME/setup_generic_vllm.sh
chmod +x $HOME/setup_generic_vllm.sh
```

*setup_swebench (setup file is set to your current path):* 
```
curl -L -H "Cache-Control: no-cache" -H "Pragma: no-cache" \
    https://raw.githubusercontent.com/viktorgudleifsson/vica_agent/main/swebench/script/setup_swebench.sh -o setup_swebench.sh
chmod +x setup_swebench.sh
```

The benchmark we are running is SWE-bench Lite, containing the following repositories:

*Repository (number of appearances in Lite)*
- *django (127):*       https://github.com/django/django
- *sympy (80):*         https://github.com/sympy/sympy
- *pytest (20):*        https://github.com/pytest-dev/pytest
- *matplotlib (18):*    https://github.com/matplotlib/matplotlib
- *sphinx (15):*        https://github.com/sphinx-doc/sphinx
- *scikit-learn (12):*  https://github.com/scikit-learn/scikit-learn
- *astropy (10):*       https://github.com/astropy/astropy
- *xarray (8):*         https://github.com/pydata/xarray
- *requests (4):*       https://github.com/psf/requests
- *pylint (3):*         https://github.com/pylint-dev/pylint
- *flask (2):*          https://github.com/pallets/flask