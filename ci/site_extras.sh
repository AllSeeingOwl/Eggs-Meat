#!/usr/bin/env bash
# Adds the site's pages and media beside an exported web build:
#   about.html (the pitch page, from site/), the fonts it uses, and the README's
#   screenshots and gameplay video (docs/), which the pitch page and the phone
#   screen in web/shell.html show.
#
#   ci/site_extras.sh build/web
set -euo pipefail
out="${1:?usage: ci/site_extras.sh <web build dir>}"
root="$(cd "$(dirname "$0")/.." && pwd)"
test -f "$out/index.html" || { echo "No web build at $out" >&2; exit 2; }
mkdir -p "$out/docs" "$out/fonts"
cp "$root"/site/*.html "$out/"
cp "$root"/docs/*.png "$root/docs/trailer.mp4" "$out/docs/"
cp "$root"/EggheadsVsMeatheads/fonts/Cinzel.ttf "$root"/EggheadsVsMeatheads/fonts/Bangers.ttf "$out/fonts/"
echo "site extras added to $out"
