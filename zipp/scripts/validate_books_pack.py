#!/usr/bin/env python3
"""Validate the bundled reading library and its provenance with no network access."""

import json
import re
from collections import Counter

from build_books_pack import LIBRARY, MANIFEST, digest


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate():
    library = LIBRARY.read_text(encoding="utf-8")
    books = json.loads(library)
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    require(digest(library) == manifest["librarySHA256"], "Library checksum does not match provenance.")
    require(len(books) == 20 and len({book["id"] for book in books}) == 20, "Expected 20 unique books.")
    require(Counter(book["language"] for book in books) == {"chinese": 10, "english": 10},
            "Expected 10 Chinese and 10 English books.")
    require(Counter(book["language"] for book in books if book["isFreeTier"]) == {"chinese": 1, "english": 2},
            "Expected one free Chinese and two free English books.")

    chapter_ids = set()
    question_count = 0
    for book, source in zip(books, manifest["books"], strict=True):
        key = book["id"]
        require((key, book["title"], book["author"]) == (source["id"], source["title"], source["author"]),
                f"{key}: book provenance differs.")
        require(source["catalog"].endswith(f"/{source['gutenbergEdition']}") and source["edition"],
                f"{key}: missing source edition.")
        require(source["authorDeathYear"] <= 1975, f"{key}: author death falls inside review threshold.")
        if source["translator"]:
            require(source["translator"]["deathYear"] <= 1975, f"{key}: translator death falls inside review threshold.")
        require(3 <= len(book["chapters"]) <= 5, f"{key}: expected three to five chapters.")

        for chapter, proof in zip(book["chapters"], source["chapters"], strict=True):
            chapter_key = chapter["id"]
            require(chapter_key not in chapter_ids, f"{chapter_key}: duplicate chapter ID.")
            chapter_ids.add(chapter_key)
            require(chapter_key == proof["id"] and digest(chapter["text"]) == proof["textSHA256"],
                    f"{chapter_key}: chapter provenance differs.")
            require(len(chapter["text"]) >= 150 and not re.search(r"[\ue000-\uf8ff\ufffd]|\bIllustration:|GUTENBERG", chapter["text"]),
                    f"{chapter_key}: passage is too short or contains source boilerplate.")
            quiz = chapter["questions"]
            require(len(quiz) == 3 and len({question["prompt"] for question in quiz}) == 3,
                    f"{chapter_key}: expected three distinct questions.")
            for question in quiz:
                require(question["prompt"].strip() and len(question["answers"]) == 4,
                        f"{chapter_key}: missing prompt or choices.")
                require(len({answer.strip().casefold() for answer in question["answers"] if answer.strip()}) == 4,
                        f"{chapter_key}: expected four distinct, nonempty choices.")
                require(type(question["correctIndex"]) is int and 0 <= question["correctIndex"] < 4,
                        f"{chapter_key}: incorrect answer index.")
                question_count += 1

    require(60 <= len(chapter_ids) <= 80, "Expected 60 to 80 total chapters.")
    print(f"{len(books)} books · {len(chapter_ids)} chapters · {question_count} questions")


if __name__ == "__main__":
    validate()
