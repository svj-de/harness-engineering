#!/usr/bin/env bash
set -euo pipefail

BASE="http://localhost:8000"
PASS=0
FAIL=0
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

check() {
    local label=$1 method=$2 url=$3 expected=$4
    shift 4
    local actual
    actual=$(curl -s -o /dev/null -w "%{http_code}" -X "$method" "$url" "$@")
    if [[ "$actual" == "$expected" ]]; then
        echo "PASS  $label"
        PASS=$((PASS + 1))
    else
        echo "FAIL  $label  (expected $expected, got $actual)"
        FAIL=$((FAIL + 1))
    fi
}

check "GET  /health"        GET    "$BASE/health"     200
check "GET  /books"         GET    "$BASE/books/"     200
check "POST /books"         POST   "$BASE/books/"     201 \
    -H "Content-Type: application/json" \
    -d '{"title":"Test Book","author":"Test Author","year":2024,"isbn":"978-0000000001"}'
check "GET  /books/1"       GET    "$BASE/books/1"    200
check "PUT  /books/1"       PUT    "$BASE/books/1"    200 \
    -H "Content-Type: application/json" \
    -d '{"title":"Updated Title"}'
check "DELETE /books/1"     DELETE "$BASE/books/1"    204
check "GET  /books/9999"    GET    "$BASE/books/9999"  404
check "DELETE /books/9999"  DELETE "$BASE/books/9999"  404

echo ""
echo "Results: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
