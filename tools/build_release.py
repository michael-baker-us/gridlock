#!/usr/bin/env python3
"""Export Gridlock using the pinned engine and build an unsigned iPhone app."""

import argparse
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PINNED = "4.7.2"
INSTALLED = Path("/Applications/Godot 4.7.2.app/Contents/MacOS/Godot")


def run(*args, **kwargs):
    subprocess.run([str(arg) for arg in args], check=True, **kwargs)


def run_godot(*args):
    command = [str(arg) for arg in args]
    result = subprocess.run(command, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    print(result.stdout, end="", flush=True)
    # The editor may return zero after reporting a GDScript parse error.
    if result.returncode or "SCRIPT ERROR:" in result.stdout or "Parse Error:" in result.stdout:
        raise subprocess.CalledProcessError(result.returncode or 1, command)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=str(INSTALLED) if INSTALLED.exists() else "godot")
    parser.add_argument("--output", type=Path, default=ROOT / "build" / "release-1.3.0")
    parser.add_argument("--team", default="", help="Optional Apple development team ID for the exported project")
    targets = parser.add_mutually_exclusive_group()
    targets.add_argument("--mac-only", action="store_true")
    targets.add_argument("--ios-only", action="store_true")
    args = parser.parse_args()

    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith(PINNED + "."):
        parser.error(f"Use Godot {PINNED} and matching templates; found {version}")
    if args.team and not re.fullmatch(r"[A-Z0-9]{10}", args.team):
        parser.error("Apple development team ID must be 10 uppercase letters or digits.")

    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)

    # Export a source snapshot so team configuration never modifies the
    # repository's preset and generated artifacts never become game resources.
    with tempfile.TemporaryDirectory(prefix="gridlock-release-") as directory:
        source = Path(directory)
        for name in ("project.godot", "export_presets.cfg"):
            shutil.copy2(ROOT / name, source / name)
        for name in ("assets", "scripts", "scenes"):
            shutil.copytree(ROOT / name, source / name)
        (source / "tools").mkdir()
        shutil.copy2(ROOT / "tools" / "bake_scenery.gd", source / "tools" / "bake_scenery.gd")
        preset = source / "export_presets.cfg"
        team = args.team or "0000000000"
        text = re.sub(r'application/app_store_team_id="[^"]*"', f'application/app_store_team_id="{team}"', preset.read_text())
        preset.write_text(text)
        run_godot(args.godot, "--headless", "--path", source, "--editor", "--import", "--quit")
        # Bake the static scenes from the same procedural source before export.
        # Ordinary gameplay can then load geometry without rebuilding it.
        run_godot(args.godot, "--headless", "--path", source, "--script", "tools/bake_scenery.gd")
        run_godot(args.godot, "--headless", "--path", source, "--editor", "--import", "--quit")

        if not args.ios_only:
            mac = output / "macos"
            mac.mkdir(exist_ok=True)
            app = mac / "Gridlock.app"
            run_godot(args.godot, "--headless", "--path", source, "--export-release", "macOS Release", app)
            run("codesign", "--verify", "--deep", "--strict", app)
            archive = output / "Gridlock-macOS.zip"
            partial = output / "Gridlock-macOS.partial.zip"
            run("ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", app, partial)
            partial.replace(archive)

        if not args.mac_only:
            ios = output / "ios"
            ios.mkdir(exist_ok=True)
            run_godot(args.godot, "--headless", "--path", source, "--export-release", "iOS", ios / "Gridlock.ipa")
            run(
                "xcodebuild", "-project", ios / "Gridlock.xcodeproj",
                "-scheme", "Gridlock", "-configuration", "Release",
                "-sdk", "iphoneos", "-destination", "generic/platform=iOS",
                "-derivedDataPath", ios / "DerivedData", "CODE_SIGNING_ALLOWED=NO", "build"
            )

    print(f"Release artifacts saved to {output}")


if __name__ == "__main__":
    main()
