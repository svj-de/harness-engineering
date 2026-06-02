import pytest
from fastapi.testclient import TestClient
from sqlmodel import SQLModel, Session, create_engine
from sqlmodel.pool import StaticPool
from app.main import app
from app.database import get_session


@pytest.fixture(name="session")
def session_fixture():
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    SQLModel.metadata.create_all(engine)
    with Session(engine) as session:
        yield session


@pytest.fixture(name="client")
def client_fixture(session: Session):
    def override():
        return session

    app.dependency_overrides[get_session] = override
    yield TestClient(app)
    app.dependency_overrides.clear()


def test_list_books_returns_empty_list(client: TestClient):
    response = client.get("/books/")
    assert response.status_code == 200
    assert response.json() == []


def test_create_book_returns_201_with_id(client: TestClient):
    payload = {"title": "The Pragmatic Programmer", "author": "Hunt & Thomas", "year": 1999, "isbn": "978-0201616224"}
    response = client.post("/books/", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["title"] == payload["title"]
    assert data["author"] == payload["author"]
    assert data["id"] is not None


def test_get_book_returns_correct_record(client: TestClient):
    created = client.post("/books/", json={"title": "Clean Code", "author": "Robert C. Martin", "year": 2008, "isbn": "978-0132350884"}).json()
    response = client.get(f"/books/{created['id']}")
    assert response.status_code == 200
    assert response.json()["title"] == "Clean Code"


def test_get_book_not_found_returns_404(client: TestClient):
    response = client.get("/books/9999")
    assert response.status_code == 404
    assert response.json()["detail"] == "Book not found"


def test_update_book_patches_fields(client: TestClient):
    created = client.post("/books/", json={"title": "Old Title", "author": "Author", "year": 2000, "isbn": "000-0000000000"}).json()
    response = client.put(f"/books/{created['id']}", json={"title": "New Title"})
    assert response.status_code == 200
    data = response.json()
    assert data["title"] == "New Title"
    assert data["author"] == "Author"  # unchanged


def test_delete_book_removes_record(client: TestClient):
    created = client.post("/books/", json={"title": "Deletable", "author": "Author", "year": 2021, "isbn": "111-1111111111"}).json()
    assert client.delete(f"/books/{created['id']}").status_code == 204
    assert client.get(f"/books/{created['id']}").status_code == 404


def test_delete_book_not_found_returns_404(client: TestClient):
    response = client.delete("/books/9999")
    assert response.status_code == 404


def test_count_returns_zero_when_empty(client: TestClient):
    response = client.get("/books/count")
    assert response.status_code == 200
    assert response.json() == 0


def test_count_reflects_created_books(client: TestClient):
    client.post("/books/", json={"title": "Book One", "author": "Author A", "year": 2001, "isbn": "111-0000000001"})
    client.post("/books/", json={"title": "Book Two", "author": "Author B", "year": 2002, "isbn": "111-0000000002"})
    response = client.get("/books/count")
    assert response.status_code == 200
    assert response.json() == 2
