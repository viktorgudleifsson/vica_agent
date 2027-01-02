# ViCa Configs
Brief explanation of the configuration files in this directory.

The configuration files contain settings for the agent and models. The primary differences concern prompts and tool availability. These files **SHOULD ONLY DIFFER** as described in this document. All other settings should be identical across files.

The `/old` directory contains configurations not intended for running with current project state, and is only kept for reference. The configuration file `old/vica_base.yaml` contains the primary configuration used during development of the ViCa harness.

### File descriptions
- **vica_testing_enabled**:
    Enables repository test running of specific files via the MCP `run_tests` tool. Prompts adapted to include testing in the recommended workflow. This file contains little to no changes compared to `old/vica_base.yaml`.

- **vica_testing_disabled**:
    Disables test running through MCP tools. Prompts are altered versions of those in the `vica_testing_enabled` configuration, where test running instructions have been ablated and the resulting text has been minimally adapted.