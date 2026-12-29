#!/usr/bin/env bash
# Nightly deep checks, too slow for every PR:
#   1. the AI soak tests (one per level) on many random seeds, to catch rare
#      crashes, stuck states and script errors a single seed misses;
#   2. the balance sim (tests/balance_sim.gd) for every level on many seeds,
#      to catch a change that quietly makes a level unwinnable or trivial
#      (bands and thresholds live in ci/balance_report.py).
#
# Run from the repo root. Settings (env vars):
#   SEEDS=20       balance-sim seeds per level
#   SOAK_SEEDS=20  soak seeds
#   JOBS=$(nproc)  parallel Godot processes
#   OUT=nightly-out
#   GODOT=godot
set -uo pipefail

SEEDS=${SEEDS:-20}
SOAK_SEEDS=${SOAK_SEEDS:-20}
JOBS=${JOBS:-$(nproc)}
OUT=$(realpath -m "${OUT:-nightly-out}")
GODOT=${GODOT:-godot}
export GODOT OUT
ROOT=$(pwd)

rm -rf "$OUT"
mkdir -p "$OUT/soak" "$OUT/balance"
cd EggheadsVsMeatheads
timeout 300 "$GODOT" --headless --editor --quit >/dev/null 2>&1 || true

echo "== Soak tests: $SOAK_SEEDS seeds =="
seq 1 "$SOAK_SEEDS" | xargs -P "$JOBS" -I{} sh -c '
  SOAK_SEED={} TESTS=test_ai_soak,test_music_soak,test_press_soak \
    timeout 600 "$GODOT" --headless --fixed-fps 60 -s res://tests/test_suite.gd > "$OUT/soak/seed-{}.log" 2>&1'
soak_failed=0
for f in "$OUT"/soak/seed-*.log; do
  seed=$(basename "$f" .log)
  if grep -q "All 3 tests passed" "$f" && ! grep -q "SCRIPT ERROR" "$f"; then
    echo "  $seed: ok"
  else
    echo "  $seed: FAILED"
    grep -E "^FAIL|CHECK FAILED|SCRIPT ERROR" "$f" | head -5 | sed 's/^/      /'
    soak_failed=1
  fi
done

echo "== Balance sim: $SEEDS seeds per level =="
for level in music main press; do
  for s in $(seq 1 "$SEEDS"); do echo "$level $s"; done
done | xargs -P "$JOBS" -n 2 sh -c '
  LEVEL=res://$0.tscn SEED=$1 timeout 900 "$GODOT" --headless --fixed-fps 60 -s res://tests/balance_sim.gd 2>&1 \
    | grep "winner=" > "$OUT/balance/$0-$1.txt"'

cd "$ROOT"
python3 ci/balance_report.py "$OUT/balance"
balance_failed=$?

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Soak tests ($SOAK_SEEDS seeds x 3 levels)"
    [ "$soak_failed" = 0 ] && echo "All passed." || echo "**Failures**: see the \`nightly\` artifact (soak/seed-N.log)."
  } >> "$GITHUB_STEP_SUMMARY"
fi

if [ "$soak_failed" != 0 ] || [ "$balance_failed" != 0 ]; then
  echo "NIGHTLY CHECKS FAILED (soak: $soak_failed, balance: $balance_failed)"
  exit 1
fi
echo "Nightly checks passed."
