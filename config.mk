VERSION = 0.9.3
PREFIX ?= $(CURDIR)/prefix
APPPREFIX = ${PREFIX}/share/applications
MANPREFIX = ${PREFIX}/share/man
X11INC = ${PREFIX}/include
X11LIB = ${PREFIX}/lib
PKG_CONFIG_PATH = ${X11LIB}/pkgconfig:${PREFIX}/share/pkgconfig
INCS = -I${X11INC} $(shell PKG_CONFIG_PATH=${PKG_CONFIG_PATH} pkg-config --cflags x11 xft fontconfig imlib2 2>/dev/null)
LIBS = -L${X11LIB} $(shell PKG_CONFIG_PATH=${PKG_CONFIG_PATH} pkg-config --static --libs x11 xft fontconfig imlib2 zlib 2>/dev/null) -lXext -lX11-xcb -lxcb-shm -lX11 -lxcb -lXau -lXdmcp -lpng16 -lz -lrt -lm
CPPFLAGS = -D_DEFAULT_SOURCE -D_BSD_SOURCE -D_XOPEN_SOURCE=700 -D_POSIX_C_SOURCE=200809L -DVERSION=\"${VERSION}\"
STCFLAGS = -static -O2 -I${X11INC} ${INCS} ${CPPFLAGS}
STLDFLAGS = -static -L${X11LIB} ${LIBS}
CC = musl-gcc
AR = ar
