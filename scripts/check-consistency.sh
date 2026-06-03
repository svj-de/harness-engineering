#!/usr/bin/env bash
# Static consistency check — no server required.
# Checks: (1) route drift between code and docs, (2) test collection, (3) TODO scan.
set -uo pipefail

PASS=0
FAIL=0

section() { echo; echo "=== $1 ==="; }
pass()    { echo "PASS  $*"; PASS=$((PASS + 1)); }
fail()    { echo "FAIL  $*"; FAIL=$((FAIL + 1)); }

# ── 1. Route drift: code vs docs/api/endpoints.md ──────────────────────────
section "Route drift: app/routers/ vs docs/api/endpoints.md"

if python3 - <<'PYEOF'
import re, sys
from pathlib import Path

DOCS        = Path("docs/api/endpoints.md")
ROUTERS_DIR = Path("app/routers")
MAIN        = Path("app/main.py")

def normalise(path):
    path = path.rstrip("/") or "/"
    return re.sub(r"\{[^}]+\}", "{param}", path)

code_routes = set()

for f in ROUTERS_DIR.glob("*.py"):
    if f.name == "__init__.py":
        continue
    src = f.read_text()
    m = re.search(r'APIRouter\([^)]*prefix\s*=\s*["\']([^"\']+)["\']', src)
    prefix = m.group(1).rstrip("/") if m else ""
    for method, path in re.findall(
        r'@router\.(get|post|put|patch|delete)\(["\']([^"\']*)["\']', src, re.I
    ):
        full = normalise(prefix + ("" if path == "/" else path))
        code_routes.add((method.upper(), full))

for method, path in re.findall(
    r'@app\.(get|post|put|patch|delete)\(["\']([^"\']*)["\']', MAIN.read_text(), re.I
):
    code_routes.add((method.upper(), normalise(path)))

doc_routes = set()
with open(DOCS) as f:
    for line in f:
        m = re.match(r"\|\s*(GET|POST|PUT|PATCH|DELETE)\s*\|\s*(`?)(/[^`|]*)\2", line, re.I)
        if m:
            doc_routes.add((m.group(1).upper(), normalise(m.group(3).strip())))

ok           = sorted(code_routes & doc_routes)
undocumented = sorted(code_routes - doc_routes)
missing      = sorted(doc_routes - code_routes)

for method, path in ok:
    print(f"MATCH  {method:<7} {path}")
for method, path in undocumented:
    print(f"EXTRA  {method:<7} {path}  (in code, not in docs)")
for method, path in missing:
    print(f"MISS   {method:<7} {path}  (in docs, not in code)")

print(f"\nResults: {len(ok)} matched, {len(undocumented)} extra, {len(missing)} missing")
sys.exit(0 if not undocumented and not missing else 1)
PYEOF
then
    pass "Routes match docs"
else
    fail "Route drift detected — run doc-gardener or update docs/api/endpoints.md"
fi

# ── 2. Test suite collects cleanly ─────────────────────────────────────────
section "Test discovery"

if pytest --collect-only -q 2>&1 | grep -qiE "^(ERROR|ERRORS|ImportError|ModuleNotFound)"; then
    pytest --collect-only -q 2>&1 | grep -iE "error" | head -10
    fail "pytest collection errors"
elif pytest --collect-only -q >/dev/null 2>&1; then
    COUNT=$(pytest --collect-only -q 2>/dev/null | grep -cE "<" || echo "?")
    pass "pytest collects $COUNT tests without errors"
else
    fail "pytest collection failed"
fi

# ── 3. TODO / FIXME scan ───────────────────────────────────────────────────
section "TODO / FIXME / HACK / XXX scan"

TODOS=$(grep -rn --include="*.py" "TODO\|FIXME\|HACK\|XXX" app/ tests/ 2>/dev/null || true)
if [ -z "$TODOS" ]; then
    pass "No outstanding TODOs"
else
    echo "$TODOS"
    COUNT=$(echo "$TODOS" | wc -l | tr -d ' ')
    fail "$COUNT TODO/FIXME/HACK/XXX item(s) need resolution"
fi

# ── Summary ────────────────────────────────────────────────────────────────
echo
echo "========================================"
printf "  %d passed  |  %d failed\n" "$PASS" "$FAIL"
echo "========================================"
[ "$FAIL" -eq 0 ]
