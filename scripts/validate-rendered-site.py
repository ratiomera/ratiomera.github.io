#!/usr/bin/env python3
"""Validate local targets and loaded resources in the rendered Pages tree."""

from __future__ import annotations

import argparse
import hashlib
import re
from dataclasses import dataclass
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit


SKIPPED_SCHEMES = {"about", "blob", "data", "javascript", "mailto", "tel"}
RESOURCE_TAGS = {"audio", "embed", "iframe", "img", "link", "object", "script", "source", "track", "video"}
ID_REFERENCE_ATTRIBUTES = {
    "aria-activedescendant",
    "aria-controls",
    "aria-describedby",
    "aria-details",
    "aria-errormessage",
    "aria-flowto",
    "aria-labelledby",
    "aria-owns",
    "for",
    "headers",
    "list",
}
PROHIBITED_COUNTER_TOKENS = (
    "counts.ratiomera.ch",
    "usage-page-visit-counter",
    "usage-download-count",
    "usage-counter-config",
    "page-visit-counter",
    "counter_route_map",
    "config/counters.yml",
)
LEARNER_COMPONENT_CLASSES = {
    "platform-cta", "home-intro", "home-study-steps", "home-project-note",
    "home-feedback", "topic-finder", "learning-guide", "practice-route",
    "concept-check", "basic-example", "lesson-review",
}
VOID_TAGS = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link",
             "meta", "param", "source", "track", "wbr"}
CONTENT_EXCLUDED_TAGS = {"header", "nav", "footer", "aside", "script", "style", "template"}
CONTENT_EXCLUDED_ROLES = {"banner", "navigation", "contentinfo", "complementary", "dialog", "search"}
SITE_STYLES = ("site.css", "dark-mode.css")


@dataclass(frozen=True)
class Reference:
    source: Path
    tag: str
    attribute: str
    value: str


@dataclass(frozen=True)
class IdReference:
    source: Path
    tag: str
    attribute: str
    value: str


@dataclass
class ElementFrame:
    tag: str
    line: int
    excluded: bool
    text_candidate: bool
    reported: bool = False


class PageParser(HTMLParser):
    def __init__(self, source: Path) -> None:
        super().__init__(convert_charrefs=True)
        self.source = source
        self.identifiers: set[str] = set()
        self.duplicate_identifiers: list[str] = []
        self.whitespace_identifiers: list[str] = []
        self.id_references: list[IdReference] = []
        self.images_without_alt = 0
        self.references: list[Reference] = []
        self.site_styles: list[str] = []
        self.outside_main_content: list[tuple[int, str]] = []
        self._ancestors: list[ElementFrame] = []
        self._seen_main = False

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = dict(attrs)
        if (tag == "link" and "stylesheet" in (values.get("rel") or "").lower().split()
                and "alternate" not in (values.get("rel") or "").lower().split()
                and "disabled" not in values and (values.get("media") or "").lower() in {"", "all", "screen"}
                and any(frame.tag == "head" for frame in self._ancestors)):
            self.site_styles.append(values.get("href") or "")
        inside_main = tag == "main" or any(frame.tag == "main" for frame in self._ancestors)
        excluded = (tag in CONTENT_EXCLUDED_TAGS
                    or values.get("role") in CONTENT_EXCLUDED_ROLES
                    or "hidden" in values or values.get("aria-hidden") == "true"
                    or any(frame.excluded for frame in self._ancestors))
        components = set((values.get("class") or "").split()) & LEARNER_COMPONENT_CLASSES
        reported = bool(components and not inside_main and not excluded
                        and not any(frame.reported for frame in self._ancestors))
        if reported:
            self.outside_main_content.append(
                (self.getpos()[0], f"<{tag} class={','.join(sorted(components))!r}>")
            )
        if tag not in VOID_TAGS:
            self._ancestors.append(ElementFrame(
                tag, self.getpos()[0], excluded,
                self._seen_main and not inside_main and not excluded and tag in {"section", "p"},
                reported,
            ))
        if tag == "main":
            self._seen_main = True
        identifier = values.get("id")
        if identifier:
            if identifier in self.identifiers:
                self.duplicate_identifiers.append(identifier)
            if any(character.isspace() for character in identifier):
                self.whitespace_identifiers.append(identifier)
            self.identifiers.add(identifier)
        if tag == "a" and values.get("name"):
            self.identifiers.add(values["name"])

        if tag == "img" and "alt" not in values:
            self.images_without_alt += 1

        for attribute in ID_REFERENCE_ATTRIBUTES:
            value = values.get(attribute)
            if value:
                self.id_references.append(IdReference(self.source, tag, attribute, value))

        for attribute in ("href", "src", "data"):
            value = values.get(attribute)
            if value:
                self.references.append(Reference(self.source, tag, attribute, value))

        for attribute in ("srcset",):
            value = values.get(attribute)
            if not value:
                continue
            for candidate in value.split(","):
                url = candidate.strip().split(maxsplit=1)[0]
                if url:
                    self.references.append(Reference(self.source, tag, attribute, url))


    def handle_endtag(self, tag: str) -> None:
        for index in range(len(self._ancestors) - 1, -1, -1):
            if self._ancestors[index].tag == tag:
                del self._ancestors[index:]
                break

    def handle_data(self, data: str) -> None:
        if not data.strip() or any(frame.excluded or frame.reported for frame in self._ancestors):
            return
        for frame in reversed(self._ancestors):
            if frame.text_candidate:
                self.outside_main_content.append(
                    (frame.line, f"<{frame.tag}> with reading content after </main>")
                )
                frame.reported = True
                break


