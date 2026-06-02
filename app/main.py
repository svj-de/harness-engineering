from contextlib import asynccontextmanager
from fastapi import FastAPI
from app.database import create_db_and_tables
from app.routers import books


@asynccontextmanager
async def lifespan(app: FastAPI):
    create_db_and_tables()
    yield


app = FastAPI(title="Bookshelf API", lifespan=lifespan)

app.include_router(books.router)


@app.get("/health")
def health():
    return {"status": "ok"}
