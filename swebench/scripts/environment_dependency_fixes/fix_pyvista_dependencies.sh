#!/bin/sh
set -eu

# This script rebuilds Docker images for affected pyvista task instances
# with missing system dependencies required by VTK.
#
# Install Xvfb and Mesa to support headless software rendering.
# Use the system C++ runtime when rendering to avoid incompatibilities
# between Conda's C++ runtime and Mesa.
# Pin VTK to 9.2.6 to retain compatibility with older PyVista versions.

# ### USAGE (Ubuntu) ###
# `bash fix_pyvista_dependencies.sh`.
# (OR execute directly after updating permissions)
#
# Non-dashed args are accepted.
# Accepted args: [fix (=default), --fix, restore, --restore].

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

    # Pull the original image, also ensuring repeated fixes start cleanly.
    printf '\nPulling original image for pyvista-%s\n' "$id"
    docker pull "$image"

    if [ "$mode" = fix ]; then
        printf 'Installing [libgl1, libxrender1, xvfb, xauth, libgl1-mesa-dri, VTK 9.2.6] for pyvista-%s\n' "$id"

        docker build -t "$image" - <<EOF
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