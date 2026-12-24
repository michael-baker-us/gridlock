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
        starts = []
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
                        starts.append(record)
                    elif record.get("type") == "run_end":
                        ends.append(record)
        except OSError as error:
            print(f"Could not read {path}: {error}")
            continue
        if header is not None:
            yield header, starts, ends


def report_choices(sessions):
    outcomes = Counter()
    choices = Counter()
    reasons = Counter()
    times = []
    for starts, ends in sessions:
        by_run = {run["run"]: run for run in ends}
        for run in ends:
            if run["reason"] in ("loss", "complete"):
                outcomes[(run.get("level", 1), run["reason"])] += 1
        for run in starts:
            reason = run.get("start_reason", "unknown")
            reasons[reason] += 1
            previous = by_run.get(run.get("previous_run"))
            if not previous or previous.get("level") != run.get("level"):
                continue
            if previous.get("daily_date", "") != run.get("daily_date", ""):
                continue
            outcome = previous["reason"]
            if (outcome == "loss" and reason in ("retry_loss", "same_seed")) or (
                outcome == "complete" and reason in ("replay_clear", "same_seed")
            ):
                choices[(run.get("level", 1), outcome)] += 1
                if run.get("choice_ms", -1) >= 0:
                    times.append(run["choice_ms"])
    for outcome, title in [("loss", "Voluntary retries"), ("complete", "Voluntary replays")]:
        numerator = sum(n for (_, result), n in choices.items() if result == outcome)
        denominator = sum(n for (_, result), n in outcomes.items() if result == outcome)
        print(f"  {title} {numerator}/{denominator}")
    for level in sorted({level for level, _ in outcomes}):
        print(f"  Level {level}: retries {choices[level, 'loss']}/{outcomes[level, 'loss']} · "
              f"replays {choices[level, 'complete']}/{outcomes[level, 'complete']}")
    print(f"  Start reasons {dict(reasons)}")
    if times:
        print(f"  Median active result-to-replay time {median(times) / 1000:.2f}s")


def report_specials(paths):
    groups = defaultdict(list)
    starts = Counter()
    for path in paths:
        try:
            with path.open(encoding="utf-8") as stream:
                for line in stream:
                    try:
                        record = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    if not isinstance(record, dict) or record.get("type") not in ("special_start", "special_end"):
                        continue
                    key = (record["special"], record["difficulty"], record["rules"])
                    if record["type"] == "special_start":
                        starts[key] += 1
                    else:
                        groups[key].append(record["detail"])
        except OSError:
            continue
    for key in sorted(starts.keys() | groups.keys()):
        results = groups[key]
        wins = [result for result in results if result["reason"] == "complete"]
        print(f"Special {key[0]} · difficulty {key[1]} · rules {key[2]}")
        print(f"  Starts {starts[key]} · results {dict(Counter(result['reason'] for result in results))}")
        if wins:
            print(f"  Median completed score {median(result['score'] for result in wins):.1f} · delay {median(result['delay'] for result in wins) / 60:.1f}s")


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
        def mode(run):
            return run.get("difficulty", 0), bool(run.get("continuous_flow", False))
        for difficulty, flow in {mode(run) for run in starts + ends}:
            matching = [run for run in ends if mode(run) == (difficulty, flow)]
            beginnings = [run for run in starts if mode(run) == (difficulty, flow)]
            groups[(header["layout"], header["tuning"], difficulty, flow, str(header.get("mastery_visible", "unknown")), header.get("score_version", 1))].append((beginnings, matching, header.get("schema", 0)))
    report_specials(files)
    if not groups:
        print("No playtest sessions found.")
        return
    for (layout, tuning, difficulty, flow, mastery, score_version), sessions in sorted(groups.items()):
        runs = [run for _, ends, _ in sessions for run in ends]
        losses = [run for run in runs if run["reason"] == "loss"]
        first_runs = [run for run in runs if run["run"] == 1]
        first_actions = [
            run["first_swipe_ms"] / 1000
            for run in first_runs
            if run["first_swipe_ms"] >= 0
        ]
        starts = sum(len(started) for started, _, _ in sessions)
        accepted = sum(run["accepted"] for run in runs)
        rejected = sum(run["rejected"] for run in runs)
        name = {0: "Normal", 1: "Busy", 2: "Rush Hour"}.get(difficulty, str(difficulty))
        control = "Continuous flow" if flow else "Single release"
        print(f"\n{layout.title()} · tuning {tuning} · {name} · {control} · mastery {mastery} · scoring v{score_version}")
        print(f"  Sessions {len(sessions)} · runs {starts} · losses {len(losses)} · incomplete {starts - len(runs)}")
        known = [(beginnings, endings) for beginnings, endings, schema in sessions if schema >= 5]
        if any(schema < 5 for _, _, schema in sessions):
            print("  Legacy sessions: retry intent unknown")
        if known:
            report_choices(known)
        print(f"  End reasons {dict(Counter(run['reason'] for run in runs))}")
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
        wins = [run for run in runs if run["reason"] == "complete"]
        if wins:
            print(f"  Winning-run median score {median(run['score'] for run in wins):g}")
        scored = [run for run in runs if "wait_points" in run]
        if scored:
            print(f"  Wait bonus {sum(run['wait_points'] for run in scored)} · Nonstop bonus {sum(run['nonstop_points'] for run in scored)}")
            if any('streak_points' in run for run in scored):
                print(f"  Streak bonus {sum(run.get('streak_points', 0) for run in scored)} · Longest streak {max(run.get('longest_streak', 0) for run in scored)}")
            print(f"  Cleared stopped seconds {sum(run['cleared_wait_ticks'] for run in scored) / 60:.1f} · capped trips {sum(run['wait_capped'] for run in scored)} · unfinished stopped seconds {sum(run['remaining_wait_ticks'] for run in scored) / 60:.1f}")
        if runs and tuning >= 5:
            print(f"  Levels completed {sum(run['reason'] == 'complete' for run in runs)}")
            print(f"  Crossings released {sum(run.get('crossing_releases', 0) for run in runs)} · multi-crossing swipes {sum(run.get('multi_swipes', 0) for run in runs)}")
            for level in sorted({run.get("level", 1) for run in runs}):
                selected = [run for run in runs if run.get("level", 1) == level]
                print(f"  Level {level}: {len(selected)} runs · {sum(run['reason'] == 'complete' for run in selected)} cleared · median cars {median(run.get('cleared', 0) for run in selected):g}")
        elif runs:
            print(f"  Catches across ended runs {sum(run.get('catches', 0) for run in runs)}")
        if accepted + rejected:
            print(f"  Accepted gestures {accepted}/{accepted + rejected}")
            print(f"  Green choices without grants {sum(run.get('green_choices', 0) for run in runs)}")
    print("\nObserver notes are needed to interpret intent, preference and pauses.")


if __name__ == "__main__":
    main()
