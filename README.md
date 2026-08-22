# st — suckless terminal (fork)

A fork of [suckless/st](https://git.suckless.org/st) 0.9.3 with 18 community
patches applied, plus a self-contained, **statically linked (musl)** build so
the resulting binary runs on old glibc hosts (e.g. RHEL6) without their X11
runtime.

## What is in this repo

- The patched `st` source (`st.c`, `x.c`, `st.h`, `config.def.h`, `boxdraw.c`, …)
- `patches/` — the 18 upstream `.diff` files (reference; the source already
  contains them applied)
- `build.sh` — orchestrates the full build
- `build-deps.sh` — downloads and compiles the X11/font dependency stack
  statically into `./prefix`
- `fonts/fonts.conf` — bundled fontconfig config for a self-contained binary
- `apply-patches.sh` — reference script to re-apply patches onto a clean st
  (not needed for the normal build)

## Build

On a fresh machine:

```bash
git clone git@github.com:lwflwf1/st.git
cd st
./build.sh
```

`build.sh` will:

1. Check prerequisites.
2. If `./prefix` (the dependency tree) is missing, run `build-deps.sh`,
   which downloads each dependency tarball and compiles it statically with
   `musl-gcc` into `./prefix`.
3. Compile `st` against that prefix.
4. Strip and produce `./st` (statically linked).

### Prerequisites (Debian/Ubuntu)

```bash
sudo apt-get update && sudo apt-get install -y \
  musl-tools pkg-config wget tar make gcc python3 gperf
```

The first build downloads and compiles the full X11/font stack and takes
several minutes. Subsequent builds reuse `./prefix`.

## Output

`./st` is a static ELF binary:

```
$ file ./st
./st: ELF 64-bit LSB executable, x86-64, statically linked, stripped
$ ldd ./st
        not a dynamic executable
```

Deploy by copying the single binary to the target host:

```bash
scp ./st user@oldhost:~/.local/bin/
```

If the target lacks system fonts/config, point fontconfig at the bundled
config:

```bash
export FONTCONFIG_PATH="$(pwd)/prefix/etc/fonts"
```

## Relationship to upstream

- remote `origin` → this fork (`git@github.com:lwflwf1/st.git`)
- remote `upstream` → `https://git.suckless.org/st`
- branch `main` is forked from upstream tag `0.9.3`

## Patches applied

scrollback_reflow, bold_is_not_bright, selectioncolors, font2, anysize,
desktopentry, boxdraw, sync, undercurl, copyurl, hidecursor, csi_22_23,
unfocused_cursor, dragndrop, xresources_reload, dynamic_cursor_color, newterm,
newterm_tmux. (The `line_snap` delimiter patch was dropped: the original
download was empty and its functionality is already in the base.)
