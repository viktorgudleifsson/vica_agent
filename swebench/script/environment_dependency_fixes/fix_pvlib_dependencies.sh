#!/bin/sh
set -eu

# This script rebuilds Docker images for affected pvlib task instances
# with pinned dependency versions to resolve compatibility and numerical
# precision issues in existing repository tests.

# ### USAGE (Ubuntu) ###
# `bash fix_pvlib_dependencies.sh`.
# (OR execute directly after updating permissions)
#
# Non-dashed args are accepted.
# Accepted args: [fix (=default), --fix, restore, --restore].

# Set mode, default is 'fix'.
# Run with flag '--restore' to restore original pvlib images.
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

    # Pull the original image, also ensuring repeated fixes start cleanly.
    printf '\nPulling original image for pvlib-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        numpy_version="1.23.5"

        # Resolve numerical precision failure specific to pvlib-1154.
        if [ "$id" = "1154" ]; then
            numpy_version="1.26.4"
        fi

        printf 'Installing [NumPy %s, Pandas 1.5.3, shapely<2, cftime 1.5.2] for pvlib-%s\n' "$numpy_version" "$id"
        docker build -t "$image" - <<EOF
FROM $image
RUN /opt/miniconda3/envs/testbed/bin/python -m pip install --no-cache-dir "numpy==${numpy_version}" "pandas==1.5.3" "shapely<2" "cftime==1.5.2"
RUN /opt/miniconda3/envs/testbed/bin/python -c "import numpy, pandas, shapely, cftime; assert numpy.__version__ == '${numpy_version}'; assert pandas.__version__ == '1.5.3'; assert int(shapely.__version__.split('.')[0]) < 2; assert cftime.__version__ == '1.5.2'"
EOF
    fi
done

printf '\nCompleted: %s for all five pvlib images.\n' "$mode"