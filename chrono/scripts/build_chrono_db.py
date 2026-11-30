#!/usr/bin/env python3
"""Build the bundled FTS5 index from the exact event edition shipped in ChronoCore."""
import json
import math
import os
from pathlib import Path
import re
import sqlite3
import tempfile

ROOT = Path(__file__).resolve().parents[1] / "Packages/ChronoCore/Sources/ChronoCore/Resources"
EVENTS = json.loads((ROOT / "events_v1.json").read_text())
HAN = re.compile(r"[\u3400-\u9fff\U00020000-\U0002fa1f]+")

ids = [event["id"] for event in EVENTS]
assert len(ids) == len(set(ids)) and all(re.fullmatch(r"Q[0-9]+", value) for value in ids)
for event in EVENTS:
    assert -3500 <= event["year"] <= 1991
    assert event["track"] in {"world", "china"}
    assert math.isfinite(event["longitude"]) and -180 <= event["longitude"] <= 180
    assert math.isfinite(event["latitude"]) and -90 <= event["latitude"] <= 90
    assert all(event[field][language].strip() for field in ("title", "place", "context", "event", "consequence")
               for language in ("english", "chinese"))


def row(event):
    body = " ".join(event[field][language] for field in ("context", "event", "consequence")
                    for language in ("english", "chinese"))
    phrase = " ".join([event["title"]["chinese"], event["place"]["chinese"], body])
    terms = []
    for run in HAN.findall(phrase):
        terms.extend(run)
        terms.extend(a + b for a, b in zip(run, run[1:]))
    return (
        event["id"], event["title"]["chinese"], event["title"]["english"],
        event["place"]["chinese"] + " " + event["place"]["english"],
        body, str(event["year"]), " ".join(sorted(set(terms)))
    )


with tempfile.NamedTemporaryFile(prefix="chrono-", suffix=".sqlite", dir=ROOT, delete=False) as handle:
    temporary = Path(handle.name)
try:
    with sqlite3.connect(temporary) as connection:
        connection.execute("""
            CREATE VIRTUAL TABLE events_fts USING fts5(
                event_id, title_zh, title_en, place, body, year_label, chinese_terms,
                tokenize = 'unicode61 remove_diacritics 2'
            )
        """)
        connection.executemany("INSERT INTO events_fts VALUES (?, ?, ?, ?, ?, ?, ?)", map(row, EVENTS))
        assert connection.execute("SELECT COUNT(*) FROM events_fts").fetchone()[0] == len(EVENTS)
        assert connection.execute("PRAGMA quick_check").fetchone() == ("ok",)
    os.chmod(temporary, 0o644)
    os.replace(temporary, ROOT / "chrono.sqlite")
finally:
    temporary.unlink(missing_ok=True)
