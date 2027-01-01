"""Check local documentation targets, release versions and redistribution files offline."""

import re
from urllib.parse import unquote, urlsplit

import notices

ROOT = notices.ROOT


def links():
    pages = [
        *ROOT.glob("*.md"),
        *(ROOT / "docs").rglob("*.md"),
        *(ROOT / ".github").rglob("*.md"),
    ]
    count = 0
    errors = []
    headings = {}
    for page in pages:
        text = page.read_text(encoding="utf-8")
        for match in re.finditer(
            r'''\]\(([^)\s]+)\)|<(?:img|a)\b[^>]*?(?:src|href)="([^"]+)"''', text
        ):
            link = urlsplit(match[1] or match[2])
            if link.scheme or link.netloc:
                continue
            target = (page.parent / unquote(link.path)).resolve() if link.path else page
            count += 1
            valid = target.is_relative_to(ROOT) and target.exists()
            if valid and link.fragment and target.suffix == ".md":
                if target not in headings:
                    titles = re.findall(
                        r"^#{1,6} (.+)$", target.read_text(encoding="utf-8"), re.M
                    )
                    headings[target] = {
                        re.sub(r"[^\w -]", "", title.lower()).replace(" ", "-")
                        for title in titles
                    }
                valid = unquote(link.fragment) in headings[target]
            if not valid:
                line = text.count("\n", 0, match.start()) + 1
                errors.append(
                    f"{page.relative_to(ROOT)}:{line} missing {link.geturl()}"
                )
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Checked {count} local links in {len(pages)} Markdown files.")


def versions():
    project = (ROOT / "project.godot").read_text()
    version = re.search(r'^config/version="([^"]+)"', project, re.M)[1]
    presets = (ROOT / "export_presets.cfg").read_text()
    builds = re.findall(r'^application/version="(\d+)"', presets, re.M)
    if (
        len(builds) != 2
        or len(set(builds)) != 1
        or presets.count(f'application/short_version="{version}"') != 2
        or presets.count(f'export_path="build/release-{version}/') != 2
    ):
        raise SystemExit(
            "Check project.godot and both native versions, build numbers and paths"
        )
    workflow = (ROOT / ".github/workflows/pages.yml").read_text()
    if f"/{notices.ENGINE}-stable" not in workflow:
        raise SystemExit("Check the Godot version pinned in the Pages workflow")
    print(f"Gridlock {version}, build {builds[0]}, Godot {notices.ENGINE}.")


if __name__ == "__main__":
    notices.validate()
    versions()
    links()
