#!/bin/bash
# Export the freshly built static `st` and generate a fontconfig deploy
# helper for the target (e.g. an old RHEL6 glibc host).
#
# Usage: ./deploy.sh [HOST]
#   Hints are printed for `scp` to HOST (default user@oldhost).
set -e

cd "$(dirname "$0")"
REPO="$(pwd)"
OUT="$REPO/../output"
mkdir -p "$OUT"

ST="$REPO/st"
[ -x "$ST" ] || { echo "ERROR: $ST not found. Run ./build.sh first."; exit 1; }

# ---- verify it is a static binary ----
echo "=== Binary Info ==="
file "$ST"
echo ""
echo "=== Dynamic deps (should be 'not a dynamic executable') ==="
ldd "$ST" 2>&1 || true
echo ""

# ---- strip ----
echo "=== Stripping ==="
musl-strip "$ST" 2>/dev/null || strip "$ST" 2>/dev/null || true

# ---- export ----
echo "=== Exporting to $OUT ==="
cp "$ST" "$OUT/st"
file "$ST" > "$OUT/st.info"
echo "Size: $(ls -lh "$OUT/st" | awk '{print $5}')"
echo "Output: $OUT/st"
echo ""

# ---- fontconfig deploy helper (csh) for the target host ----
mkdir -p "$OUT/etc/fonts"
cp "$REPO/fonts/fonts.conf" "$OUT/etc/fonts/fonts.conf"

cat > "$OUT/deploy_fonts.csh" << 'DEPLOY'
#!/bin/csh -f
mkdir -p ~/.config/fonts
cp -r etc/fonts/* ~/.config/fonts/
echo 'setenv FONTCONFIG_PATH $HOME/.config/fonts' >> ~/.cshrc
setenv FONTCONFIG_PATH $HOME/.config/fonts
fc-cache -fv 2>/dev/null || echo "Note: Run 'fc-cache -fv' after reboot if Chinese characters still show as boxes"
echo "Done. Run: source ~/.cshrc && st"
DEPLOY
chmod +x "$OUT/deploy_fonts.csh"

echo "Created: $OUT/etc/fonts/fonts.conf"
echo "Created: $OUT/deploy_fonts.csh"
echo ""
echo "=== Deploy ==="
echo "  scp $OUT/st user@oldhost:~/.local/bin/"
echo "  # on the host, deploy the bundled fontconfig config:"
echo "  scp -r $OUT/etc user@oldhost:~/.config/"
echo "  # then: ssh user@oldhost 'source ~/.cshrc && st'"
