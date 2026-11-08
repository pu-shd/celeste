#!/usr/bin/env bash
# Lint, format, type, schema, and test checks. Used by the container and by CI.
# Every step must report success explicitly; skipped or empty test runs fail.
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONPATH="${PYTHONPATH:-}${PYTHONPATH:+:}$PWD/src"
PY="${PYTHON:-python3}"
if [ -x .venv/bin/python ] && [ -z "${PYTHON:-}" ]; then PY=.venv/bin/python; fi

step() { printf '\n== %s\n' "$*"; }

step "shellcheck"
shellcheck -x -P SCRIPTDIR scripts/*.sh vm/*.sh tests/run_checks.sh
for f in scripts/*.sh vm/*.sh tests/run_checks.sh; do bash -n "$f"; done
echo "shellcheck: $(find scripts vm -name '*.sh' | wc -l | tr -d ' ') scripts + run_checks.sh OK"

step "ruff"
"$PY" -m ruff check src tests
"$PY" -m ruff format --check src tests

step "mypy"
"$PY" -m mypy

step "lock and record validation"
"$PY" -m cartes --repo-root "$PWD" validate

step "pytest"
mkdir -p build/test-results
"$PY" -m pytest -q --junitxml=build/test-results/junit.xml
"$PY" - <<'PYEOF'
import sys
import xml.etree.ElementTree as ET
root = ET.parse("build/test-results/junit.xml").getroot()
suite = root if root.tag == "testsuite" else root.find("testsuite")
assert suite is not None
tests, failures, errors, skipped = (int(suite.get(k, 0)) for k in ("tests", "failures", "errors", "skipped"))
print(f"tests={tests} failures={failures} errors={errors} skipped={skipped}")
if tests == 0 or failures or errors or skipped:
    sys.exit("FAILED: test run was empty, failing, or had skipped tests")
PYEOF
echo "OK: all checks passed"
