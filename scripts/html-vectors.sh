#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(uname -s)" = Linux ] && [ -f /.dockerenv ] && \
  [ "${NAVCELESTE_COMPILE_CONTAINER:-}" = 1 ] || {
    echo "FAILED: HTML vectors require the isolated compile container" >&2; exit 1;
  }
mkdir -p build/html
fpc -Fu/opt/lazarus/lcl/units/aarch64-linux \
  -Fu/opt/lazarus/lcl/units/aarch64-linux/gtk2 \
  -Fu/opt/lazarus/components/lazutils/lib/aarch64-linux \
  -Fu/opt/lazarus/packager/units/aarch64-linux \
  -Fu/opt/lazarus/components/turbopower_ipro/units/aarch64-linux/gtk2 \
  -FEbuild/html -FUbuild/html tests/html/ipro_vectors.pas
xvfb-run -a build/html/ipro_vectors tests/html/detail.html build/html/ipro-observed.json
.venv/bin/python - <<'PYEOF'
import json
from pathlib import Path
expected = json.loads(Path("tests/html/expected.json").read_text())
observed = json.loads(Path("build/html/ipro-observed.json").read_text())
if observed != expected:
    raise SystemExit(f"FAILED: original IPro vector mismatch: {observed!r}")
print(f"OK: original IPro vectors match: {len(observed['links'])} links, {len(observed['images'])} images")
PYEOF

fpc -Fuskychart -Fu/opt/lazarus/components/lazutils/lib/aarch64-linux \
  -FEbuild/html -FUbuild/html tests/html/content_vectors.pas
build/html/content_vectors
