from typing import Optional
from sqlmodel import SQLModel, Field


class BookBase(SQLModel):
    title: str
    author: str
    year: int
    isbn: str


class Book(BookBase, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)


class BookCreate(BookBase):
    pass


class BookUpdate(SQLModel):
    title: Optional[str] = None
    author: Optional[str] = None
    year: Optional[int] = None
    isbn: Optional[str] = None
