#!/bin/sh
# Repair the SWE-bench Lite PyVista dev image for 4315, retaining its tag.
# Install Xvfb and Mesa for headless software rendering. Pin VTK to 9.2.6
# for compatibility with older PyVista and verify off-screen rendering
# using the system C++ runtime to avoid Conda and Mesa incompatibilities.
# Usage: bash fix_pyvista_dependencies.sh [--fix|--restore]
# Both modes also accept their names without leading dashes.
# --fix (default) skips the local image if vica.fix.version matches
# fix_version. Otherwise it pulls the published image and applies the fix.
# --restore always pulls the current published tag. No local backup is created.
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

for id in 4315; do
    image="swebench/sweb.eval.x86_64.pyvista_1776_pyvista-${id}:latest"

    # Check before pulling, since a pull replaces the local tag.
    if [ "$mode" = fix ] && installed_version=$(docker image inspect \
        --format '{{index .Config.Labels "vica.fix.version"}}' "$image" 2>/dev/null) &&
        [ "$installed_version" = "$fix_version" ]; then
        printf '\nSkipping pyvista-%s (fix version %s already applied).\n' "$id" "$fix_version"
        continue
    fi

    printf '\nPulling original image for pyvista-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        printf 'Installing [libgl1, libxrender1, xvfb, xauth, libgl1-mesa-dri, VTK 9.2.6] for pyvista-%s\n' "$id"

        docker build --label "vica.fix.version=$fix_version" -t "$image" - <<EOF
FROM $image

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libgl1 libxrender1 xvfb xauth libgl1-mesa-dri && \
    rm -rf /var/lib/apt/lists/*

RUN /opt/miniconda3/envs/testbed/bin/python -m pip install \
    --no-cache-dir --no-deps "vtk==9.2.6"

RUN LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a \
    env LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libstdc++.so.6 \
    /opt/miniconda3/envs/testbed/bin/python -c "import pyvista, vtk; assert vtk.vtkVersion.GetVTKVersion() == '9.2.6'; p = pyvista.Plotter(off_screen=True); p.add_mesh(pyvista.Sphere()); p.show()"
EOF
    fi
done

printf '\nCompleted: %s for affected pyvista images.\n' "$mode"
