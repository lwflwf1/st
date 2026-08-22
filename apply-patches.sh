#!/bin/bash
# Reference: re-apply the 18 suckless community patches onto a clean st 0.9.3.
# The fork already ships the patched source, so this script exists only as
# documentation / for reproducing from a pristine checkout. It is NOT needed
# for the normal `./build.sh` flow.
set -e
cd "$(dirname "$0")"
PATCH_DIR="$(pwd)/patches"

# Order matters. (line_snap delimiter patch is intentionally omitted: the
# original download was empty and its functionality is already in the base.)
order="
scrollback_reflow
bold_is_not_bright
selectioncolors
font2
anysize
desktopentry
boxdraw
sync
undercurl
copyurl
hidecursor
csi_22_23
unfocused_cursor
dragndrop
xresources_reload
dynamic_cursor_color
newterm
"

success=0
failed=0
for p in $order; do
  f="$PATCH_DIR/$p.diff"
  # guard: skip missing or empty diffs
  [ -s "$f" ] || { echo "[skip] $p (no diff)"; continue; }
  echo -n "[    ] $p ... "
  if patch -Np1 --quiet < "$f" 2>/dev/null; then
    echo "OK"
    success=$((success + 1))
  else
    echo "FAILED"
    failed=$((failed + 1))
  fi
done

# newterm_tmux overlay (applied on top of newterm)
f="$PATCH_DIR/newterm_tmux.diff"
if [ -s "$f" ]; then
  echo -n "[    ] newterm_tmux ... "
  if patch -Np1 --quiet < "$f" 2>/dev/null; then
    echo "OK"; success=$((success + 1))
  else
    echo "FAILED"; failed=$((failed + 1))
  fi
fi

echo ""
echo "=== Results: $success OK, $failed FAILED ==="
echo "Check *.rej files for failed patches:"
find . -name '*.rej' 2>/dev/null
