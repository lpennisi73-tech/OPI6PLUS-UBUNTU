#!/bin/sh
# Lance une commande avec le Mesa corrigé (test, n'affecte pas le système)
export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/src/build/sky1-kernel/mesa-test/share/glvnd/egl_vendor.d/50_mesa.json
export LD_LIBRARY_PATH=/usr/src/build/sky1-kernel/mesa-test/lib/aarch64-linux-gnu
export LIBGL_DRIVERS_PATH=/usr/src/build/sky1-kernel/mesa-test/lib/aarch64-linux-gnu/dri
exec "$@"
