#!/usr/bin/env bash

set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
project_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
cd "$project_dir"

case "${1:-}" in
  ""|--clean)
    # Never execute Quarto in this checkout. The wrapper copies only approved
    # source inputs to a fresh ASCII temporary path and installs validated docs
    # back into the already existing project without moving its directories.
    exec python3 -B "$script_dir/render-isolated.py" "$@"
    ;;
  --isolated-build)
    shift
    export QUARTO_PROJECT_DIR="$project_dir"
    python3 -B scripts/guard-render-paths.py
    if [ -z "${RATIOMERA_NATIVE_QUARTO:-}" ] || [ ! -x "$RATIOMERA_NATIVE_QUARTO" ]; then
      echo "The isolated build requires the verified native Quarto executable." >&2
      exit 1
    fi
    case "${1:-}" in
      "") render_command=("$RATIOMERA_NATIVE_QUARTO" render --no-clean) ;;
      --clean) render_command=("$RATIOMERA_NATIVE_QUARTO" render) ;;
      *) echo "Unexpected isolated-build argument." >&2; exit 2 ;;
    esac
    ;;
  *)
    echo "Usage: scripts/render-site.sh [--clean]" >&2
    exit 2
    ;;
esac

PYTHONDONTWRITEBYTECODE=1 python3 scripts/test-render-paths.py
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test-render-isolated.py
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test-quarto-local.py
PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-public-repository.py --self-test
PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-rendered-site.py --self-test
PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-public-repository.py --scope source
PYTHONDONTWRITEBYTECODE=1 python3 scripts/verify-dependencies.py --scope assets
Rscript --vanilla scripts/snapshot-r-dependencies.R --verify renv.lock
Rscript --vanilla scripts/test-glossary.R
Rscript scripts/validate-multilingual.R
node scripts/test-update-entries.mjs
node scripts/test-topic-finder.mjs
node scripts/test-topic-navigation.mjs
node scripts/audit-runtime-stability.mjs --self-test
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test-preview-static-site.py
node scripts/audit-static-png-edges.mjs --self-test
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test-learner-flow.py
"${render_command[@]}"
PYTHONDONTWRITEBYTECODE=1 python3 scripts/guard-render-paths.py

validate_public_output() {
  # These checks run after Quarto in the isolated stage. Restore reviewed
  # dependencies, normalize MathJax, and verify references/widgets together.
  Rscript scripts/ensure-site-libs.R
  Rscript scripts/localize-mathjax.R
  PYTHONDONTWRITEBYTECODE=1 python3 scripts/guard-quarto-storage.py
  python3 -B scripts/prune-unused-output.py --prune-isolated
  PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-rendered-site.py
  PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-rendered-theme.py
  PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-rendered-widgets.py
  PYTHONDONTWRITEBYTECODE=1 python3 scripts/verify-dependencies.py --scope assets --site docs
}

validate_public_output
Rscript scripts/test-concept-routes.R
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test-learner-flow.py --site docs
node scripts/test-compatibility-links.mjs --site docs --require-rendered
node scripts/test-link-origins.mjs --site docs --require-rendered

# This stage is deliberately outside cloud synchronization. The outer wrapper
# verifies the installed manifest again in the original, existing docs folder.

RATIOMERA_AUDIT_ROOT="$project_dir" node scripts/audit-static-png-edges.mjs --run
PYTHONDONTWRITEBYTECODE=1 python3 scripts/validate-public-repository.py

echo "Ratiomera site render and final output validation completed."
