#!/bin/sh
# Repair all six SWE-bench Lite Astropy test images, retaining their tags.
# 6938, 7746: remove unused external pyerfa and rebuild the bundled
#   extensions against NumPy 1.14.6 for historical NumPy APIs.
# 12907: NumPy 1.23.5, pytest 7.1.2 and a 20000-digit conversion limit.
# 14182, 14365: NumPy 1.23.5. 14995: retain stock Python dependencies.
# For the four newer images only, start the repository test clock at
# the parent of the SWE-bench image commit (expired IERS and ERFA dates).
# Use /usr/local/bin/vica-astropy-pytest in place of pytest for repository
# tests on all six images. Ordinary pytest and grading keep the real clock.
# Usage: bash fix_astropy_dependencies.sh [--fix|--restore]
# --fix (default) skips local images whose vica.fix.version label matches
# fix_version. Missing, unlabeled or outdated images are pulled and repaired.
# --restore always pulls the current published tags. No local backup is created.
set -eu

# Increment when changing the repair or repository test runner.
fix_version="1"

usage() { printf 'Usage: %s [--fix|--restore]\n' "$0"; }
if [ "$#" -gt 1 ]; then usage >&2; exit 1; fi
case "${1:-fix}" in
    fix|--fix) mode=fix ;;
    restore|--restore) mode=restore ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
esac

if [ "$mode" = fix ]; then
    context=$(mktemp -d)
    trap 'rm -rf "$context"' 0
    cat > "$context/Dockerfile" <<'DOCKER'
ARG BASE
FROM ${BASE}
ARG INSTANCE
COPY prepare.sh /tmp/vica-prepare.sh
COPY run-tests /usr/local/bin/vica-astropy-pytest
RUN /bin/bash /tmp/vica-prepare.sh "$INSTANCE" && rm /tmp/vica-prepare.sh
DOCKER

    cat > "$context/run-tests" <<'RUNNER'
#!/bin/sh
set -eu
if [ -f /opt/vica-astropy/test.env ]; then
    . /opt/vica-astropy/test.env
fi
exec /opt/miniconda3/envs/testbed/bin/pytest "$@"
RUNNER

    cat > "$context/prepare.sh" <<'PREPARE'
set -e
source /opt/miniconda3/etc/profile.d/conda.sh
conda activate testbed
set -u
cd /testbed
id=$1
runner=/usr/local/bin/vica-astropy-pytest
chmod 755 "$runner"
before=$(git status --porcelain)
case "$id" in
    6938|7746)
        python -m pip uninstall -y pyerfa
        python -m pip install --no-cache-dir --no-deps numpy==1.14.6
        python setup.py build_ext --inplace --force
        python -m pip check
        python -c 'import numpy, astropy._erfa; assert numpy.__version__ == "1.14.6"'
        ;;
    12907|14182|14365|14995)
        case "$id" in
            12907)
                python -m pip install --no-cache-dir numpy==1.23.5 pytest==7.1.2
                python -c 'import pytest; assert pytest.__version__ == "7.1.2"'
                ;;
            14182|14365)
                python -m pip install --no-cache-dir --no-deps numpy==1.23.5
                ;;
        esac
        if [ "$id" != 14995 ]; then
            python -c 'import numpy; assert numpy.__version__ == "1.23.5"'
        fi
        apt-get update
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libfaketime
        rm -rf /var/lib/apt/lists/*
        lib=/usr/lib/x86_64-linux-gnu/faketime/libfaketime.so.1
        test -r "$lib"
        epoch=$(git show -s --format=%ct HEAD^)
        stamp=$(date -u -d "@$epoch" "+%Y-%m-%d %H:%M:%S")
        echo "astropy-$id: $(git rev-parse HEAD^) at $stamp UTC"
        mkdir -p /opt/vica-astropy
        config=/opt/vica-astropy/test.env
        {
            echo "export TZ=UTC"
            echo "export FAKETIME='@$stamp'"
            echo "export FAKETIME_DONT_FAKE_MONOTONIC=1"
            echo "export LD_PRELOAD=$lib"
            if [ "$id" = 12907 ]; then
                echo "export PYTHONINTMAXSTRDIGITS=20000"
            fi
        } > "$config"
        (
            . "$config"
            python -c 'import sys,time; assert abs(time.time()-int(sys.argv[1])) < 60' "$epoch"
        )
        ;;
    *) exit 1 ;;
esac
"$runner" --version
after=$(git status --porcelain)
if [ "$before" != "$after" ]; then
    printf 'Repository status changed during build:\n%s\n' "$after" >&2
    exit 1
fi
PREPARE
fi

for id in 6938 7746 12907 14182 14365 14995; do
    image="swebench/sweb.eval.x86_64.astropy_1776_astropy-${id}:latest"

    # Check before pulling, since a pull replaces the local tag.
    if [ "$mode" = fix ] && installed_version=$(docker image inspect \
        --format '{{index .Config.Labels "vica.fix.version"}}' "$image" 2>/dev/null) &&
        [ "$installed_version" = "$fix_version" ]; then
        printf '\nSkipping astropy-%s (fix version %s already applied).\n' "$id" "$fix_version"
        continue
    fi

    printf '\nPulling original image for astropy-%s\n' "$id"
    docker pull "$image"
    if [ "$mode" = fix ]; then
        printf 'Applying environment corrections to astropy-%s\n' "$id"
        docker build --build-arg "BASE=$image" --build-arg "INSTANCE=$id" \
            --label "vica.fix.version=$fix_version" -t "$image" "$context"
    fi
done
printf '\nCompleted: %s for all six Astropy images.\n' "$mode"
