#!/bin/bash
# Build a static, self-contained `st` terminal.
#
# Usage: ./build.sh
#
# Steps:
#   1. verify build prerequisites (musl toolchain, pkg-config, python3, gperf...)
#   2. if $PREFIX/lib/pkgconfig/x11.pc is missing, build all dependencies
#      statically with musl into ./prefix (see build-deps.sh)
#   3. compile st itself (config.mk reads PREFIX, default ./prefix)
#   4. strip the binary and install a self-contained fonts.conf
#
# The resulting ./st is statically linked (musl) and can be copied to an old
# glibc host (e.g. RHEL6) and run directly.
set -e

cd "$(dirname "$0")"
REPO="$(pwd)"
PREFIX="$REPO/prefix"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/share/pkgconfig"

# ---- prerequisites ----
need() { command -v "$1" >/dev/null 2>&1 || { echo "ERROR: missing required tool: $1"; missing=1; }; }
missing=0
need musl-gcc
need ar
need ranlib
need pkg-config
need wget
need tar
need make
need gcc
need python3
need gperf
if [ "$missing" = "1" ]; then
  echo ""
  echo "Install on Debian/Ubuntu:"
  echo "  sudo apt-get update && sudo apt-get install -y \\"
  echo "    musl-tools pkg-config wget tar make gcc python3 gperf"
  exit 1
fi

# ---- dependencies ----
if [ ! -f "$PREFIX/lib/pkgconfig/x11.pc" ]; then
  echo "==> Dependencies not found, building them into $PREFIX"
  ./build-deps.sh "$PREFIX"
else
  echo "==> Using existing dependencies in $PREFIX"
fi

# ---- build st ----
echo "==> Building st"
PREFIX="$PREFIX" make -j"$(nproc)" 2>&1 | tail -20
[ -x ./st ] || { echo "ERROR: st binary was not produced"; exit 1; }

# ---- strip ----
musl-strip ./st 2>/dev/null || strip ./st 2>/dev/null || true

# ---- self-contained fontconfig config ----
mkdir -p "$PREFIX/etc/fonts"
if [ -f "$REPO/fonts/fonts.conf" ]; then
  cp "$REPO/fonts/fonts.conf" "$PREFIX/etc/fonts/fonts.conf"
fi

echo ""
echo "=== Build complete: $REPO/st ==="
file ./st
echo ""
echo "Deploy example:"
echo "  scp ./st user@oldhost:~/.local/bin/"
echo "  # on the host, point fontconfig at the bundled config if needed:"
echo "  export FONTCONFIG_PATH=$PREFIX/etc/fonts"
