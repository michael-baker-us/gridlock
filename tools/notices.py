"""Offline release notices. Only --upstream fetches from the pinned sources."""

import argparse
import hashlib
import shutil
import subprocess
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENGINE = "4.7.2"
GODOT = f"godotengine/godot/{ENGINE}-stable/"
EM = "emscripten-core/emscripten/6.0.1/"
SOURCES = {
    "assets/GODOT_LICENSE.txt": GODOT + "LICENSE.txt",
    "assets/GODOT_COPYRIGHT.txt": GODOT + "COPYRIGHT.txt",
    "licenses/Godot-Authors.txt": GODOT + "AUTHORS.md",
    "assets/Nunito-OFL.txt": "google/fonts/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/nunito/OFL.txt",
    "licenses/MoltenVK.txt": "KhronosGroup/MoltenVK/v1.4.1/LICENSE",
    "licenses/Emscripten.txt": EM + "LICENSE",
    "licenses/musl.txt": EM + "system/lib/libc/musl/COPYRIGHT",
    **{
        f"licenses/{name}.txt": EM + f"system/lib/{name}/LICENSE.TXT"
        for name in ("libcxx", "libcxxabi", "compiler-rt")
    },
}
RUST_NOTICE = "licenses/AccessKit-Rust.txt"
FILES = ("LICENSE", "THIRD_PARTY_NOTICES.md", *SOURCES, RUST_NOTICE)
DIGESTS = {
    "LICENSE": "fefe20218ff57c30574b4d668d9dc4a545edcb47f5bd2b74dbecd8e12fccd553",
    RUST_NOTICE: "501a1e6c8e380da887ba03f60f539477b50afa7c6ea192df1edf45bbdf82df20",
    "assets/GODOT_LICENSE.txt": "b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80",
    "assets/GODOT_COPYRIGHT.txt": "cb1980c88089573bcacd7221d777c689bb8bbd778799f24c27fca0fe5f774d6d",
    "licenses/Godot-Authors.txt": "6ca51d335b9de108ea53c5621e820c187d98c6faf92e14c8413ddb946b5e56cf",
    "assets/Nunito-OFL.txt": "580df76c95a1ec5ab878ceb25bb3d85c6a076804e9c970c8c6972aea775fdf65",
    "licenses/MoltenVK.txt": "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30",
    "licenses/Emscripten.txt": "620a78084fc7ca97c0b5dea9abf891f3ffcadfdbf305276f099c9c4e12fc1d86",
    "licenses/musl.txt": "b870108ec5e7790e9f9919064f1b9421d62d5f9b0e6c230c6adf7ea2da62e97b",
    "licenses/libcxx.txt": "539dd7aed86e8a4f12cbdd0e6c50c189c7d74847e4fecc64ce2c6ee3a01da38b",
    "licenses/libcxxabi.txt": "e2b35be49f7284a45b7baca8fc7b3ab7440e7902392b2528a457816b5bb2a15c",
    "licenses/compiler-rt.txt": "1a8f1058753f1ba890de984e48f0242a3a5c29a6a8f2ed9fd813f36985387e8d",
    "assets/Nunito-Black.ttf": "1030f33fe208324c83eb45d4d0d3123a022104a20b08447ae6abf9852b8c7642",
    "assets/Nunito-Bold.ttf": "085e544a14de2b90b5f44c1299b9c2eb4e83af52e0c59343de9e83ea34d54e49",
    "assets/ui/world.png": "631e0bd654bd182dd45342d9aa897e7ec6ead4bf078a71f5f85698aef417285f",
}


def validate(upstream=False):
    index = (ROOT / "THIRD_PARTY_NOTICES.md").read_text(encoding="utf-8")
    if ENGINE not in index:
        raise ValueError("Check the Godot version in the notice index")
    for name in FILES:
        if name != "THIRD_PARTY_NOTICES.md" and f"]({name})" not in index:
            raise ValueError(f"Missing notice link for {name}")
    for name, digest in DIGESTS.items():
        if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
            raise ValueError(
                f"Review changed asset or license before updating its digest: {name}"
            )
    for folder in ("assets", "licenses", "web"):
        for path in (ROOT / folder).rglob("*"):
            if path.suffix.lower() in {".ttf", ".otf", ".woff", ".woff2", ".txt"}:
                if path.relative_to(ROOT).as_posix() not in DIGESTS:
                    raise ValueError(f"Unreviewed notice or font: {path.name}")
    if upstream:
        import accesskit_notices

        if accesskit_notices.generate() != (ROOT / RUST_NOTICE).read_bytes():
            raise ValueError("AccessKit and Rust notices differ from upstream")
        for name, source in SOURCES.items():
            with urllib.request.urlopen(
                "https://raw.githubusercontent.com/" + source, timeout=30
            ) as response:
                if response.read() != (ROOT / name).read_bytes():
                    raise ValueError(f"Upstream notice differs: {name}")


def combined():
    return b"\n\n".join(
        f"=== {name} ===\n\n".encode() + (ROOT / name).read_bytes() for name in FILES
    )


def verify_pack(engine, pack):
    engine = Path(shutil.which(engine) or engine).resolve()
    hashes = [
        f"{name}={hashlib.sha256((ROOT / name).read_bytes()).hexdigest()}"
        for name in FILES
    ]
    subprocess.run(
        [
            engine,
            "--headless",
            "--main-pack",
            pack.resolve(),
            "--script",
            ROOT / "tools/check_pack.gd",
            "--",
            *hashes,
        ],
        check=True,
        cwd=pack.parent,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upstream", action="store_true")
    parser.add_argument("--output", type=Path, help="Write combined license text")
    parser.add_argument(
        "--pack", type=Path, help="Check notices inside an exported PCK"
    )
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    validate(args.upstream)
    if args.output:
        args.output.write_bytes(combined())
    if args.pack:
        verify_pack(args.godot, args.pack)
    print(f"Checked {len(FILES)} notice files.")
