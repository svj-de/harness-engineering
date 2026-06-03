#!/usr/bin/env bash
set -euo pipefail

BASE="http://localhost:8000"
DOCS="docs/api/endpoints.md"
SERVER_PID=""

cleanup() {
    [[ -n "$SERVER_PID" ]] && kill "$SERVER_PID" 2>/dev/null || true
}
trap cleanup EXIT

uvicorn app.main:app --port 8000 --log-level warning &
SERVER_PID=$!

echo "Starting server (PID $SERVER_PID)..."
for i in $(seq 1 20); do
    curl -sf "$BASE/health" &>/dev/null && break
    sleep 0.5
done

TMPFILE=$(mktemp)
curl -s "$BASE/openapi.json" > "$TMPFILE"

python3 - "$TMPFILE" "$DOCS" <<'PYEOF'
import json, re, sys

openapi_path, docs_path = sys.argv[1], sys.argv[2]

with open(openapi_path) as f:
    spec = json.load(f)

# Normalise a path: strip trailing slash, collapse param names to {param}
def normalise(path):
    path = path.rstrip("/") or "/"
    return re.sub(r"\{[^}]+\}", "{param}", path)

# Collect (method, normalised_path) pairs from OpenAPI spec
api_routes = set()
for path, methods in spec.get("paths", {}).items():
    for method in methods:
        if method.upper() in ("GET", "POST", "PUT", "PATCH", "DELETE"):
            api_routes.add((method.upper(), normalise(path)))

# Parse documented routes from the markdown table rows: | METHOD | /path | … |
doc_routes = set()
with open(docs_path) as f:
    for line in f:
        m = re.match(r"\|\s*(GET|POST|PUT|PATCH|DELETE)\s*\|\s*(`?)(/[^`|]*)\2", line, re.I)
        if m:
            doc_routes.add((m.group(1).upper(), normalise(m.group(3).strip())))

undocumented = sorted(api_routes - doc_routes)
missing      = sorted(doc_routes - api_routes)
ok           = sorted(api_routes & doc_routes)

for method, path in ok:
    print(f"MATCH  {method:<7} {path}")

for method, path in undocumented:
    print(f"EXTRA  {method:<7} {path}  (in API, not in docs)")

for method, path in missing:
    print(f"MISS   {method:<7} {path}  (in docs, not in API)")

print(f"\nResults: {len(ok)} matched, {len(undocumented)} extra, {len(missing)} missing")
sys.exit(0 if not missing else 1)
PYEOF

rm -f "$TMPFILE"
