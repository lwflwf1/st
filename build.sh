#!/bin/bash
SRC=/home/lwflwf1/st-build/src/st-0.9.3

# 还原 allowwindowops
sed -i 's/int allowwindowops = 1;/int allowwindowops = 0;/' "$SRC/config.h"

# 还原 boxdraw
sed -i 's/const int boxdraw = 1;/const int boxdraw = 0;/' "$SRC/config.h"
sed -i 's/const int boxdraw_bold = 1;/const int boxdraw_bold = 0;/' "$SRC/config.h"

# 还原字体
sed -i \
"s|static char \*font = \".*\";|static char *font = \"Liberation Mono:pixelsize=12:antialias=true:autohint=true\";|" \
"$SRC/config.h"

# 还原 font2（清空）
sed -i '/^static char \*font2\[\] = {/,/^};/c\
static char *font2[] = {\
/*	"Inconsolata for Powerline:pixelsize=12:antialias=true:autohint=true", */\
/*	"Hack Nerd Font Mono:pixelsize=11:antialias=true:autohint=true", */\
};' \
"$SRC/config.h"

# 重新编译部署
cd "$SRC"
make clean
make -j$(nproc)

