"""Run gameplay checks from source or against the actual Web pack."""
import argparse
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SUITES = ("grade", "rotary", "road_arrows", "tour_arcade", "world_roadmap", "streak", "spillback", "world_tour", "tour_home", "tour_map", "tour_progress",
          "interaction", "frame_pacing", "ui_navigation", "live_conditions", "rewards", "progression", "special_integration", "city_life")


def check(engine, pack, suite):
    command = [engine, "--headless", "--path", str(ROOT)]
    if pack:
        command.extend(["--main-pack", str(pack.resolve())])
    command.extend(["--script", str(ROOT / "tests" / f"{suite}_test.gd")])
    run = subprocess.run(command, cwd=ROOT, text=True, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, timeout=300)
    print(run.stdout, flush=True)
    # The corruption fixture deliberately exercises two failed parses.
    errors = [line for line in run.stdout.splitlines() if "ERROR:" in line]
    if suite == "tour_progress":
        errors = [line for line in errors if not line.startswith("ERROR: ConfigFile parse error at <string>")]
    if run.returncode or errors or "checks," not in run.stdout:
        sys.exit(f"{suite} failed or did not finish (exit {run.returncode})")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--pack", type=Path)
    args = parser.parse_args()
    for name in SUITES:
        check(args.godot, args.pack, name)