def candidate_targets(target: Path, url_path: str) -> list[Path]:
    if target.is_dir() or url_path.endswith("/"):
        return [target / "index.html"]
    if target.suffix:
        return [target]
    return [target, target.with_suffix(".html"), target / "index.html"]


def style_stamp(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()[:16]


def stylesheet_errors(page: PageParser, site_root: Path, stamps: dict[str, str]) -> list[str]:
    if "quarto-header" not in page.identifiers:
        return []  # Minimal compatibility redirects do not load the site layout.
    messages = []
    for name in SITE_STYLES:
        target = site_root / "styles" / name
        links = [urlsplit(href) for href in page.site_styles
                 if Path(unquote(urlsplit(href).path)).name == name]
        if len(links) != 1:
            messages.append(f"expected one active {name} stylesheet, found {len(links)}")
            continue
        link = links[0]
        path = unquote(link.path)
        resolved = (site_root / path.lstrip("/") if path.startswith("/") else page.source.parent / path).resolve()
        if (link.scheme or link.netloc or link.fragment or resolved != target or name not in stamps
                or link.query != "v=" + stamps[name]):
            messages.append(f"incorrect path or content version for {name}")
    return messages


def validate(site_root: Path) -> int:
    site_root = site_root.resolve()
    html_files = sorted(site_root.rglob("*.html"))
    if not html_files:
        raise SystemExit(f"No rendered HTML files found under {site_root}")
    duplicate_copies = [path for path in html_files if is_duplicate_html_copy(path)]
    if duplicate_copies:
        for path in duplicate_copies:
            print(f"FAIL generated duplicate HTML copy: {path.relative_to(site_root)}")
        return 1

    identifiers: dict[Path, set[str]] = {}
    references: list[Reference] = []
    id_references: list[IdReference] = []
    duplicate_identifiers: list[tuple[Path, str]] = []
    whitespace_identifiers: list[tuple[Path, str]] = []
    images_without_alt: list[tuple[Path, int]] = []
    prohibited_counter_tokens: list[tuple[Path, str]] = []
    outside_main_content: list[tuple[Path, int, str]] = []
    styles = site_root / "styles"
    stamps = {name: style_stamp((styles / name).read_bytes()) for name in SITE_STYLES
              if not styles.is_symlink() and not (styles / name).is_symlink() and (styles / name).is_file()}
    style_errors: list[tuple[Path, str]] = []
    styled_pages = 0
    for html_file in html_files:
        html_text = html_file.read_text(encoding="utf-8", errors="strict")
        parser = PageParser(html_file)
        parser.feed(html_text)
        if "quarto-header" in parser.identifiers:
            styled_pages += 1
        style_errors.extend((html_file, message) for message in stylesheet_errors(parser, site_root, stamps))
        outside_main_content.extend(
            (html_file, line, description) for line, description in parser.outside_main_content
        )
        identifiers[html_file.resolve()] = parser.identifiers
        references.extend(parser.references)
        id_references.extend(parser.id_references)
        duplicate_identifiers.extend(
            (html_file, identifier) for identifier in parser.duplicate_identifiers
        )
        whitespace_identifiers.extend(
            (html_file, identifier) for identifier in parser.whitespace_identifiers
        )
        if parser.images_without_alt:
            images_without_alt.append((html_file, parser.images_without_alt))
        prohibited_counter_tokens.extend(
            (html_file, token)
            for token in PROHIBITED_COUNTER_TOKENS
            if token in html_text
        )

    missing: list[tuple[Reference, Path]] = []
    bad_fragments: list[tuple[Reference, Path, str]] = []
    outside: list[tuple[Reference, Path]] = []
    remote_resources: list[Reference] = []
    missing_id_references: list[tuple[IdReference, str]] = []

    for reference in references:
        split = urlsplit(reference.value)
        scheme = split.scheme.lower()
        if scheme in {"http", "https"} or reference.value.startswith("//"):
            if reference.tag in RESOURCE_TAGS:
                remote_resources.append(reference)
            continue
        if scheme in SKIPPED_SCHEMES:
            continue
        if scheme:
            continue

        url_path = unquote(split.path)
        if not url_path:
            target = reference.source.resolve()
        elif url_path.startswith("/"):
            target = (site_root / url_path.lstrip("/")).resolve()
        else:
            target = (reference.source.parent / url_path).resolve()

        try:
            target.relative_to(site_root)
        except ValueError:
            outside.append((reference, target))
            continue

        existing = next((path for path in candidate_targets(target, url_path) if path.exists()), None)
        if existing is None:
            missing.append((reference, target))
            continue

        fragment = unquote(split.fragment)
        if fragment and existing.suffix.lower() == ".html":
            if fragment not in identifiers.get(existing.resolve(), set()):
                bad_fragments.append((reference, existing, fragment))

    for reference in id_references:
        page_identifiers = identifiers.get(reference.source.resolve(), set())
        for identifier in reference.value.split():
            if identifier not in page_identifiers:
                missing_id_references.append((reference, identifier))

    failures = (
        len(missing)
        + len(bad_fragments)
        + len(outside)
        + len(remote_resources)
        + len(missing_id_references)
        + len(duplicate_identifiers)
        + len(whitespace_identifiers)
        + sum(count for _source, count in images_without_alt)
        + len(prohibited_counter_tokens)
        + len(outside_main_content)
        + len(style_errors)
    )
    if failures:
        for source, message in style_errors:
            print(f"STYLESHEET {source.relative_to(site_root)}: {message}")
        for source, line, description in outside_main_content:
            print(f"CONTENT OUTSIDE MAIN {source.relative_to(site_root)}:{line}: {description}")
        for reference, target in missing:
            print(f"MISSING {reference.source.relative_to(site_root)}: {reference.value} -> {target}")
        for reference, target, fragment in bad_fragments:
            print(
                f"BAD FRAGMENT {reference.source.relative_to(site_root)}: "
                f"{reference.value} -> {target}#{fragment}"
            )
        for reference, target in outside:
            print(f"OUTSIDE SITE {reference.source.relative_to(site_root)}: {reference.value} -> {target}")
        for reference in remote_resources:
            print(
                f"REMOTE RESOURCE {reference.source.relative_to(site_root)}: "
                f"<{reference.tag} {reference.attribute}={reference.value!r}>"
            )
        for reference, identifier in missing_id_references:
            print(
                f"MISSING ID REFERENCE {reference.source.relative_to(site_root)}: "
                f"<{reference.tag} {reference.attribute}={reference.value!r}> -> {identifier!r}"
            )
        for source, identifier in duplicate_identifiers:
            print(f"DUPLICATE ID {source.relative_to(site_root)}: {identifier!r}")
        for source, identifier in whitespace_identifiers:
            print(f"WHITESPACE IN ID {source.relative_to(site_root)}: {identifier!r}")
        for source, count in images_without_alt:
            print(f"MISSING IMG ALT {source.relative_to(site_root)}: {count} image(s)")
        for source, token in prohibited_counter_tokens:
            print(f"PROHIBITED COUNTER TOKEN {source.relative_to(site_root)}: {token!r}")
        print(
            "Rendered-site validation FAILED: "
            f"{len(missing)} missing target(s), {len(bad_fragments)} bad fragment(s), "
            f"{len(outside)} outside-site reference(s), {len(remote_resources)} remote resource(s), "
            f"{len(missing_id_references)} missing ID reference(s), "
            f"{len(duplicate_identifiers)} duplicate ID(s), "
            f"{len(whitespace_identifiers)} ID(s) containing whitespace, and "
            f"{sum(count for _source, count in images_without_alt)} image(s) without alt attributes, and "
            f"{len(prohibited_counter_tokens)} prohibited counter token(s), and "
            f"{len(outside_main_content)} escaped learner-content node(s), "
            f"{len(style_errors)} stylesheet delivery error(s)."
        )
        return 1

    local_count = sum(
        1
        for reference in references
        if not urlsplit(reference.value).scheme and not reference.value.startswith("//")
    )
    print(
        "Rendered-site validation PASS: "
        f"{len(html_files)} HTML file(s), {local_count} local reference(s), "
        f"content-versioned styles on {styled_pages} Quarto pages; "
        "no missing targets, bad fragments, outside-site references, remote resources, "
        "broken ID references, invalid IDs, images without alt attributes, counter hooks, or escaped learner content."
    )
    return 0


def is_duplicate_html_copy(path: Path) -> bool:
    return re.search(r"\.html [0-9]+\.html$", path.name, re.IGNORECASE) is not None


def containment_self_test() -> int:
    fixtures = [
        ('<main><p>Lesson</p><section class="platform-cta">Help</section></main>', False),
        ('<main><p>Lesson</p></main><section class="platform-cta"><p>Help</p></section>', True),
        ('<main><p>Lesson</p></main><p>Escaped reading content</p>', True),
        ('<p>Compatibility redirect without main</p>', False),
        ('<main>Lesson</main><footer><p>Copyright</p></footer>', False),
        ('<main>Lesson</main><nav><p>Next page</p></nav>', False),
        ('<main>Lesson</main><aside><p>Outline</p></aside>', False),
        ('<main>Lesson</main><div hidden><p>Hidden</p></div>', False),
        ('<main>Lesson</main><div role="dialog"><p>Search</p></div>', False),
        ('<main>Lesson</main><template><p>Template</p></template>', False),
        ('<main>Lesson</main><div class="not-platform-cta">Other</div>', False),
    ]
    fixtures.extend((f'<main>Lesson</main><div class="{name}">Content</div>', True)
                    for name in sorted(LEARNER_COMPONENT_CLASSES))
    for markup, expected in fixtures:
        parser = PageParser(Path("fixture.html"))
        parser.feed(markup)
        if bool(parser.outside_main_content) != expected:
            raise AssertionError(f"Containment fixture failed: {markup}")
    for name, expected in [
        ("about.html 2.html", True), ("about.html 30.html", True),
        ("about.html", False), ("topic-2.html", False), ("about 2.html", False),
    ]:
        if is_duplicate_html_copy(Path(name)) != expected:
            raise AssertionError(f"Duplicate-copy fixture failed: {name}")
    print(f"Rendered-site containment self-test PASS: {len(fixtures)} fixtures.")
    print("Rendered duplicate-copy filename self-test PASS: 5 fixtures.")
    # In-memory release pair: the old HTML must stop passing when just the
    # stylesheet bytes change. No browser cache, network or build is needed.
    root = Path.cwd().resolve()
    before = {name: style_stamp(name.encode()) for name in SITE_STYLES}
    after = {**before, "site.css": style_stamp(b"revised layout")}
    def link(name: str) -> str:
        return f'<link rel="stylesheet" href="../../styles/{name}?v={before[name]}">'
    links = "".join(link(name) for name in SITE_STYLES)
    for markup, versions, expect_errors in [
        (links, before, False),
        (links, after, True),
        (links.replace(before["site.css"], after["site.css"]), after, False),
        (links + link("site.css"), before, True),
        (link("dark-mode.css"), before, True),
        (links.replace("?v=", "?extra=1&amp;v="), before, True),
        (links.replace("../../styles/site.css", "site.css"), before, True),
        (links.replace('rel="stylesheet"', 'rel="preload"'), before, True),
        (links.replace("<link ", "<link disabled "), before, True),
    ]:
        page = PageParser(root / "de/pages/example.html")
        page.feed(f'<html><head>{markup}</head><body><header id="quarto-header"></header></body></html>')
        if bool(stylesheet_errors(page, root, versions)) != expect_errors:
            raise AssertionError("Stylesheet delivery fixture failed")
    redirect = PageParser(root / "alias.html")
    redirect.feed('<head><meta http-equiv="refresh" content="0; url=/"></head>')
    assert not stylesheet_errors(redirect, root, {})
    print("Stylesheet delivery self-test PASS: 10 fixtures.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--site-root", default="docs", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        return containment_self_test()
    return validate(args.site_root)


if __name__ == "__main__":
    raise SystemExit(main())
