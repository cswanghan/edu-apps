#!/usr/bin/env python3
"""Compile the pinned Arphic-licensed stroke source into an offline read-only index."""

import argparse
import hashlib
import json
import math
from pathlib import Path, PurePosixPath
import sqlite3
import subprocess
import tarfile
import tempfile
import unicodedata
import zlib

VERSION = "2.0.1"
EXPECTED_SHA256 = "72baf3d82b114e60d6e40ea05f24d2262a05cd39d544e2f322ba2fceb7beff15"
SOURCE = f"https://registry.npmjs.org/hanzi-writer-data/-/hanzi-writer-data-{VERSION}.tgz"
DEFAULT_OUTPUT = (
    Path(__file__).resolve().parents[1]
    / "Packages/InkHanziCore/Sources/InkHanziCore/Resources"
)
NOTICE = (
    "InkHanzi format conversion, 2026-11-30: individual stroke JSON payloads "
    "from Hanzi Writer Data 2.0.1 were packaged in a searchable SQLite database "
    "and DEFLATE-compressed without altering stroke shapes. Default pinyin "
    "is provided by Apple's Mandarin transliterator. Stroke data remains under "
    "the Arphic Public License. See accompanying ARPHICPL.TXT."
)
TRANSLITERATOR = r"""
import Foundation
while let glyph = readLine() {
    let candidate = glyph.applyingTransform(.mandarinToLatin, reverse: false) ?? ""
    let pronunciation = candidate == glyph ? "" : candidate.trimmingCharacters(in: .whitespacesAndNewlines)
    print(glyph + "\t" + pronunciation)
}
"""


def parse_character_archive(path):
    items = {}
    with tarfile.open(path, "r:gz") as archive:
        license_data = archive.extractfile("package/ARPHICPL.TXT").read()
        for entry in archive:
            filename = PurePosixPath(entry.name)
            glyph = filename.stem
            if not entry.isfile() or filename.parent != PurePosixPath("package"):
                continue
            if filename.suffix != ".json" or len(glyph) != 1 or not glyph.isalpha():
                continue
            raw = archive.extractfile(entry).read()
            item = json.loads(raw)
            strokes, medians = item["strokes"], item["medians"]
            assert 0 < len(strokes) == len(medians) <= 64, glyph
            assert all(isinstance(stroke, str) and stroke.startswith("M ") for stroke in strokes), glyph
            assert all(
                len(median) >= 2 and all(
                    len(point) == 2 and all(isinstance(coordinate, (int, float)) and math.isfinite(coordinate) for coordinate in point)
                    for point in median
                )
                for median in medians
            ), glyph
            assert glyph not in items, glyph
            items[glyph] = (len(strokes), raw)
    return items, license_data


def pronunciations(glyphs):
    with tempfile.TemporaryDirectory() as directory:
        script = Path(directory) / "pronunciations.swift"
        script.write_text(TRANSLITERATOR)
        result = subprocess.run(
            ["swift", str(script)],
            input="\n".join(glyphs) + "\n",
            text=True,
            capture_output=True,
            check=True,
        )
    pinyin = dict(line.split("\t", 1) for line in result.stdout.splitlines())
    assert set(pinyin) == set(glyphs)
    return pinyin


def ascii_pinyin(pinyin):
    normalized = unicodedata.normalize("NFD", pinyin.lower().replace("ü", "v"))
    return "".join(character for character in normalized if not unicodedata.combining(character))


def compressed(raw):
    encoder = zlib.compressobj(level=9, wbits=-15)
    return encoder.compress(raw) + encoder.flush()


def build(source_archive, output):
    source = source_archive.read_bytes()
    if hashlib.sha256(source).hexdigest() != EXPECTED_SHA256:
        raise ValueError(f"Expected the pinned hanzi-writer-data {VERSION} archive")
    records, license_data = parse_character_archive(source_archive)
    if len(records) < 9000:
        raise ValueError(f"Only {len(records)} usable characters")
    glyphs = sorted(records)
    pinyin = pronunciations(glyphs)

    output.mkdir(parents=True, exist_ok=True)
    database = output / "hanzi_v1.sqlite"
    with tempfile.TemporaryDirectory(dir=output) as work:
        staged = Path(work) / database.name
        with sqlite3.connect(staged) as db:
            db.executescript("""
            PRAGMA page_size=8192;
            PRAGMA user_version=1;
            CREATE TABLE metadata (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
            CREATE TABLE hanzi (
                char TEXT NOT NULL PRIMARY KEY,
                unicode INTEGER NOT NULL,
                pinyin TEXT NOT NULL,
                pinyin_ascii TEXT NOT NULL COLLATE NOCASE,
                stroke_count INTEGER NOT NULL,
                source_length INTEGER NOT NULL,
                strokes_blob BLOB NOT NULL
            );
            CREATE INDEX idx_hanzi_pinyin ON hanzi(pinyin_ascii, unicode);
            """)
            db.executemany(
                "INSERT INTO metadata VALUES (?, ?)",
                [("notice", NOTICE), ("source_sha256", EXPECTED_SHA256), ("source", SOURCE),
                 ("license", license_data.decode("utf-8"))]
            )
            rows = []
            for glyph in glyphs:
                count, raw = records[glyph]
                rows.append((glyph, ord(glyph), pinyin[glyph], ascii_pinyin(pinyin[glyph]), count, len(raw), compressed(raw)))
            db.executemany("INSERT INTO hanzi VALUES (?, ?, ?, ?, ?, ?, ?)", rows)
            db.commit()
            assert db.execute("PRAGMA integrity_check").fetchone() == ("ok",)
            assert db.execute("SELECT COUNT(*) FROM hanzi").fetchone() == (len(glyphs),)
            db.execute("VACUUM")
        staged.replace(database)

    manifest = {
        "packId": "inkhanzi.hanzi-writer-data",
        "version": VERSION,
        "schemaVersion": 1,
        "itemCount": len(glyphs),
        "sizeBytes": database.stat().st_size,
        "sha256": hashlib.sha256(database.read_bytes()).hexdigest(),
        "source": SOURCE,
        "sourceSHA256": EXPECTED_SHA256,
        "licenseSummary": NOTICE,
    }
    (output / "content_manifest.json").write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    (output / "ARPHICPL.TXT").write_bytes(license_data)
    print(f"{manifest['itemCount']} records, {manifest['sizeBytes']} bytes, SHA-256 {manifest['sha256']}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help=f"Copy of hanzi-writer-data {VERSION} npm tarball")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    arguments = parser.parse_args()
    build(arguments.archive, arguments.output)
