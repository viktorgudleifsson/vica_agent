#!/bin/sh
# Repair all five SWE-bench Lite SQLFluff dev images, retaining their tags.
# Install the example plugin required by SQLFluff's core test suite.
# The ViCa agent's repository-specific test command excludes the separate
# dbt integration suite.
# Usage: bash fix_sqlfluff_dependencies.sh [--fix|--restore]
# Both modes also accept their names without leading dashes.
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

for id in 1517 1625 1733 1763 2419; do
    image="swebench/sweb.eval.x86_64.sqlfluff_1776_sqlfluff-${id}:latest"

    # Check before pulling, since a pull replaces the local tag.
    if [ "$mode" = fix ] && installed_version=$(docker image inspect \
        --format '{{index .Config.Labels "vica.fix.version"}}' "$image" 2>/dev/null) &&
        [ "$installed_version" = "$fix_version" ]; then
        printf '\nSkipping sqlfluff-%s (fix version %s already applied).\n' "$id" "$fix_version"
        continue
    fi

    printf '\nPulling original image for sqlfluff-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        printf 'Installing example plugin for sqlfluff-%s\n' "$id"
        docker build --label "vica.fix.version=$fix_version" -t "$image" - <<EOF
FROM $image
RUN cd /testbed && /opt/miniconda3/envs/testbed/bin/python -m pip install --no-cache-dir --no-deps -e plugins/sqlfluff-plugin-example
EOF
    fi
done

printf '\nCompleted: %s for all five sqlfluff images.\n' "$mode"
