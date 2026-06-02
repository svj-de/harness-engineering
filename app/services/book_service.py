from typing import Optional
from sqlmodel import Session, select
from app.models.book import Book, BookCreate, BookUpdate


def get_all(session: Session) -> list[Book]:
    return list(session.exec(select(Book)).all())


def get_by_id(session: Session, book_id: int) -> Optional[Book]:
    return session.get(Book, book_id)


def count(session: Session) -> int:
    return len(list(session.exec(select(Book)).all()))


def create(session: Session, data: BookCreate) -> Book:
    book = Book.model_validate(data)
    session.add(book)
    session.commit()
    session.refresh(book)
    return book


def update(session: Session, book_id: int, data: BookUpdate) -> Optional[Book]:
    book = session.get(Book, book_id)
    if not book:
        return None
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(book, field, value)
    session.add(book)
    session.commit()
    session.refresh(book)
    return book


def delete(session: Session, book_id: int) -> bool:
    book = session.get(Book, book_id)
    if not book:
        return False
    session.delete(book)
    session.commit()
    return True
