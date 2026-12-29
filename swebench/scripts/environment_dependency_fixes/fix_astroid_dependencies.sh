#!/bin/sh
set -eu

# Pin setuptools to retain compatibility with older astroid versions.
# This resolves dependency-related repository test failures.

# Usage: bash fix_astroid_dependencies.sh [--fix|--restore]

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

for id in 1268 1978; do
    image="swebench/sweb.eval.x86_64.pylint-dev_1776_astroid-${id}:latest"

    printf '\nPulling original image for astroid-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        printf 'Installing setuptools 59.8.0 for astroid-%s\n' "$id"
        docker build -t "$image" - <<EOF
FROM $image
RUN /opt/miniconda3/envs/testbed/bin/python -m pip install --no-cache-dir "setuptools==59.8.0"
RUN /opt/miniconda3/envs/testbed/bin/python -c "import setuptools; assert setuptools.__version__ == '59.8.0'"
EOF
    fi
done

printf '\nCompleted: %s for both astroid images.\n' "$mode"