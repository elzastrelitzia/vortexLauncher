#!/bin/sh
# Build and run the PureBasic test suite.
set -e

PB_DIR="${PB_DIR:-/home/elza/Repository/Purebasic}"
PB_COMPILER="$PB_DIR/compilers/pbcompiler"
ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD="$ROOT/build"

mkdir -p "$BUILD"

cd "$ROOT/tests"
"$PB_COMPILER" -t -o "$BUILD/vortex_tests" test.pb
"$BUILD/vortex_tests"
