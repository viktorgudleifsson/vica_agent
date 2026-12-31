#!/bin/sh
# Run all SWE-bench Lite benchmark repairs in benchmark_split/ beside this script.
# Each fix_*_dependencies.sh checks its own image labels before applying fixes.
# Run sequentially and stop on the first failure. Rerun --fix to resume.
# --restore pulls every published image covered by these repair scripts.
#
# Usage: bash apply_benchmark_fixes.sh [--fix|--restore]
set -eu

usage() { printf 'Usage: %s [--fix|--restore]\n' "$0"; }
if [ "$#" -gt 1 ]; then usage >&2; exit 1; fi
case "${1:-fix}" in
    fix|--fix) mode=--fix ;;
    restore|--restore) mode=--restore ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
esac

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
fix_dir="$script_dir/benchmark_split"
if [ ! -d "$fix_dir" ]; then
    printf 'Missing repair directory: %s\n' "$fix_dir" >&2
    exit 1
fi

count=0
for script in "$fix_dir"/fix_*_dependencies.sh; do
    [ -f "$script" ] || continue
    printf '\n========== %s %s ==========\n' "${script##*/}" "$mode"
    bash "$script" "$mode" || {
        status=$?
        printf 'Failed: %s (exit %s)\n' "$script" "$status" >&2
        exit "$status"
    }
    count=$((count + 1))
done

if [ "$count" -eq 0 ]; then
    printf 'No fix_*_dependencies.sh scripts found in %s\n' "$fix_dir" >&2
    exit 1
fi
printf '\nCompleted %s for %s benchmark repair script(s).\n' "$mode" "$count"
