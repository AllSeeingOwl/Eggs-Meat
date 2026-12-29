#!/usr/bin/env bash
# Records the gameplay trailer (EggheadsVsMeatheads/tests/trailer.gd) and
# encodes it as docs/trailer.mp4 (the whole ~30 s, full quality) and
# docs/trailer.gif (the README preview: just the music and Meathead segments,
# small enough for a README). Needs Godot, xvfb-run and ffmpeg. Run from the repo root:
#   ci/make_trailer.sh            # writes into docs/
#   OUT=/tmp/t ci/make_trailer.sh # writes somewhere else
set -euo pipefail

OUT=$(realpath -m "${OUT:-docs}")
FRAMES=$(mktemp -d)
trap 'rm -rf "$FRAMES"' EXIT
mkdir -p "$OUT"

cd EggheadsVsMeatheads
timeout 300 godot --headless --editor --quit >/dev/null 2>&1 || true
OUT="$FRAMES" timeout 1200 xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s res://tests/trailer.gd 2>&1 | tee "$FRAMES/log.txt" | grep -E "Trailer:|SCRIPT ERROR" || true
! grep -q "SCRIPT ERROR" "$FRAMES/log.txt"
cd ..

# MP4: H.264, plays inline on GitHub and everywhere else.
ffmpeg -v error -y -framerate 30 -i "$FRAMES/%05d.png" \
  -c:v libx264 -preset slow -crf 24 -pix_fmt yuv420p -movflags +faststart "$OUT/trailer.mp4"

# GIF: the music and foundry segments, smaller and slower, with a palette made for this footage.
first=$(awk '$1=="segment" && $2=="music" {print $3}' "$FRAMES/log.txt")
last=$(awk '$1=="segment" && $2=="press" {print $3}' "$FRAMES/log.txt")
ffmpeg -v error -y -framerate 30 -start_number "$first" -i "$FRAMES/%05d.png" -frames:v $((last - first)) \
  -vf "fps=8,scale=520:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
  "$OUT/trailer.gif"

ls -la "$OUT/trailer.mp4" "$OUT/trailer.gif"
