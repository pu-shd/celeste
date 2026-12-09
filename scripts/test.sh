#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
mode="${1:---container}"
case "$mode" in
  --container)
    mkdir -p build
    chmod 0777 build
    docker-compose build tests
    docker-compose run --rm tests
    ;;
  --local)
    py="${PYTHON:-$PWD/.venv/bin/python}"
    [ -x "$py" ] || { echo "FAILED: run uv sync --frozen --group dev" >&2; exit 1; }
    mkdir -p build/test-results
    "$(dirname "$py")/shellcheck" scripts/*.sh
    for script in scripts/*.sh; do bash -n "$script"; done
    echo "OK: shellcheck and shell syntax"
    "$py" -m ruff check tools/compliance tools/data_pipeline tools/data-pipeline/planfit tools/icons tools/testing tests/compliance tests/sort/cleanroom
    "$py" -m ruff format --check tools/compliance tools/data_pipeline tools/data-pipeline/planfit tools/icons tools/testing tests/compliance tests/sort/cleanroom
    "$py" -m mypy
    "$py" -m pytest -q --junitxml=build/test-results/junit.xml
    "$py" -c 'import xml.etree.ElementTree as E; r=E.parse("build/test-results/junit.xml").getroot(); s=r.find("testsuite"); assert s is not None; c={k:int(s.get(k,0)) for k in ("tests","failures","errors","skipped")}; print(c); assert c["tests"]>0 and not any(c[k] for k in ("failures","errors","skipped"))'
    reuse_rc=0
    "$py" -m reuse lint --json > build/reuse.json || reuse_rc=$?
    [ "$reuse_rc" -le 1 ] || { echo "FAILED: REUSE tool execution" >&2; exit 1; }
    set --
    if [ -n "${CELESTE_REUSE_BASELINE:-}" ]; then
      set -- --baseline "$CELESTE_REUSE_BASELINE"
    fi
    "$py" -m tools.compliance.reuse_policy --report build/reuse.json \
      --exceptions .reuse/known-exceptions.json --output build/reuse-summary.json \
      "$@"
    set --
    if [ -n "${CELESTE_DATA_BASELINE:-}" ]; then
      set -- --baseline "$CELESTE_DATA_BASELINE"
    fi
    "$py" -m tools.compliance.data_provenance "$@"
    "$py" -m tools.compliance.modification_notices
    "$py" -m tools.compliance.branding_footprint
    if [ "$(uname -s)" = Darwin ]; then
      # Tracing renders the theme SVGs with AppKit, so only macOS can rebuild them.
      "$py" -m tools.icons.trace_symbols --check
    fi
    echo "OK: all compliance checks passed (see explicit exception summary)"
    ;;
  *) echo "FAILED: usage: $0 [--container|--local]" >&2; exit 2 ;;
esac
