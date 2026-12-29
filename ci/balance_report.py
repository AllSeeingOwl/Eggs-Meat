#!/usr/bin/env python3
"""Summarise balance-sim results and fail if a level drifts out of its band.

Reads the files written by ci/nightly.sh (one line per simulated round from
tests/balance_sim.gd), prints a Markdown table (also appended to
$GITHUB_STEP_SUMMARY when set) and exits 1 if any level is:
  - too hard: the "perfect typist" wins less often than MIN_WIN_RATE, or
  - too easy: the median win comes before MIN_WIN_TIME of the round clock.

The bands come from a 12-seed baseline (Dec 2026): Riff-Raff Records won
12/12 at 47-77s of 150s, the Foundry 9/12 at 48-116s of 180s, the Press
10/12 at 128-264s of 300s. Retune them here when a level is rebalanced on purpose.

    python3 ci/balance_report.py nightly-out/balance
"""
import os
import re
import statistics
import sys
from pathlib import Path

BANDS = {
    # scene: (name, min win rate, min median win time as a fraction of the clock)
    "music.tscn": ("Riff-Raff Records", 0.75, 0.20),
    "main.tscn": ("The Foundry of Force", 0.50, 0.20),
    "press.tscn": ("The Steam-Powered Press", 0.50, 0.20),
}

LINE = re.compile(
    r"res://(?P<scene>\S+) seed (?P<seed>\d+): winner=(?P<winner>\w*) at (?P<t>\d+)s, "
    r"score (?P<score>\d+)/(?P<goal>\d+), heat (?P<heat>\d+), clock (?P<clock>\d+)s"
)


def main() -> int:
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "nightly-out/balance")
    runs: dict[str, list[dict]] = {}
    for f in sorted(folder.glob("*.txt")):
        m = LINE.search(f.read_text())
        if not m:
            # A sim that crashed or timed out before printing counts as a failure.
            scene = f.stem.rsplit("-", 1)[0] + ".tscn"
            runs.setdefault(scene, []).append({"seed": f.stem, "winner": "CRASH"})
            continue
        r = m.groupdict()
        runs.setdefault(r["scene"], []).append(r)

    failures = []
    rows = ["| Level | Eggheads won | Median win | Fastest–slowest win | Median Heat | Verdict |",
            "|---|---|---|---|---|---|"]
    for scene, (name, min_rate, min_time) in BANDS.items():
        rs = runs.get(scene, [])
        if not rs:
            failures.append(f"{name}: no results")
            rows.append(f"| {name} | – | – | – | – | **no results** |")
            continue
        crashes = [r for r in rs if r["winner"] == "CRASH"]
        ok = [r for r in rs if r["winner"] != "CRASH"]
        wins = [r for r in ok if r["winner"] == "EGGHEADS"]
        rate = len(wins) / len(rs)
        clock = int(ok[0]["clock"]) if ok else 0
        times = sorted(int(r["t"]) for r in wins)
        median = statistics.median(times) if times else None
        heat = statistics.median(int(r["heat"]) for r in ok) if ok else 0
        problems = []
        if crashes:
            problems.append(f"{len(crashes)} run(s) crashed or timed out")
        if rate < min_rate:
            problems.append(f"too hard: won {rate:.0%}, needs {min_rate:.0%}")
        if median is not None and clock and median < min_time * clock:
            problems.append(f"too easy: median win {median:.0f}s is under {min_time:.0%} of the {clock}s clock")
        verdict = "OK" if not problems else "**" + "; ".join(problems) + "**"
        failures += [f"{name}: {p}" for p in problems]
        span = f"{times[0]}–{times[-1]}s" if times else "–"
        med = f"{median:.0f}s of {clock}s" if median is not None else "–"
        rows.append(f"| {name} | {len(wins)}/{len(rs)} | {med} | {span} | {heat:.0f} | {verdict} |")

    report = "### Balance (simulated perfect typist vs AI Meathead)\n\n" + "\n".join(rows) + "\n"
    print(report)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a") as fh:
            fh.write(report + "\n")
    if failures:
        print("BALANCE CHECK FAILED:\n  " + "\n  ".join(failures), file=sys.stderr)
        return 1
    print("Balance check passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
