#!/bin/sh
set -eu

# Install the example plugin required by SQLFluff's core test suite.
# The separate dbt integration suite is excluded through the
# repository-specific test command in ViCa agent.

# Usage: bash fix_sqlfluff_dependencies.sh [--fix|--restore]

case "${1:-fix}" in
    fix|--fix) mode=fix ;;
    restore|--restore) mode=restore ;;
    -h|--help)
        printf 'Usage: %s [--fix|--restore]\n' "$0"
        exit 0
        ;;
    *)
        printf 'Usage: %s [--fix|--restore]\n' "$0" >&2
        exit 1
        ;;
esac

for id in 1517 1625 1733 1763 2419; do
    image="swebench/sweb.eval.x86_64.sqlfluff_1776_sqlfluff-${id}:latest"

    printf '\nPulling original image for sqlfluff-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        printf 'Installing example plugin for sqlfluff-%s\n' "$id"
        docker build -t "$image" - <<EOF
FROM $image
RUN cd /testbed && /opt/miniconda3/envs/testbed/bin/python -m pip install --no-cache-dir --no-deps -e plugins/sqlfluff-plugin-example
EOF
    fi
done

printf '\nCompleted: %s for all five sqlfluff images.\n' "$mode"