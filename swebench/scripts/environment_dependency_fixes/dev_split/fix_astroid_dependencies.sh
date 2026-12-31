#!/bin/sh
# Repair SWE-bench Lite dev images for astroid-1268 and astroid-1978.
# Pin setuptools to 59.8.0 for compatibility with older Astroid versions.
# Retain the original image tags.
# Usage: bash fix_astroid_dependencies.sh [--fix|--restore]
# --fix (default) skips local images whose vica.fix.version label matches
# fix_version. Missing, unlabeled or outdated images are pulled and repaired.
# --restore always pulls the current published tags. No local backup is created.
set -eu

# Increment when changing the repair.
fix_version="1"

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

    # Check before pulling, since a pull replaces the local tag.
    if [ "$mode" = fix ] && installed_version=$(docker image inspect \
        --format '{{index .Config.Labels "vica.fix.version"}}' "$image" 2>/dev/null) &&
        [ "$installed_version" = "$fix_version" ]; then
        printf '\nSkipping astroid-%s (fix version %s already applied).\n' "$id" "$fix_version"
        continue
    fi

    printf '\nPulling original image for astroid-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        printf 'Installing setuptools 59.8.0 for astroid-%s\n' "$id"
        docker build --label "vica.fix.version=$fix_version" -t "$image" - <<EOF
FROM $image
RUN /opt/miniconda3/envs/testbed/bin/python -m pip install --no-cache-dir "setuptools==59.8.0"
RUN /opt/miniconda3/envs/testbed/bin/python -c "import setuptools; assert setuptools.__version__ == '59.8.0'"
EOF
    fi
done

printf '\nCompleted: %s for both astroid images.\n' "$mode"