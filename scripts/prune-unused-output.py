#!/usr/bin/env python3
"""Verify or prune named, unreferenced Quarto outputs after dependency rewriting."""

import argparse
from pathlib import Path
import re


# Deliberately enumerate files, not wildcard directory deletion. A future
# package with extra runtime files must be reviewed before its output changes.
DUPLICATES = {
    "crosstalk-1.2.2": (
        "css/crosstalk.min.css", "js/crosstalk.js", "js/crosstalk.js.map",
        "js/crosstalk.min.js", "js/crosstalk.min.js.map", "scss/crosstalk.scss",
    ),
    "datatables-binding-0.34.0": ("datatables.js",),
    "datatables-css-0.0.0": ("datatables-crosstalk.css",),
    "dt-core-1.13.6": (
        "css/jquery.dataTables.extra.css", "css/jquery.dataTables.min.css",
        "js/jquery.dataTables.min.js",
    ),
    "htmltools-fill-0.5.9": ("fill.css",),
    "htmlwidgets-1.6.4": ("htmlwidgets.js",),
    "plotly-binding-4.11.0": ("plotly.js",),
    "plotly-htmlwidgets-css-2.11.1": ("plotly-htmlwidgets.css",),
    "typedarray-0.1": ("typedarray.min.js",),
}
FULL = Path("assets/vendor/r-widgets/plotly-main-2.35.3/plotly-2.35.3.min.js")
FILES = {Path("site_libs", name, path) for name, paths in DUPLICATES.items() for path in paths}
FILES.update((FULL, Path("search.json")))
ROOTS = {Path("site_libs", name) for name in DUPLICATES} | {FULL.parent}
DIRS = {directory for path in FILES for directory in path.parents
        if directory in ROOTS or ROOTS.intersection(directory.parents)}
MARKERS = tuple(b"site_libs/" + name.encode() + b"/" for name in DUPLICATES) + (
    FULL.parent.name.encode() + b"/", b"search.json",
)
TEXT = {".html", ".htm", ".js", ".mjs", ".css", ".map", ".svg", ".xml", ".json", ".webmanifest"}


def inventory(project, *, prune=False, require_clean=False):
    docs = project / "docs"
    if prune and not (project.resolve() == project and project.name == "project"
                      and project.parent.parent == Path("/private/tmp")
                      and project.parent.name.startswith("ratiomera-render-")):
        raise ValueError("Cleanup is permitted only in the isolated render stage")
    if docs.is_symlink() or not (docs / "index.html").is_file():
        raise ValueError("Expected an existing rendered docs directory")
    config = (project / "_quarto.yml").read_text()
    website = re.search(r"^website:\s*\n((?:[ \t].*\n|\n)*)", config, re.M)
    if not website or not re.search(r"^  search: false\s*(?:#.*)?$", website[1], re.M):
        raise ValueError("Website search is not explicitly disabled; preserve its index")
    present, directories = [], []
    for entry in docs.rglob("*"):
        rel = entry.relative_to(docs)
        if entry.is_symlink():
            raise ValueError(f"Unexpected output symlink: {rel}")
        if rel in DIRS and entry.is_dir():
            directories.append(entry)
        elif rel in FILES and entry.is_file():
            present.append(entry)
        elif rel in DIRS or rel in FILES or any(parent in DIRS for parent in rel.parents):
            raise ValueError(f"Unexpected file or type inside a cleanup target: {rel}")
        elif entry.is_file() and entry.suffix.lower() in TEXT:
            data = entry.read_bytes()
            # A path inside site_libs may refer to a sibling by its bare name.
            patterns = MARKERS
            if rel.parts[0] == "site_libs":
                patterns += tuple(name.encode() + b"/" for name in DUPLICATES)
            if any(marker in data for marker in patterns):
                raise ValueError(f"Retained page or runtime still references an excluded output: {rel}")
    if require_clean and (present or directories):
        raise ValueError("Excluded artifacts remain in the public output")
    size = sum(entry.stat().st_size for entry in present)
    if prune:
        for entry in present:
            entry.unlink()
        for directory in sorted(directories, key=lambda item: len(item.parts), reverse=True):
            directory.rmdir()
    return len(present), size


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--prune-isolated", action="store_true")
    mode.add_argument("--require-clean", action="store_true")
    args = parser.parse_args()
    try:
        count, size = inventory(Path(__file__).resolve().parents[1], prune=args.prune_isolated,
                                require_clean=args.require_clean)
    except (OSError, ValueError) as error:
        parser.exit(1, f"FAIL unused output: {error}\n")
    verb = "pruned" if args.prune_isolated else "found"
    print(f"PASS unused output: {verb} {count} unreferenced file(s), {size:,} bytes.")


if __name__ == "__main__":
    main()
