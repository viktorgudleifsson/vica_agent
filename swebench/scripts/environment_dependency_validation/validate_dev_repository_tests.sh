#!/bin/bash
set -euo pipefail

# Validate repository tests for all SWE-bench Lite dev instances
# using the repository-specific test commands defined in ViCa agent.
#
# Usage: bash validate_dev_repository_tests.sh [workers]
# Default: 4 workers.

###
# Example uage:

# Four parallel workers (default)
# bash scripts/environment_dependency_validation/validate_dev_repository_tests.sh

# Eight parallel workers
# bash scripts/environment_dependency_validation/validate_dev_repository_tests.sh 8

# Sequential execution
# bash scripts/environment_dependency_validation/validate_dev_repository_tests.sh 1
###

workers="${1:-4}"

if ! [[ "$workers" =~ ^[1-9][0-9]*$ ]]; then
    printf 'Worker count must be a positive integer.\n' >&2
    exit 1
fi

output_dir="repository_test_validation/dev_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$output_dir/.results"

summary="$output_dir/summary.tsv"
printf 'Instance\tExit code\tDuration (s)\n' > "$summary"

instances=()

register() {
    local repo="$1"
    shift

    for id in "$@"; do
        instances+=("$repo $id")
    done
}

register marshmallow-code_1776_marshmallow 1343 1359
register pvlib_1776_pvlib-python 1072 1154 1606 1707 1854
register pydicom_1776_pydicom 1139 1256 1413 1694 901
register pylint-dev_1776_astroid 1196 1268 1333 1866 1978
register pyvista_1776_pyvista 4315
register sqlfluff_1776_sqlfluff 1517 1625 1733 1763 2419

total="${#instances[@]}"

validate() {
    local number="$1"
    local repo="$2"
    local id="$3"

    local instance="${repo}-${id}"
    local image="swebench/sweb.eval.x86_64.${instance}:latest"
    local logfile="$output_dir/${instance}.log"

    # Retrieve the repository-specific test command.
    local repo_name="${repo%%_1776_*}/${repo#*_1776_}"
    local test_command

    test_command=$(uv run --no-sync python -c '
import sys
from minisweagent.mcp.test_commands import REPO_TEST_COMMAND_KEYS, TEST_COMMAND_VALUES

print(TEST_COMMAND_VALUES[REPO_TEST_COMMAND_KEYS[sys.argv[1]]])
' "$repo_name")

    local start
    start=$(date +%s)

    local exit_code=0

    docker run --rm --pull=never "$image" \
        bash -c "
            source /opt/miniconda3/bin/activate testbed &&
            cd /testbed &&
            $test_command
        " > "$logfile" 2>&1 || exit_code=$?

    local duration=$(($(date +%s) - start))

    printf '%s\t%s\t%s\n' \
        "$instance" "$exit_code" "$duration" \
        > "$output_dir/.results/${number}.tsv"

    printf '[%s/%s] Completed %s | Exit code: %s | Duration: %ss\n' \
        "$number" "$total" "$instance" "$exit_code" "$duration"
}

printf 'Validating %s instances with %s workers.\n' "$total" "$workers"

# Execute instances with a limited number of concurrent workers.
for i in "${!instances[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge "$workers" ]; do
        wait -n || true
    done

    read -r repo id <<< "${instances[$i]}"
    number=$((i + 1))

    printf '[%s/%s] Validating %s-%s\n' \
        "$number" "$total" "$repo" "$id"

    validate "$number" "$repo" "$id" &
done

# Wait for all remaining workers.
wait

# Assemble summary in the original instance order.
for ((i = 1; i <= total; i++)); do
    cat "$output_dir/.results/${i}.tsv" >> "$summary"
done

rm -r "$output_dir/.results"

printf "\nValidation of split 'dev' completed.\n"
printf "Results: %s\n" "$output_dir"
cat "$summary"