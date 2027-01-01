#!/usr/bin/env python3
"""Export Gridlock using the pinned engine for Mac, iPhone, or the Web."""

import argparse
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

import notices

ROOT = Path(__file__).resolve().parents[1]
PINNED = notices.ENGINE
VERSION = re.search(
    r'^config/version="([^"]+)"', (ROOT / "project.godot").read_text(), re.M
)[1]
INSTALLED = Path("/Applications/Godot 4.7.2.app/Contents/MacOS/Godot")


def run(*args, **kwargs):
    subprocess.run([str(arg) for arg in args], check=True, **kwargs)


def run_godot(*args):
    command = [str(arg) for arg in args]
    result = subprocess.run(
        command, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT
    )
    print(result.stdout, end="", flush=True)
    # The editor may return zero after reporting a GDScript parse error.
    if (
        result.returncode
        or "SCRIPT ERROR:" in result.stdout
        or "Parse Error:" in result.stdout
    ):
        raise subprocess.CalledProcessError(result.returncode or 1, command)


def add_ios_notices(ios, text):
    # Keep these in Copy Bundle Resources so subsequent signed Xcode builds
    # also contain readable notices. Mirror the template's existing PCK entry.
    (ios / "LICENSES.txt").write_bytes(text)
    project = ios / "Gridlock.xcodeproj/project.pbxproj"
    lines = project.read_text().splitlines(keepends=True)
    refs = [line for line in lines if "/* Gridlock.pck" in line]
    if len(refs) != 4:
        raise ValueError("Review the changed iOS template's resource references")
    ids = set(re.findall(r"\b[A-F0-9]{24}\b", "".join(refs)))
    if len(ids) != 2:
        raise ValueError("Unexpected Xcode file and build IDs for Gridlock.pck")
    entries = {}
    for line in refs:
        entry = line.replace("Gridlock.pck", "LICENSES.txt")
        for index, uid in enumerate(sorted(ids)):
            entry = entry.replace(uid, f"ABCDEF0123456789ABCD{index:04d}")
        entries[line] = entry
    project.write_text("".join(line + entries.get(line, "") for line in lines))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--godot", default=str(INSTALLED) if INSTALLED.exists() else "godot"
    )
    parser.add_argument(
        "--output",
        type=Path,
        help=f"Output directory (defaults to build/web for Web or build/release-{VERSION} for native)",
    )
    parser.add_argument(
        "--team",
        default="",
        help="Optional Apple development team ID for the exported project",
    )
    targets = parser.add_mutually_exclusive_group()
    targets.add_argument("--mac-only", action="store_true")
    targets.add_argument("--ios-only", action="store_true")
    targets.add_argument("--web-only", action="store_true")
    args = parser.parse_args()

    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith(PINNED + "."):
        parser.error(f"Use Godot {PINNED} and matching templates; found {version}")
    if args.team and not re.fullmatch(r"[A-Z0-9]{10}", args.team):
        parser.error(
            "Apple development team ID must be 10 uppercase letters or digits."
        )

    notices.validate()
    text_bundle = notices.combined()
    output = (
        args.output
        or ROOT / "build" / ("web" if args.web_only else f"release-{VERSION}")
    ).resolve()
    output.mkdir(parents=True, exist_ok=True)

    # Export a source snapshot so team configuration never modifies the
    # repository's preset and generated artifacts never become game resources.
    with tempfile.TemporaryDirectory(prefix="gridlock-release-") as directory:
        source = Path(directory)
        for name in (
            "project.godot",
            "export_presets.cfg",
            "LICENSE",
            "THIRD_PARTY_NOTICES.md",
        ):
            shutil.copy2(ROOT / name, source / name)
        for name in ("assets", "scripts", "scenes", "licenses"):
            shutil.copytree(ROOT / name, source / name)
        (source / "tools").mkdir()
        shutil.copy2(
            ROOT / "tools" / "bake_scenery.gd", source / "tools" / "bake_scenery.gd"
        )
        preset = source / "export_presets.cfg"
        team = args.team or "0000000000"
        text = re.sub(
            r'application/app_store_team_id="[^"]*"',
            f'application/app_store_team_id="{team}"',
            preset.read_text(),
        )
        preset.write_text(text)
        if args.web_only:
            # WebAssembly uses Compatibility/WebGL. Keep native rendering and
            # import configuration in the project's original files intact.
            shutil.copytree(ROOT / "web", source / "web")
            project = source / "project.godot"
            settings = project.read_text()
            settings = settings.replace(
                'config/features=PackedStringArray("4.7", "Mobile")',
                'config/features=PackedStringArray("4.7", "GL Compatibility")',
            )
            settings = settings.replace(
                'renderer/rendering_method="mobile"',
                'renderer/rendering_method="gl_compatibility"',
            )
            settings = settings.replace(
                'renderer/rendering_method.mobile="mobile"',
                'renderer/rendering_method.mobile="gl_compatibility"',
            )
            settings = settings.replace(
                "textures/vram_compression/import_etc2_astc=true",
                "textures/vram_compression/import_etc2_astc=false",
            )
            project.write_text(settings)
        run_godot(
            args.godot, "--headless", "--path", source, "--editor", "--import", "--quit"
        )
        # Bake the static scenes from the same procedural source before export.
        # Ordinary gameplay can then load geometry without rebuilding it.
        run_godot(
            args.godot,
            "--headless",
            "--path",
            source,
            "--script",
            "tools/bake_scenery.gd",
        )
        run_godot(
            args.godot, "--headless", "--path", source, "--editor", "--import", "--quit"
        )

        if args.web_only:
            run_godot(
                args.godot,
                "--headless",
                "--path",
                source,
                "--export-release",
                "Web",
                output / "game.html",
            )
            for asset in (
                "web/index.html",
                "web/audio-unlock.js",
                "web/favicon-16.png",
                "web/favicon-32.png",
                "assets/ui/gridlock.svg",
                "assets/Nunito-Black.ttf",
                "assets/Nunito-OFL.txt",
            ):
                shutil.copy2(ROOT / asset, output)
            (output / "LICENSES.txt").write_bytes(text_bundle)
            notices.verify_pack(args.godot, output / "game.pck")
            (output / ".nojekyll").touch()
            for filename in (
                "index.html",
                "audio-unlock.js",
                "game.html",
                "game.js",
                "game.wasm",
                "game.pck",
                "game.icon.png",
                "game.apple-touch-icon.png",
            ):
                if not (output / filename).is_file():
                    raise FileNotFoundError(f"Web export is missing {filename}")
        elif not args.ios_only:
            if "codesign/codesign=1" not in preset.read_text().splitlines():
                raise ValueError(
                    "Review Mac signing before adding resources to a non-ad-hoc build"
                )
            mac = output / "macos"
            mac.mkdir(exist_ok=True)
            app = mac / "Gridlock.app"
            run_godot(
                args.godot,
                "--headless",
                "--path",
                source,
                "--export-release",
                "macOS Release",
                app,
            )
            resources = app / "Contents/Resources"
            notices.verify_pack(args.godot, resources / "Gridlock.pck")
            (resources / "LICENSES.txt").write_bytes(text_bundle)
            # The macOS preset is ad hoc. Seal the additional resource too.
            run("codesign", "--force", "--sign", "-", "--timestamp=none", app)
            run("codesign", "--verify", "--deep", "--strict", app)
            archive = output / "Gridlock-macOS.zip"
            partial = output / "Gridlock-macOS.partial.zip"
            run("ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", app, partial)
            with ZipFile(partial) as package:
                if (
                    package.read("Gridlock.app/Contents/Resources/LICENSES.txt")
                    != text_bundle
                ):
                    raise ValueError("Incomplete notices in the Mac archive")
            partial.replace(archive)

        if not args.mac_only and not args.web_only:
            ios = output / "ios"
            ios.mkdir(exist_ok=True)
            run_godot(
                args.godot,
                "--headless",
                "--path",
                source,
                "--export-release",
                "iOS",
                ios / "Gridlock.ipa",
            )
            add_ios_notices(ios, text_bundle)
            run(
                "xcodebuild",
                "-project",
                ios / "Gridlock.xcodeproj",
                "-scheme",
                "Gridlock",
                "-configuration",
                "Release",
                "-sdk",
                "iphoneos",
                "-destination",
                "generic/platform=iOS",
                "-derivedDataPath",
                ios / "DerivedData",
                "CODE_SIGNING_ALLOWED=NO",
                "build",
            )

            app = ios / "DerivedData/Build/Products/Release-iphoneos/Gridlock.app"
            if (app / "LICENSES.txt").read_bytes() != text_bundle:
                raise ValueError("Incomplete notices in the iPhone app")
            notices.verify_pack(args.godot, app / "Gridlock.pck")

    print(f"Release artifacts saved to {output}")


if __name__ == "__main__":
    main()
