# Architecture Overview

## Layered Architecture

The Bookshelf API uses a strict layered architecture where dependencies only flow in one direction:

```
models → database → services → api
```

No layer may import from a layer above it. This makes each layer independently testable and keeps business logic out of HTTP handlers.

## Layers

### Models (`app/models/`)

Defines SQLModel classes that serve as both ORM table definitions and Pydantic schemas. Contains no logic beyond field validation.

### Database (`app/database.py`)

Owns the SQLAlchemy engine and session factory. Exposes a `get_session` dependency for FastAPI to inject into routes. No business logic lives here.

### Services (`app/services/`)

All business logic and database queries live here. Services receive a session via dependency injection and return model instances or raise domain-specific exceptions. Services have no knowledge of HTTP.

### API (`app/routers/`)

FastAPI routers that handle HTTP concerns only: parsing requests, calling services, and serializing responses. Routers never query the database directly.

## Request Lifecycle

```
HTTP Request
    → Router (validates input, calls service)
        → Service (applies logic, queries DB via session)
            → Database (executes query)
        ← Service (returns result or raises exception)
    ← Router (serializes response)
HTTP Response
```

## File Structure

```
app/
├── main.py           # FastAPI app instantiation, router registration
├── database.py       # Engine, session factory, get_session dependency
├── models/           # SQLModel definitions
├── services/         # Business logic
└── routers/          # HTTP route handlers
```
