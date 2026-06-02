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

## Common Mistakes

<!-- Populated as the project evolves -->

- Always regression-test existing functionality when modifying service layer functions — the Stop hook will catch this, but catching it earlier saves iteration cycles.
