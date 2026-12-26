#!/bin/sh
# Convertit les images SVG du simulateur en PNG avec Edge ou Chrome.
cd "$(dirname "$0")/sortie" || exit 1
for n in "/c/Program Files/Google/Chrome/Application/chrome.exe" "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" "$(command -v google-chrome)"; do [ -x "$n" ] && NAV="$n" && break; done
n=0
for f in ${1:-*.svg}; do
 (
  l=$(sed -n 's/.* width="\([0-9]*\)" height="\([0-9]*\)" viewBox.*/\1,\2/p' "$f" | head -1)
  "$NAV" --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$(cygpath -w "$PWD" 2>/dev/null || pwd)/.profil-$n" --window-size="$l" --screenshot="$(cygpath -w "$PWD/${f%.svg}.png" 2>/dev/null || echo "$PWD/${f%.svg}.png")" "file:///$(cygpath -m "$PWD/$f" 2>/dev/null || echo "$PWD/$f")"  >/dev/null 2>&1; rm -rf ".profil-$n" ) &
  n=$((n + 1)); [ $((n % 4)) = 0 ] && wait
done
wait
ls ./*.png
