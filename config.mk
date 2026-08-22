VERSION = 0.9.3
PREFIX = /home/lwflwf1/st-build/prefix
APPPREFIX = ${PREFIX}/share/applications
MANPREFIX = ${PREFIX}/share/man
X11INC = ${PREFIX}/include
X11LIB = ${PREFIX}/lib
INCS = -I${X11INC} $(shell PKG_CONFIG_PATH=${PKG_CONFIG_PATH} pkg-config --cflags x11 xft fontconfig 2>/dev/null)
PKG_CONFIG_PATH = ${X11LIB}/pkgconfig:${PREFIX}/share/pkgconfig
LIBS = -L${X11LIB} $(shell PKG_CONFIG_PATH=${PKG_CONFIG_PATH} pkg-config --static --libs x11 xft fontconfig 2>/dev/null) -lrt -lm
CPPFLAGS = -D_DEFAULT_SOURCE -D_BSD_SOURCE -D_XOPEN_SOURCE=700 -D_POSIX_C_SOURCE=200809L -DVERSION=\"${VERSION}\"
STCFLAGS = -static -O2 -I${X11INC} ${INCS} ${CPPFLAGS}
STLDFLAGS = -static -L${X11LIB} ${LIBS}
CC = musl-gcc
AR = musl-ar
