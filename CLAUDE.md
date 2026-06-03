# Bookshelf API

A tutorial REST API for managing a personal book collection.

## Tech Stack

- Python 3.13
- FastAPI — HTTP layer
- SQLModel — ORM + schema (wraps SQLAlchemy + Pydantic)
- SQLite — database
- pytest — testing

## Run Commands

```bash
# Install dependencies
pip install -r requirements.txt

# Start dev server
uvicorn app.main:app --reload

# Run tests
pytest

# Run tests with coverage
pytest --cov=app
```

## Architecture

Strict one-way dependency chain — never reverse:

```
models → database → services → api
```

| Layer    | Location          | Responsibility                        |
| -------- | ----------------- | ------------------------------------- |
| models   | `app/models/`     | SQLModel table and schema definitions |
| database | `app/database.py` | Session factory, engine setup         |
| services | `app/services/`   | Business logic, DB queries            |
| api      | `app/routers/`    | HTTP handlers, request/response only  |

## Forbidden Patterns

- No direct DB access from `app/routers/` — go through services
- No business logic in models — keep them as pure data definitions
- No circular imports between layers
- No bare `except:` clauses — always catch specific exceptions
- No hard-coded strings for status values — use enums

## Verification Scripts

Two scripts in `scripts/` let you sanity-check the running API without touching the test suite.

| Script | What it does |
|--------|--------------|
| `bash scripts/check-health.sh` | Starts the server, curls every documented endpoint with realistic payloads, reports PASS/FAIL per request |
| `bash scripts/check-schema.sh` | Starts the server, fetches `/openapi.json`, and diffs its paths against `docs/api/endpoints.md` — reports MATCH / EXTRA / MISS per route |

Run both at once with the `/check` custom command.

Both scripts start their own server on port 8000 and kill it on exit — don't run them while the dev server is already on that port.

## Automated Maintenance

### Consistency check (static, no server)

`bash scripts/check-consistency.sh` runs three checks without starting a server:

| Check | What it catches |
|-------|-----------------|
| Route drift | Routes in `app/routers/` or `app/main.py` that are missing from (or removed from) `docs/api/endpoints.md` |
| Test discovery | `pytest --collect-only` errors — broken imports, missing fixtures |
| TODO scan | `TODO / FIXME / HACK / XXX` in `app/` and `tests/` |

This runs automatically on every PR and push to `main`, and on a weekly Monday cron, via `.github/workflows/consistency-check.yml`.

### Fixing documentation drift

When `check-consistency.sh` reports route drift, run the `doc-gardener` sub-agent to fix it:

```
Use the doc-gardener agent to fix the drift in docs/api/endpoints.md
```

`doc-gardener` (`.claude/agents/doc-gardener.md`) reads the router files and rewrites `docs/api/endpoints.md` to match — it never edits Python source.

## Common Mistakes

<!-- Populated as the project evolves -->

- Always regression-test existing functionality when modifying service layer functions — the Stop hook will catch this, but catching it earlier saves iteration cycles.
