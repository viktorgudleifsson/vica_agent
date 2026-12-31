#!/bin/sh
# Repair all five SWE-bench Lite pvlib dev images, retaining their tags.
# Pin NumPy to 1.23.5 for deprecated aliases used by older pvlib versions.
# Use pandas 1.5.3, Shapely < 2 and cftime 1.5.2.
# Disable AVX-512 optimizations to avoid numerical precision errors
# in angle-of-incidence calculations.
# Usage: bash fix_pvlib_dependencies.sh [--fix|--restore]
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

for id in 1072 1154 1606 1707 1854; do
    image="swebench/sweb.eval.x86_64.pvlib_1776_pvlib-python-${id}:latest"

    # Check before pulling, since a pull replaces the local tag.
    if [ "$mode" = fix ] && installed_version=$(docker image inspect \
        --format '{{index .Config.Labels "vica.fix.version"}}' "$image" 2>/dev/null) &&
        [ "$installed_version" = "$fix_version" ]; then
        printf '\nSkipping pvlib-%s (fix version %s already applied).\n' "$id" "$fix_version"
        continue
    fi

    printf '\nPulling original image for pvlib-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        numpy_version="1.23.5"

        printf 'Installing [NumPy %s, Pandas 1.5.3, shapely<2, cftime 1.5.2] for pvlib-%s\n' "$numpy_version" "$id"
        docker build --label "vica.fix.version=$fix_version" -t "$image" - <<EOF
FROM $image
ENV NPY_DISABLE_CPU_FEATURES=AVX512F,AVX512CD,AVX512_SKX,AVX512_CLX,AVX512_CNL,AVX512_ICL
RUN /opt/miniconda3/envs/testbed/bin/python -m pip install --no-cache-dir "numpy==${numpy_version}" "pandas==1.5.3" "shapely<2" "cftime==1.5.2"
RUN /opt/miniconda3/envs/testbed/bin/python -c "import numpy, pandas, shapely, cftime; assert numpy.__version__ == '${numpy_version}'; assert pandas.__version__ == '1.5.3'; assert int(shapely.__version__.split('.')[0]) < 2; assert cftime.__version__ == '1.5.2'"
EOF
    fi
done

printf '\nCompleted: %s for all five pvlib images.\n' "$mode"