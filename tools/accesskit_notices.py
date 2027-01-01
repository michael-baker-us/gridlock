"""Rebuild the bundled macOS AccessKit notices from the two pinned Rust lockfiles.

Used only for online verification. Read license files without installing any crates.
"""

import hashlib
import io
import sys
import tarfile
from urllib.request import urlopen

import tomllib

C = "AccessKit/accesskit-c/826d672661f9453c8b269ab3946dbcbae6300555"
RUST = "rust-lang/rust/2d8144b7880597b6e6d3dfd63a9a9efae3f533d3"
OBJC = "madsmtm/objc2/4fc083f1c6d6784577e38b0ee8dbd344481e2fd2"
STD = "addr2line adler2 cfg-if foldhash gimli hashbrown libc memchr miniz_oxide object rustc-demangle"


def fetch(url):
    with urlopen(url, timeout=30) as response:
        return response.read()


def raw(path):
    return fetch("https://raw.githubusercontent.com/" + path)


def lock(path):
    packages = tomllib.loads(raw(path + "/Cargo.lock").decode())["package"]
    return {p["name"]: p for p in packages}


def crate_license(package):
    name = package["name"]
    folder = name + "-" + package["version"]
    data = fetch(f"https://static.crates.io/crates/{name}/{folder}.crate")
    if hashlib.sha256(data).hexdigest() != package["checksum"]:
        raise ValueError(f"Lockfile checksum mismatch for {folder}")
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as crate:
        for filename in ("LICENSE-MIT", "LICENSE-MIT.md", "LICENSE"):
            if f"{folder}/{filename}" in crate.getnames():
                return crate.extractfile(f"{folder}/{filename}").read()
    raise ValueError(f"Check the license of {folder}")


def generate():
    bindings = lock(C)
    rust = lock(RUST + "/library")
    # Include optional macOS framework bindings conservatively. Linux, Android
    # and Windows backends and compiler-only dependencies are outside this set.
    names = set()
    todo = ["accesskit_macos"]
    while todo:
        name = todo.pop()
        if name not in names:
            names.add(name)
            todo.extend(d.split()[0] for d in bindings[name].get("dependencies", []))
    packages = [bindings[n] for n in sorted(names)] + [rust[n] for n in STD.split()]
    accesskit = raw(C + "/LICENSE-MIT")
    objc = raw(OBJC + "/LICENSE.txt")
    texts = {accesskit: ["accesskit-c 0.22.3"]}
    for package in packages:
        name = package["name"]
        if name.startswith("accesskit"):
            text = accesskit
        elif name.startswith("objc") or name == "block2":
            text = objc
        else:
            text = crate_license(package)
        texts.setdefault(text, []).append(name + " " + package["version"])
    sections = [
        b"AccessKit C and Rust runtime notices for macOS",
        b"Copyright 2023 The AccessKit Authors. All rights reserved.\n"
        b"Portions derived from rustls-ffi, Copyright (c) 2021, Jacob Hoffman-Andrews <jsha@letsencrypt.org>",
        raw(C + "/AUTHORS"),
        raw(C + "/LICENSE.chromium"),
        b"Rust standard library\n" + raw(RUST + "/LICENSE-MIT"),
    ]
    for text, crates in texts.items():
        sections.append(", ".join(crates).encode() + b"\n\n" + text)
    return b"\n\n".join(sections)


if __name__ == "__main__":
    sys.stdout.buffer.write(generate())
