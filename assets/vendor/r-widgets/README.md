# Vendored R htmlwidget browser dependencies

This directory owns the browser files required by the Introduction to
Statistics Simulated Example tabs. Quarto and the R packages still generate
the widget HTML and JSON payloads. The final page references are rewritten to
this stable source-owned resource tree because the cloud file provider can
prune selected files from Quarto's generated `docs/site_libs` directory after
an otherwise successful render.

Most versioned paths are copied byte-for-byte from the matching files generated
in `.quarto/_freeze/site_libs` by the reviewed local toolchain. The reviewed
jQuery and Plotly.js runtime replacements listed below intentionally differ
from that cache. These files comprise
HTMLWidgets, htmltools fill CSS, jQuery, DT/DataTables, Crosstalk, Plotly, and
typedarray. Do not edit minified or generated vendor files by hand. When an R
package version changes, regenerate this complete owned set, retain the
versioned directories, run `scripts/render-site.sh`, and require
`scripts/validate-rendered-widgets.py` to confirm source-to-published byte
identity and live widget initialization.

## Third-party notices

The runtime files remain third-party software under their respective
licenses. The copied notices in [`licenses/`](licenses/) travel with the
published vendor directory. Ratiomera's source ownership of this directory
means that the files are versioned and deployed reliably; it does not change
their copyright or license terms.

| Runtime path | Upstream component | Version | License notice |
|---|---|---:|---|
| `htmltools-fill-0.5.9/` | R package `htmltools` | 0.5.9 | GPL-2.0-or-later; `licenses/GPL-2.txt` |
| `htmlwidgets-1.6.4/` | R package `htmlwidgets` | 1.6.4 | MIT; `licenses/htmlwidgets-LICENSE` and `licenses/MIT-template.txt` |
| `jquery-3.7.1/` | jQuery / OpenJS Foundation | 3.7.1 | MIT; `licenses/jquery-3.7.1-LICENSE.txt` |
| `datatables-binding-0.34.0/`, `datatables-css-0.0.0/` | R package `DT` | 0.34.0 | MIT; `licenses/DT-LICENSE` and `licenses/MIT-template.txt` |
| `dt-core-1.13.6/` | DataTables | 1.13.6 | MIT; `licenses/DataTables-LICENSE.txt` |
| `crosstalk-1.2.2/` | R package `crosstalk` | 1.2.2 | MIT; `licenses/crosstalk-LICENSE` and `licenses/MIT-template.txt` |
| `plotly-binding-4.11.0/`, `plotly-htmlwidgets-css-2.11.1/` | R package `plotly` | 4.11.0 | MIT; `licenses/plotly-R-LICENSE` and `licenses/MIT-template.txt` |
| `plotly-main-2.35.3/` | Plotly.js | 2.35.3 | MIT; `licenses/plotlyjs-2.35.3-LICENSE` |
| `plotly-cartesian-2.35.3/` | Plotly.js Cartesian bundle | 2.35.3 | MIT; `licenses/plotlyjs-2.35.3-LICENSE` |
| `typedarray-0.1/` | Plotly typedarray helper | 0.1 | MIT; `licenses/typedarray-LICENSE` |

The package-specific R `LICENSE` files record the applicable copyright
holders; `MIT-template.txt` contains R's standard MIT terms referenced by
those files. The minified jQuery file also retains its upstream license
banner.

## Reviewed compatible runtime replacements (2026-11-03)

- jQuery 3.7.1 comes from
  `https://code.jquery.com/jquery-3.7.1.min.js`. Its SHA-256 is
  `fc9a93dd241f6b045cbff0481cf4e1901becd0e12fb45166a8f17f95823f0b1a`,
  matching the official release-page SRI
  `sha256-/JqT3SQfawRcv/BIHPThkBvs0OEvtFFmqPF/lYI/Cxo=`.
- Plotly.js 2.35.3 comes from
  `https://cdn.plot.ly/plotly-2.35.3.min.js`. Its SHA-256 is
  `fc84e3cfa55d23d3654c562ea5deb3c274eb6972a6adf66941d1a821e34825e4`.
  The corresponding npm package is `plotly.js-dist-min@2.35.3`.
  This same-major replacement addresses CVE-2023-46308
  ([upstream fix](https://github.com/plotly/plotly.js/releases/tag/v2.25.2)).

## Plotly Cartesian bundle in use (2026-11-11)

The locally vendored, same-version partial bundle comes from
`https://cdn.plot.ly/plotly-cartesian-2.35.3.min.js`. Its reviewed SHA-256 is
`1836dca6fbe9477c789e8a4affd2b2be59fabe8daf8df49c391809d65490c955`
and its size is 1,358,887 bytes. The
[upstream bundle inventory](https://github.com/plotly/plotly.js/blob/v2.35.3/dist/README.md)
lists `bar`, `box`, and `scatter` among its supported traces; those are the
trace types in Ratiomera's currently rendered lesson figures. All 24 localized
topic pages use the smaller local bundle after figure, responsive-layout and
real-pointer navigation checks. The full 2.35.3 bundle remains in this
source-owned inventory as a fallback, but lesson HTML does not request it.
Both bundles use the same versioned MIT notice above. No CDN request is made
by the published site: browser runtimes are served from this local tree.

The R bindings and their integration CSS remain unchanged; the directory name
`plotly-htmlwidgets-css-2.11.1` identifies that unchanged CSS, not the loaded
Plotly.js engine. `scripts/ensure-site-libs.R` maps the old generated runtime
URLs to the reviewed replacements, then retires only six named obsolete
published files. Original licence notices remain for provenance.

The exact source-owned asset inventory is checked by
`scripts/verify-dependencies.py` against `config/dependency-lock.json`.
Checksums establish file identity, not freedom from vulnerabilities. See
`scripts/README-dependencies.md` for the review scope, remaining maintenance
items and environment setup. Do not replace a minified runtime without its
matching upstream provenance, licence, lock update and full browser tests.
