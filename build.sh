#!/bin/sh
# Build script for Vortex Launcher
# Concatenates platform entry point + shared core, then compiles.
set -e

PB_DIR=/home/elza/Repository/Purebasic
PB_COMPILER="$PB_DIR/compilers/pbcompiler"
ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$ROOT/build"

mkdir -p "$BUILD"

cat "$ROOT/src/launcher.pb" \
    "$ROOT/src/core.pb" > "$BUILD/vortex_linux.pb"

echo "Compiling linux → vortex_linux..."
"$PB_COMPILER" -t -o "$BUILD/vortex_linux" "$BUILD/vortex_linux.pb"

echo "Done. Executables in $BUILD/"
