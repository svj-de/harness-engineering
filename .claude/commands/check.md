Run both verification scripts and report the results.

1. Run `bash scripts/check-health.sh` — starts the server, exercises every documented endpoint, and reports PASS/FAIL per request.
2. Run `bash scripts/check-schema.sh` — starts the server, fetches `/openapi.json`, and compares its paths against `docs/api/endpoints.md`, reporting MATCH / EXTRA / MISS per route.

Report the combined output. If either script exits non-zero, surface the failures clearly and suggest next steps.
