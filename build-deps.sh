#!/bin/bash
# Build all static dependencies for st into $PREFIX using musl-gcc.
# Usage: build-deps.sh [PREFIX]
#
# This downloads each dependency tarball (into ./tarballs) and compiles it
# statically with musl, so the resulting `st` binary is self-contained and can
# run on old glibc systems (e.g. RHEL6) without their X11/glibc runtime.
#
# Required on the build machine:
#   musl-tools (musl-gcc/musl-ar/musl-ranlib), pkg-config, wget, tar,
#   make, gcc, python3, gperf
set -e

PREFIX="${1:-$(cd "$(dirname "$0")" && pwd)/prefix}"
export PREFIX
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/share/pkgconfig"
export CPPFLAGS="-I$PREFIX/include"
export LDFLAGS="-L$PREFIX/lib"
export CC=musl-gcc
export AR=ar
export RANLIB=ranlib
export PYTHON=python3
export PYTHONPATH="$PREFIX/lib/python3/dist-packages:$PREFIX/lib/python3/site-packages"
MALLOC_CACHE="ac_cv_func_malloc_0_nonnull=yes ac_cv_func_realloc_0_nonnull=yes"

SRC="$(cd "$(dirname "$0")" && pwd)/tarballs"
JOBS="$(nproc)"
mkdir -p "$PREFIX" "$SRC"
cd "$SRC"

die() { echo "!!! build-deps FAILED at: $1"; exit 1; }

fetch() {
  local url="$1" f="$2"
  if [ -f "$f" ]; then
    echo "  (cached) $f"
  else
    echo "  downloading $url"
    wget -q -L -O "$f" "$url" || die "download $url"
  fi
}

extract() {
  local f="$1" d="$2"
  if [ -d "$d" ]; then
    echo "  (already extracted) $d"
  else
    echo "  extracting $f"
    tar xzf "$f" 2>/dev/null || tar xf "$f" || die "extract $f"
  fi
}

# autotools package: $1=url $2=dir $3..=extra configure args
autotools() {
  local url="$1" dir="$2"; shift 2
  local f="${url##*/}"
  fetch "$url" "$f"
  extract "$f" "$dir"
  echo "=== building $dir ==="
  pushd "$dir" >/dev/null
  ./configure --prefix="$PREFIX" "$@" $MALLOC_CACHE || die "$dir configure"
  make -j"$JOBS" || die "$dir make"
  make install || die "$dir install"
  popd >/dev/null
}

echo "=== Dependency prefix: $PREFIX ==="

# ---- T0: standalone / proto ----
# zlib uses its own (non-autoconf) configure, so build it manually.
echo "=== building zlib-1.3.1 ==="
fetch "https://zlib.net/fossils/zlib-1.3.1.tar.gz" "zlib-1.3.1.tar.gz"
extract "zlib-1.3.1.tar.gz" "zlib-1.3.1"
pushd zlib-1.3.1 >/dev/null
./configure --prefix="$PREFIX" --static --libdir="$PREFIX/lib" || die "zlib configure"
make -j"$JOBS" || die "zlib make"
make install || die "zlib install"
popd >/dev/null
# xorgproto supersedes xproto/kbproto/inputproto/renderproto and provides the
# X11 extension headers (incl. XI.h needed by libX11's XKB code).
autotools "https://xorg.freedesktop.org/archive/individual/proto/xorgproto-2023.2.tar.gz" "xorgproto-2023.2"
autotools "https://www.x.org/releases/individual/lib/xtrans-1.5.1.tar.gz" "xtrans-1.5.1"
autotools "https://xcb.freedesktop.org/dist/xcb-proto-1.17.0.tar.gz" "xcb-proto-1.17.0"

# ---- bzip2: no configure, build libbz2.a + install manually ----
echo "=== building bzip2-1.0.8 ==="
fetch "https://sourceware.org/pub/bzip2/bzip2-1.0.8.tar.gz" "bzip2-1.0.8.tar.gz"
extract "bzip2-1.0.8.tar.gz" "bzip2-1.0.8"
pushd bzip2-1.0.8 >/dev/null
make CC=musl-gcc AR=ar RANLIB=ranlib libbz2.a || die "bzip2 make"
install -d "$PREFIX/include" "$PREFIX/lib"
install -m644 bzlib.h "$PREFIX/include/"
install -m644 libbz2.a "$PREFIX/lib/"
ranlib "$PREFIX/lib/libbz2.a"
# minimal bzip2.pc so freetype's --with-bzip2 can find it
cat > "$PREFIX/lib/pkgconfig/bzip2.pc" <<PC
prefix=$PREFIX
libdir=\${prefix}/lib
includedir=\${prefix}/include

Name: bzip2
Description: bzip2 compression library
Version: 1.0.8
Libs: -L\${libdir} -lbz2
Cflags: -I\${includedir}
PC
popd >/dev/null

# ---- T1 ----
autotools "https://github.com/libexpat/libexpat/releases/download/R_2_6_2/expat-2.6.2.tar.gz" "expat-2.6.2" --disable-shared --enable-static --without-xmlwf
autotools "https://download.sourceforge.net/libpng/libpng-1.6.43.tar.gz" "libpng-1.6.43" --disable-shared --enable-static
autotools "https://www.x.org/releases/individual/lib/libXau-1.0.11.tar.gz" "libXau-1.0.11" --disable-shared --enable-static
autotools "https://www.x.org/releases/individual/lib/libXdmcp-1.1.5.tar.gz" "libXdmcp-1.1.5" --disable-shared --enable-static

# ---- T2 ----
autotools "https://download.savannah.gnu.org/releases/freetype/freetype-2.13.2.tar.gz" "freetype-2.13.2" \
  --disable-shared --enable-static \
  --with-zlib=yes --with-bzip2=yes --with-png=yes \
  --with-harfbuzz=no --with-brotli=no
autotools "https://xcb.freedesktop.org/dist/libxcb-1.17.0.tar.gz" "libxcb-1.17.0" \
  --disable-shared --enable-static --disable-selective-werror

# ---- T3 ----
autotools "https://www.freedesktop.org/software/fontconfig/release/fontconfig-2.15.0.tar.gz" "fontconfig-2.15.0" \
  --disable-shared --enable-static --disable-docs --disable-tests \
  --sysconfdir="$PREFIX/etc" --localstatedir=/var
autotools "https://www.x.org/releases/individual/lib/libX11-1.8.9.tar.gz" "libX11-1.8.9" \
  --with-xcb=yes --disable-shared --enable-static --disable-specs --without-xmlto

# ---- T4 ----
autotools "https://www.x.org/releases/individual/lib/libXrender-0.9.11.tar.gz" "libXrender-0.9.11" \
  --disable-shared --enable-static

# ---- T5 ----
autotools "https://www.x.org/releases/individual/lib/libXft-2.3.8.tar.gz" "libXft-2.3.8" \
  --disable-shared --enable-static

echo ""
echo "=== All dependencies built into $PREFIX ==="
ls "$PREFIX/lib/pkgconfig/" | grep -E 'x11|xft|fontconfig|freetype' || die "missing core pc files"
