# Shared download architecture

The English, German, and Albanian Downloads pages are rendered from the same
registry, `ratiomera-statistics/_shared/downloads.yml`. The registry uses schema 4
and groups materials by learning sequence, so another Statistics or Mathematics
sequence can be added without creating a second download system.

## Stable IDs and visible choices

Introduction to Statistics currently registers 36 stable logical download IDs:

- 24 individual document IDs, comprising one summary, exercise sheet, and
  complete solution set for each of eight topics. Each ID retains its PDF and
  editable Word actions.
- Eight topic-package IDs. Each points to one localized ZIP containing that
  topic's six PDF and Word documents.
- Four course-bundle IDs. `intro-statistics-all-materials` is the single primary
  complete package. The summary-only, exercise-only, and solution-only ZIPs are
  secondary choices inside a restrained disclosure.

All 36 logical choices remain directly downloadable from the static website.
The stable IDs connect the registry, shared renderer, document pipeline, and
validation without exposing usage measurements or depending on a remote API.

## Real files and deterministic bundles

Only entries marked `available` may define files. Every file record must point
to a real localized asset in the corresponding locale's `downloads/files/`
directory. Unavailable entries must not contain placeholder links or file
records.

Run `python3 scripts/build-download-bundles.py` after any registered PDF, Word,
topic title, package, or bundle definition changes. The builder creates and
validates 36 localized ZIP files: 24 topic packages and 12 course bundles.
Archives use stable top-level names, chronological topic folders, normalized
timestamps, and deterministic member ordering. Use `--check` to verify names,
members, timestamps, sizes, and checksums without rewriting them.

## Static download behavior

Every action uses a repository-local URL and declares its stable material ID.
The shared renderer does not contact a release service, analytics provider, or
first-party endpoint. A download therefore remains a normal static file request
served with the website. If a registered file is unavailable, the renderer
shows the localized unavailable state instead of emitting a fictional link.

## Validation

After editing the registry or renderer, run:

```bash
python3 scripts/build-download-bundles.py --check
Rscript scripts/validate-multilingual.R
```

The multilingual validator checks the source registry, stable IDs, localized
paths, ZIP magic, and renderer contract. The complete site build then verifies
the rendered links and localized download layouts.
