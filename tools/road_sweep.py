"""Run the policy and endurance fixtures in resumable shards and report each road."""
import argparse
import csv
import hashlib
import os
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from statistics import median
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
POLICIES = ("rotation", "first", "smart", "endurance")
DIFFICULTIES = ("Normal", "Busy", "Rush Hour")
SCRIPT = ROOT / "tests/road_sweep.gd"


def jobs(roads, tour_rush=False):
    for flow in (0, 1):
        for difficulty in range(len(DIFFICULTIES)):
            for board in roads:
                for policy in POLICIES:
                    if tour_rush and (board < 21 or not flow or difficulty != 2 or policy != "smart"):
                        continue
                    for index in range(10 if policy == "endurance" else 20):
                        seed = board + index * len(roads) if policy == "endurance" else 1725 + index
                        yield (policy, flow, difficulty, board, seed)


def key(row):
    return (row[0], *map(int, row[1:5]))


def collect(directory):
    results = {}
    for shard in sorted(directory.glob("out*.csv")):
        with shard.open() as stream:
            for row in csv.reader(stream):
                if len(row) != 14:
                    raise ValueError(f"Incomplete result in {shard}: {row}")
                job = key(row)
                if job in results and row != results[job]:
                    raise ValueError(f"Conflicting results for {job}")
                results[job] = row
    return results


def summarize(roads, results, report, tour_rush=False):
    groups = defaultdict(list)
    errors = []
    for job in jobs(roads, tour_rush):
        row = results[job]
        if row[13]:
            errors.append(f"{job}, tick {row[6]}: {row[13]}")
        policy, flow, difficulty, board, _ = job
        groups[board, flow, difficulty, policy].append(row)

    with report.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(("board", "road", "control", "difficulty", "policy", "runs",
                         "clear", "overload", "gridlock", "timeout", "median_cars",
                         "median_ticks", "median_score", "steps", "errors"))
        for (board, flow, difficulty, policy), rows in sorted(groups.items()):
            name, goal = roads[board]
            outcomes = Counter(row[10] for row in rows)
            if set(outcomes) - {"clear", "overload", "gridlock", "timeout"}:
                raise ValueError(f"Invalid outcome in {name}")
            duration = median(int(row[6]) for row in rows)
            if policy == "smart":
                first = groups[board, flow, difficulty, "first"]
                if goal and outcomes["clear"] < 18:
                    errors.append(f"{name}, flow {flow}, difficulty {difficulty}: {outcomes}")
                if not goal and duration <= median(int(row[6]) for row in first):
                    errors.append(f"{name}, flow {flow}, difficulty {difficulty}: short survival")
            writer.writerow((board, name, "Continuous" if flow else "Single", DIFFICULTIES[difficulty],
                             policy, len(rows), outcomes["clear"], outcomes["overload"],
                             outcomes["gridlock"], outcomes["timeout"], median(int(r[7]) for r in rows),
                             duration, median(int(r[8]) for r in rows), sum(int(r[5]) for r in rows),
                             sum(bool(r[13]) for r in rows)))
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--tour-rush", action="store_true",
                        help="Run only the 20 pressure-aware seeds per Tour city in Rush Hour Continuous Flow")
    parser.add_argument("--workers", type=int, default=min(4, os.cpu_count() or 1))
    parser.add_argument("--output", type=Path, default=ROOT / "build/road-sweep")
    args = parser.parse_args()
    if args.workers < 1:
        parser.error("--workers must be positive")
    signature = hashlib.sha256(subprocess.check_output([args.godot, "--version"]))
    files = [SCRIPT, ROOT / "tests/endurance_test.gd", Path(__file__)]
    for source in files + sorted((ROOT / "scripts").rglob("*.gd")):
        signature.update(source.read_bytes())
    folder = args.output.resolve() / signature.hexdigest()[:16]
    if args.tour_rush:
        folder = folder / "tour-rush"
    folder.mkdir(parents=True, exist_ok=True)
    cmd = [args.godot, "--headless", "--path", str(ROOT), "--script", str(SCRIPT), "--"]
    catalog = folder / "roads.csv"
    subprocess.run(cmd + ["--catalog", str(catalog)], check=True)
    with catalog.open() as stream:
        roads = {int(i): (name, int(goal)) for i, name, goal in csv.reader(stream)}
    if not roads or set(roads) != set(range(len(roads))):
        raise ValueError("Invalid road catalog")
    completed = collect(folder)
    pending = [job for job in jobs(roads, args.tour_rush) if job not in completed]
    print(f"{len(pending)} jobs remaining in {folder}", flush=True)

    def worker(index):
        source = folder / f"input{index}.csv"
        dest = folder / f"out-{os.getpid()}-{index}.csv"
        while dest.exists():
            dest = dest.with_name(dest.stem + "-next.csv")
        with source.open("w", newline="") as stream:
            csv.writer(stream, lineterminator="\n").writerows(pending[index::args.workers])
        subprocess.run(cmd + [str(source), str(dest)], check=True)

    with ThreadPoolExecutor(args.workers) as pool:
        list(pool.map(worker, range(min(args.workers, len(pending)))))
    results = collect(folder)
    report = folder / "summary.csv"
    errors = summarize(roads, results, report, args.tour_rush)
    print(f"{len(results)} runs, {len(errors)} failures. Report saved to {report}")
    for error in errors:
        print(error, file=sys.stderr)
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
