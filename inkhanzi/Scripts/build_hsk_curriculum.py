#!/usr/bin/env python3
"""Build the packaged GF 0025-2021 levels 1–6 character catalog from the pinned MIT transcription."""

import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import sqlite3


SCRIPT_DIR = Path(__file__).resolve().parent
RESOURCES = SCRIPT_DIR.parent / "Packages/InkHanziCore/Sources/InkHanziCore/Resources"
UPSTREAM_BLOB = "1d4e4f5a9fe2aa169caf2aeb2eff51625b84840f"
STANDARD = "https://www.moe.gov.cn/jyb_xwfb/gzdt_gzdt/s5987/202103/W020210329527301787356.pdf"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="hsk30-chars.csv from the pinned upstream version")
    args = parser.parse_args()

    data = args.source.read_bytes()
    blob = hashlib.sha1(f"blob {len(data)}\0".encode("ascii") + data).hexdigest()
    if blob != UPSTREAM_BLOB:
        raise ValueError(f"Unexpected source revision: {blob}")
    rows = list(csv.DictReader(io.StringIO(data.decode("utf-8"))))
    with sqlite3.connect((RESOURCES / "hanzi_v1.sqlite").as_uri() + "?mode=ro", uri=True) as database:
        available = {row[0] for row in database.execute("SELECT char FROM hanzi")}

    volumes = []
    seen = set()
    for level in range(1, 7):
        characters = [row["Hanzi"] for row in rows if row["Level"] == str(level)]
        if len(characters) != 300 or len(set(characters)) != 300 or seen.intersection(characters):
            raise ValueError(f"Level {level} must contain 300 distinct new characters")
        if missing := set(characters) - available:
            raise ValueError(f"Level {level} has characters without a stroke source: {sorted(missing)}")
        seen.update(characters)
        volumes.append({
            "level": level, "characters": "".join(characters),
            "source": STANDARD, "edition": "GF 0025–2021",
        })
    (RESOURCES / "hsk_gf0025_2021.json").write_text(
        json.dumps(volumes, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"{len(volumes)} levels and {len(seen)} verified stroke entries")


if __name__ == "__main__":
    main()
