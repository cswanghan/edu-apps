#!/usr/bin/env python3
"""Build the bundled read-only event catalog and its bilingual FTS5 index."""
import hashlib
import json
import math
import os
from pathlib import Path
import re
import sqlite3
import tempfile

ROOT = Path(__file__).resolve().parents[1] / "Packages/ChronoCore/Sources/ChronoCore/Resources"
def read(resource):
    return json.loads((ROOT / resource).read_text(encoding="utf-8"))


EVENTS = read("events_v1.json")
ERAS = read("eras_v1.json")
EDGES = read("causal_edges_v1.json")
QUIZZES = read("quizzes_v1.json")
REFERENCES = read("references_v1.json")
TERRITORIES = read("territories_v1.json")["snapshots"]
HAN = re.compile(r"[\u3400-\u9fff\U00020000-\U0002fa1f]+")

assert (len(ERAS), len(EVENTS), len(EDGES), sum(map(len, QUIZZES.values()))) == (12, 300, 100, 36)
assert len(TERRITORIES) == 24
assert sum(era["isFreeTier"] for era in ERAS) == 2
assert ERAS[0]["startYear"] == -3500 and ERAS[-1]["endYear"] == 1991
assert all(past["endYear"] + 1 == next_era["startYear"] for past, next_era in zip(ERAS, ERAS[1:]))
ids = [event["id"] for event in EVENTS]
reference_ids = {source["id"] for source in REFERENCES}
assert len(ids) == len(set(ids)) and all(re.fullmatch(r"Q[0-9]+", value) for value in ids)
for event in EVENTS:
    assert -3500 <= event["year"] <= 1991
    assert event["track"] in {"world", "china"}
    assert math.isfinite(event["longitude"]) and -180 <= event["longitude"] <= 180
    assert math.isfinite(event["latitude"]) and -90 <= event["latitude"] <= 90
    assert event["referenceIDs"] and set(event["referenceIDs"]) <= reference_ids
    assert all(event[field][language].strip() for field in ("title", "place", "context", "event", "consequence")
               for language in ("english", "chinese"))
for era in ERAS:
    tracks = {event["track"] for event in EVENTS if era["startYear"] <= event["year"] <= era["endYear"]}
    assert tracks == {"world", "china"}


def payload(record):
    return json.dumps(record, ensure_ascii=False, separators=(",", ":"))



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
        connection.executescript("""
            PRAGMA foreign_keys = ON;
            PRAGMA user_version = 1;
            CREATE TABLE eras(id TEXT PRIMARY KEY NOT NULL, start_year INTEGER NOT NULL,
                end_year INTEGER NOT NULL, free_tier INTEGER NOT NULL CHECK(free_tier IN (0,1)),
                document TEXT NOT NULL);
            CREATE TABLE events(id TEXT PRIMARY KEY NOT NULL, era_id TEXT NOT NULL REFERENCES eras,
                year INTEGER NOT NULL, track TEXT NOT NULL CHECK(track IN ('world','china')), document TEXT NOT NULL);
            CREATE TABLE history_references(id TEXT PRIMARY KEY NOT NULL, url TEXT NOT NULL, document TEXT NOT NULL);
            CREATE TABLE event_references(event_id TEXT NOT NULL REFERENCES events,
                reference_id TEXT NOT NULL REFERENCES history_references, PRIMARY KEY(event_id, reference_id));
            CREATE TABLE causal_connections(from_id TEXT NOT NULL REFERENCES events,
                to_id TEXT NOT NULL REFERENCES events, document TEXT NOT NULL, PRIMARY KEY(from_id, to_id));
            CREATE TABLE era_quizzes(id TEXT PRIMARY KEY NOT NULL, era_id TEXT NOT NULL REFERENCES eras,
                kind TEXT NOT NULL CHECK(kind IN ('alignment','cause','order')), document TEXT NOT NULL);
            CREATE INDEX events_by_era_year ON events(era_id, year);
            CREATE VIRTUAL TABLE events_fts USING fts5(
                event_id, title_zh, title_en, place, body, year_label, chinese_terms,
                tokenize = 'unicode61 remove_diacritics 2'
            )
        """)
        connection.executemany("INSERT INTO eras VALUES (?, ?, ?, ?, ?)", (
            (era["id"], era["startYear"], era["endYear"], era["isFreeTier"], payload(era)) for era in ERAS
        ))
        connection.executemany("INSERT INTO events VALUES (?, ?, ?, ?, ?)", (
            (event["id"], next(era["id"] for era in ERAS if era["startYear"] <= event["year"] <= era["endYear"]),
             event["year"], event["track"], payload(event)) for event in EVENTS
        ))
        connection.executemany("INSERT INTO history_references VALUES (?, ?, ?)", (
            (source["id"], source["url"], payload(source)) for source in REFERENCES
        ))
        connection.executemany("INSERT INTO event_references VALUES (?, ?)", (
            (event["id"], source) for event in EVENTS for source in event["referenceIDs"]
        ))
        connection.executemany("INSERT INTO causal_connections VALUES (?, ?, ?)", (
            (edge["fromID"], edge["toID"], payload(edge)) for edge in EDGES
        ))
        connection.executemany("INSERT INTO era_quizzes VALUES (?, ?, ?, ?)", (
            (quiz["id"], era, quiz["kind"], payload(quiz)) for era, quizzes in QUIZZES.items() for quiz in quizzes
        ))
        assert not connection.execute("PRAGMA foreign_key_check").fetchall()
        connection.executemany("INSERT INTO events_fts VALUES (?, ?, ?, ?, ?, ?, ?)", map(row, EVENTS))
        assert connection.execute("SELECT COUNT(*) FROM events_fts").fetchone()[0] == len(EVENTS)
        assert connection.execute("PRAGMA quick_check").fetchone() == ("ok",)
    os.chmod(temporary, 0o644)
    os.replace(temporary, ROOT / "chrono.sqlite")
    files = ("eras_v1.json", "events_v1.json", "causal_edges_v1.json", "quizzes_v1.json",
             "references_v1.json", "territories_v1.json", "chrono.sqlite")
    manifest = {
        "edition": "1.0.0",
        "counts": {"eras": len(ERAS), "freeEras": sum(era["isFreeTier"] for era in ERAS),
                   "events": len(EVENTS), "connections": len(EDGES),
                   "questions": sum(map(len, QUIZZES.values())), "references": len(REFERENCES),
                   "territorySnapshots": len(TERRITORIES)},
        "sha256": {file: hashlib.sha256((ROOT / file).read_bytes()).hexdigest() for file in files}
    }
    (ROOT / "chrono_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(manifest["counts"]))
finally:
    temporary.unlink(missing_ok=True)
