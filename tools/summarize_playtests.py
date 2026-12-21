#!/usr/bin/env python3
"""Summarize opt-in Gridlock JSONL logs by tuning version, difficulty and control mode."""

import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from statistics import median


def read_sessions(paths):
    for path in paths:
        header = None
        starts = Counter()
        ends = []
        try:
            with path.open(encoding="utf-8") as stream:
                for line in stream:
                    try:
                        record = json.loads(line)
                    except json.JSONDecodeError:
                        # An interrupted process can leave an incomplete final line.
                        continue
                    if not isinstance(record, dict):
                        continue
                    if record.get("type") == "session":
                        header = record
                    elif record.get("type") == "run_start":
                        starts[(record.get("difficulty", 0), bool(record.get("continuous_flow", False)))] += 1
                    elif record.get("type") == "run_end":
                        ends.append(record)
        except OSError as error:
            print(f"Could not read {path}: {error}")
            continue
        if header is not None:
            yield header, starts, ends


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="+", type=Path, help="JSONL files or directories")
    args = parser.parse_args()
    files = sorted({
        file
        for path in args.paths
        for file in (path.glob("*.jsonl") if path.is_dir() else [path])
    })
    groups = defaultdict(list)
    for header, starts, ends in read_sessions(files):
        for difficulty, flow in set(starts) | {(run.get("difficulty", 0), bool(run.get("continuous_flow", False))) for run in ends} or {(0, False)}:
            matching = [run for run in ends if run.get("difficulty", 0) == difficulty and bool(run.get("continuous_flow", False)) == flow]
            groups[(header["layout"], header["tuning"], difficulty, flow)].append((starts[(difficulty, flow)], matching))
    if not groups:
        print("No playtest sessions found.")
        return
    for (layout, tuning, difficulty, flow), sessions in sorted(groups.items()):
        runs = [run for _, ends in sessions for run in ends]
        losses = [run for run in runs if run["reason"] == "loss"]
        first_runs = [run for run in runs if run["run"] == 1]
        first_actions = [
            run["first_swipe_ms"] / 1000
            for run in first_runs
            if run["first_swipe_ms"] >= 0
        ]
        starts = sum(started for started, _ in sessions)
        accepted = sum(run["accepted"] for run in runs)
        rejected = sum(run["rejected"] for run in runs)
        name = {0: "Normal", 1: "Busy", 2: "Rush Hour"}.get(difficulty, str(difficulty))
        control = "Continuous flow" if flow else "Single release"
        print(f"\n{layout.title()} · tuning {tuning} · {name} · {control}")
        print(f"  Sessions {len(sessions)} · runs {starts} · losses {len(losses)} · incomplete {starts - len(runs)}")
        print(f"  Retry starts {sum(max(0, started - 1) for started, _ in sessions)}")
        if first_runs:
            within_five = sum(seconds <= 5 for seconds in first_actions)
            print(f"  First accepted gesture within 5s: {within_five}/{len(first_runs)}")
        if first_actions:
            print(f"  Median first accepted gesture (among starts): {median(first_actions):.2f}s")
        if losses:
            if tuning >= 14:
                overloads = sum(bool(run.get("overloaded")) for run in losses)
                print(f"  Queue overloads {overloads} · gridlocks {len(losses) - overloads}")
            print(f"  Completed-run median score {median(run['score'] for run in losses):g}")
            print(f"  Completed-run median survival {median(run['tick'] / 60 for run in losses):.2f}s")
            print(f"  Losses by street {dict(Counter(run['failed_lane'] for run in losses))}")
        if runs and tuning >= 5:
            print(f"  Levels completed {sum(run['reason'] == 'complete' for run in runs)}")
            print(f"  Crossings released {sum(run.get('crossing_releases', 0) for run in runs)} · multi-crossing swipes {sum(run.get('multi_swipes', 0) for run in runs)}")
            for level in sorted({run.get("level", 1) for run in runs}):
                selected = [run for run in runs if run.get("level", 1) == level]
                print(f"  Level {level}: {len(selected)} runs · {sum(run['reason'] == 'complete' for run in selected)} cleared · median cars {median(run.get('cleared', 0) for run in selected):g}")
        elif runs:
            print(f"  Catches across ended runs {sum(run['catches'] for run in runs)}")
        if accepted + rejected:
            print(f"  Accepted gestures {accepted}/{accepted + rejected}")
    print("\nObserver notes are needed to interpret intent, preference and pauses.")


if __name__ == "__main__":
    main()
