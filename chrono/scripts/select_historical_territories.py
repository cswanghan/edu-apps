#!/usr/bin/env python3
"""Select dated CC0 OpenHistoricalMap outlines from the Record Atlas extract."""
import argparse
import hashlib
import json
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]
SOURCE = "https://recordatlas.org/history-ground.json"
LICENSE = "https://recordatlas.org/data/?lang=en"
RESOURCE = PROJECT / "Packages/ChronoCore/Sources/ChronoCore/Resources/territories_v1.json"

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("extract", type=Path, help="Local copy of " + SOURCE)
args = parser.parse_args()
data = args.extract.read_bytes()
shapes = json.loads(data)["shapes"]

selected = []
for row in (PROJECT / "content/territories.tsv").read_text(encoding="utf-8").splitlines():
    if not row or row.startswith("#"):
        continue
    name, sample_date, chinese = row.split("|")
    year = int(sample_date)
    matching = [
        shape for shape in shapes if shape["n"] == name and shape["s"] <= year < (shape["e"] or 9999)
    ]
    if len(matching) != 1:
        raise ValueError(f"Expected a unique snapshot for {name}, {year}; found {len(matching)}")
    shape, = matching
    rings = shape["p"]
    assert rings and all(len(set(map(tuple, ring))) >= 3 for ring in rings)
    assert all(-180 <= lon <= 180 and -90 <= lat <= 90 for ring in rings for lon, lat in ring)
    assert all(abs(a[0] - b[0]) <= 180 for ring in rings for a, b in zip(ring, ring[1:] + ring[:1]))
    selected.append({
        "id": f"{shape['q'] or name.lower().replace(' ', '-')}-{year}",
        "startYear": shape["s"],
        "exclusiveEndYear": min(shape["e"] or 1992, 1992),
        "name": {"english": name, "chinese": chinese},
        "wikidataID": shape["q"],
        "referenceYear": year,
        "rings": rings
    })
assert len(selected) == 24
edition = {"dataURL": SOURCE, "licenseURL": LICENSE, "extractSHA256": hashlib.sha256(data).hexdigest(),
           "snapshots": selected}
RESOURCE.write_text(json.dumps(edition, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
print(f"Selected {len(selected)} CC0 historical outlines, {sum(len(record['rings']) for record in selected)} rings.")
