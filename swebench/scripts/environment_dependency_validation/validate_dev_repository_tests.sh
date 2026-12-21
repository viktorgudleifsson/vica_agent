#!/bin/sh
set -eu

output_dir="repository_test_validation/dev_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$output_dir"

summary="$output_dir/summary.tsv"
printf 'Instance\tExit code\tDuration (s)\n' > "$summary"

validate() {
    repo="$1"
    shift

    for id in "$@"; do
        instance="${repo}-${id}"
        image="swebench/sweb.eval.x86_64.${repo}-${id}:latest"
        logfile="$output_dir/${instance}.log"

        printf '\nValidating %s\n' "$instance"
        start=$(date +%s)

        exit_code=0

        docker run --rm --pull=never "$image" \
            bash -c '
                source /opt/miniconda3/bin/activate testbed &&
                cd /testbed &&
                pytest -q --tb=short -rf --disable-warnings
            ' > "$logfile" 2>&1 || exit_code=$?

        duration=$(($(date +%s) - start))

        printf '%s\t%s\t%s\n' \
            "$instance" "$exit_code" "$duration" >> "$summary"

        printf 'Exit code: %s | Duration: %ss\n' \
            "$exit_code" "$duration"

        tail -n 5 "$logfile"
    done
}

validate marshmallow-code_1776_marshmallow 1343 1359
validate pvlib_1776_pvlib-python 1072 1154 1606 1707 1854
validate pydicom_1776_pydicom 1139 1256 1413 1694 901
validate pylint-dev_1776_astroid 1196 1268 1333 1866 1978
validate pyvista_1776_pyvista 4315
validate sqlfluff_1776_sqlfluff 1517 1625 1733 1763 2419

printf "\nValidation of split 'dev' completed.\n"
printf "Results: %s\n" "$output_dir"
cat "$summary"
