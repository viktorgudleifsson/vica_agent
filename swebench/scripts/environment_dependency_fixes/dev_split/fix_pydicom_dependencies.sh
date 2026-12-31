#!/bin/sh

# Correct environment-related test failures in SWE-bench Lite pydicom
# dev instances.
#
# Dependency corrections:
#   1139, 1413: pytest 7.4.4 and NumPy 1.23.5
#   1256, 1694: pytest 6.2.5 and NumPy 1.23.5
#   901: UTF-8 locale for Python 3.6
#
# Automatically preload external test data using pydicom-data 1.0.0
# and the original download URLs where necessary.
#
# All required test data is verified against the repository's original
# SHA-256 hashes. No repository source code or tests are modified.
# No manually prepared files are required.
#
# Usage:
#   ./fix_pydicom_dependencies.sh           Apply corrections
#   ./fix_pydicom_dependencies.sh --restore Restore original images

# --fix (default) skips local images whose vica.fix.version label matches
# fix_version. Missing, unlabeled or outdated images are pulled and repaired.
# --restore always pulls the current published tags. No local backup is created.
set -eu

# Increment when changing the repair or test data preparation.
fix_version="1"

case "${1:-fix}" in
    fix|--fix)
        mode=fix
        ;;
    restore|--restore)
        mode=restore
        ;;
    -h|--help)
        echo "Usage: $0 [--fix|--restore]"
        exit 0
        ;;
    *)
        echo "Invalid argument: $1" >&2
        exit 1
        ;;
esac

python="/opt/miniconda3/envs/testbed/bin/python"

if [ "$mode" = fix ]; then
    build_context=$(mktemp -d)
    trap 'rm -rf "$build_context"' 0

    cat > "$build_context/prepare_test_data.py" <<'PY'
"""Populate the pydicom test data cache with verified files."""

import hashlib
import json
import shutil
import time
import urllib.request
from pathlib import Path

repo = Path("/testbed/pydicom/data")
source = Path("/tmp/pydicom-data-package/data_store/data")
cache = Path("/root/.pydicom/data")

urls = json.loads((repo / "urls.json").read_text())
hashes = json.loads((repo / "hashes.json").read_text())

cache.mkdir(parents=True, exist_ok=True)


def matches(path, expected_hash):
    return (
        path.is_file()
        and hashlib.sha256(path.read_bytes()).hexdigest() == expected_hash
    )


def download(url, destination, expected_hash):
    temporary = destination.with_suffix(destination.suffix + ".part")

    for attempt in range(1, 4):
        try:
            request = urllib.request.Request(
                url, headers={"User-Agent": "pydicom-test-data-setup"}
            )

            with urllib.request.urlopen(request, timeout=60) as response:
                with temporary.open("wb") as output:
                    shutil.copyfileobj(response, output)

            if not matches(temporary, expected_hash):
                raise ValueError("SHA-256 hash mismatch")

            temporary.replace(destination)
            return

        except Exception as error:
            temporary.unlink(missing_ok=True)
            print(f"Download attempt {attempt}/3 failed: {error}", flush=True)

            if attempt == 3:
                raise

            time.sleep(2)


for name, url in urls.items():
    expected_hash = hashes[name]
    destination = cache / name

    if matches(destination, expected_hash):
        print(f"Already verified: {name}")

    elif matches(source / name, expected_hash):
        shutil.copyfile(source / name, destination)
        print(f"Copied from pydicom-data: {name}")

    else:
        print(f"Downloading original file: {name}", flush=True)
        download(url, destination, expected_hash)

    if not matches(destination, expected_hash):
        raise RuntimeError(f"Data verification failed: {name}")

print(f"Verified {len(urls)}/{len(urls)} test data files")
PY
fi

for id in 1139 1256 1413 1694 901; do
    image="swebench/sweb.eval.x86_64.pydicom_1776_pydicom-$id:latest"

    # Check before pulling, since a pull replaces the local tag.
    if [ "$mode" = fix ] && installed_version=$(docker image inspect \
        --format '{{index .Config.Labels "vica.fix.version"}}' "$image" 2>/dev/null) &&
        [ "$installed_version" = "$fix_version" ]; then
        printf '\nSkipping pydicom-%s (fix version %s already applied).\n' "$id" "$fix_version"
        continue
    fi

    echo "Pulling original image: $image"
    docker pull "$image"

    if [ "$mode" = restore ]; then
        continue
    fi

    echo "Applying environment corrections to pydicom-$id"

    case "$id" in
        1139|1413)
            pytest_version="7.4.4"
            ;;
        1256|1694)
            pytest_version="6.2.5"
            ;;
        901)
            docker build --label "vica.fix.version=$fix_version" -t "$image" - <<EOF
FROM $image

ENV LC_ALL=C.utf8

RUN $python -c "import sys; assert sys.getfilesystemencoding() == 'utf-8'"
EOF
            continue
            ;;
    esac

    docker build --label "vica.fix.version=$fix_version" -t "$image" -f - "$build_context" <<EOF
FROM $image

RUN $python -m pip install --no-cache-dir \
    pytest==$pytest_version \
    numpy==1.23.5

RUN $python -c "import pytest, numpy; \
    assert pytest.__version__ == '$pytest_version'; \
    assert numpy.__version__ == '1.23.5'"

COPY prepare_test_data.py /tmp/prepare_test_data.py

RUN $python -m pip install --no-cache-dir --no-deps \
    --target /tmp/pydicom-data-package pydicom-data==1.0.0 \
    && $python /tmp/prepare_test_data.py \
    && rm -rf /tmp/pydicom-data-package /tmp/prepare_test_data.py
EOF

done

echo "Pydicom environment operation completed: $mode"