#!/bin/sh
# Build script for Vortex Launcher
# Concatenates platform entry point + shared core, then compiles.
set -e

PB_DIR=/home/elza/Repository/Purebasic
PB_COMPILER="$PB_DIR/compilers/pbcompiler"
ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$ROOT/build"

mkdir -p "$BUILD"

build_platform() {
  local platform=$1   # windows | linux | macos
  local out=$2        # output executable name

  case "$platform" in
    windows) local pb_file="platformWindows.pb" ;;
    linux)   local pb_file="platformLinux.pb" ;;
    macos)   local pb_file="platformMacos.pb" ;;
  esac

  cat "$ROOT/$pb_file" \
      "$ROOT/src/core.pb" > "$BUILD/vortex_$platform.pb"

  echo "Compiling $platform → $out..."
  "$PB_COMPILER" -o "$BUILD/$out" "$BUILD/vortex_$platform.pb"
}

target="${1:-all}"

if [ "$target" = "windows" ] || [ "$target" = "all" ]; then
  build_platform windows vortex_windows
fi

if [ "$target" = "linux" ] || [ "$target" = "all" ]; then
  build_platform linux vortex_linux
fi

if [ "$target" = "macos" ] || [ "$target" = "all" ]; then
  build_platform macos vortex_macos
fi

echo "Done. Executables in $BUILD/"
