"""Check a 100-city Rush Hour sweep for large one-tick cliffs."""
import csv
from pathlib import Path
import statistics
import sys


def sample(folder, policy):
    with (folder / f"{policy}.csv").open() as stream:
        runs = list(csv.DictReader(stream))
    if (len(runs) != 100 or {int(row["board"]) for row in runs} != set(range(21, 121))
            or any((row["strategy"], row["difficulty"], row["seed"]) != (str(policy), "2", "2547")
                   for row in runs)):
        raise ValueError(f"Invalid sweep for {policy}")
    return {int(row["board"]): int(row["score"]) / int(row["cars"])
            for row in runs if row["clear"] == "1"}


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    series = [sample(folder, cadence) for cadence in range(25, 61)]
    largest = max(abs(len(a) - len(b)) for a, b in zip(series, series[1:]))
    smart = sample(folder, "smart")
    jitter = sample(folder, "jitter")
    # The smart policy reaches more low-scoring, difficult cities. Compare
    # points per car only on cities that both policies finished.
    shared = smart.keys() & jitter.keys()
    smart_score = statistics.median(smart[board] for board in shared)
    jitter_score = statistics.median(jitter[board] for board in shared)
    print("Largest adjacent difference", largest, "smart clears", len(smart),
          "jitter clears", len(jitter), "matched medians", smart_score, jitter_score)
    if largest > 10 or len(smart) <= len(jitter) or smart_score <= jitter_score:
        sys.exit("Investigate timing or policy regressions")
