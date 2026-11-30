#!/usr/bin/env python3
"""Validate the source JSON files and regenerate their deterministic checksum manifest."""
import hashlib
import json
from pathlib import Path

RESOURCES = Path(__file__).resolve().parents[1] / "Packages/ElementaCore/Sources/ElementaCore/Resources"


def json_resource(name):
    data = (RESOURCES / name).read_bytes()
    return data, json.loads(data)


def entry(name, data, count):
    return {"file": name, "itemCount": count, "sha256": hashlib.sha256(data).hexdigest()}


elements_bytes, elements = json_resource("elements_118.json")
assert [element["atomicNumber"] for element in elements] == list(range(1, 119))
assert len({element["symbol"] for element in elements}) == 118
assert len({(element["row"], element["column"]) for element in elements}) == 118

matrix_bytes, matrix = json_resource("solubility_v1.json")
assert len(matrix["cations"]) == 14 and len(matrix["anions"]) == 11
assert len(matrix["rows"]) == 14 and all(len(row) == 11 for row in matrix["rows"])
assert all(
    cell in {"soluble", "sparinglySoluble", "insoluble", "decomposes", "unknown"}
    for row in matrix["rows"] for cell in row
)

reactions_bytes, reactions = json_resource("reaction_templates_v1.json")
assert len(reactions) >= 60
assert len({reaction["equation"] for reaction in reactions}) == len(reactions)

manifest = {
    "packId": "com.hanwang.elementa.chemistry",
    "version": 1,
    "schemaVersion": 1,
    "licenseSummary": "CIAAW and PubChem objective scientific facts; original classroom exercises and descriptions. See NOTICE.",
    "entries": [
        entry("elements_118.json", elements_bytes, len(elements)),
        entry("solubility_v1.json", matrix_bytes, 14 * 11),
        entry("reaction_templates_v1.json", reactions_bytes, len(reactions)),
    ],
}
(RESOURCES / "content_manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
