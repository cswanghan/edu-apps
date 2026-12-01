#!/usr/bin/env python3
"""Package four DBCLS meshes in USDZ for Anatomia's offline RealityKit viewer."""
import argparse
import csv
import json
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from build_atlas_vectors import ARCHIVE, MeshArchive

MODELS = {"skull": 46565, "heart": 7088, "spine": 13478, "hand": 79181}


def write_mesh(file, identifier, meshes):
    raw = [(point[0], point[2], -point[1]) for vertices, _ in meshes for point in vertices]
    spans = [(min(values), max(values)) for values in zip(*raw)]
    center = [(low + high) / 2 for low, high in spans]
    scale = max(high - low for low, high in spans)
    points = [tuple(round((coordinate - origin) * 1.54 / scale, 6)
                    for coordinate, origin in zip(point, center)) for point in raw]
    file.write('#usda 1.0\n( defaultPrim = "Anatomia"; metersPerUnit = 1; upAxis = "Y" )\n\n'.replace("; ", "\n  "))
    file.write(f'def Xform "Anatomia" {{\n    def Mesh "FMA{identifier}" {{\n')
    file.write('        uniform token subdivisionScheme = "none"\n')
    file.write("        point3f[] points = [")
    file.write(",".join(str(point) for point in points))
    file.write("]\n        int[] faceVertexCounts = [")
    file.write(",".join(str(len(face)) for _, faces in meshes for face in faces))
    file.write("]\n        int[] faceVertexIndices = [")
    shift = 0
    indices = []
    for vertices, faces in meshes:
        indices.extend(str(shift + index) for face in faces for index in face)
        shift += len(vertices)
    file.write(",".join(indices))
    file.write("]\n    }\n}\n")
    return len(points), sum(len(faces) for _, faces in meshes)


def run(source, output):
    archive = MeshArchive(source / ARCHIVE)
    concepts = {f"FMA{id}": set() for id in MODELS.values()}
    with (source / "partof_element_parts.txt").open(encoding="utf-8-sig", newline="") as table:
        for row in csv.DictReader(table, delimiter="\t"):
            if row["concept id"] in concepts:
                concepts[row["concept id"]].add(row["element file id"])
    selection = json.loads(Path(__file__).with_name("selected_structures.json").read_text())
    skull = next(item for item in selection if item["id"] == MODELS["skull"])
    assert set(skull["components"]) <= concepts[f"FMA{MODELS['skull']}"]
    concepts[f"FMA{MODELS['skull']}"] = set(skull["components"])
    output.mkdir(parents=True, exist_ok=True)
    records = []
    for name, identifier in MODELS.items():
        elements = sorted(concepts[f"FMA{identifier}"])
        if not elements:
            raise ValueError(f"No source mesh for {name}")
        meshes = [archive.mesh(element) for element in elements]
        destination = output / f"{name}.usdz"
        with TemporaryDirectory(prefix=f"Anatomia-{name}-") as scratch:
            folder = Path(scratch)
            with (folder / f"{name}.usda").open("w") as file:
                vertices, faces = write_mesh(file, identifier, meshes)
            subprocess.run(["/usr/bin/usdcat", f"{name}.usda", "-o", f"{name}.usdc"], cwd=folder, check=True)
            subprocess.run(["/usr/bin/usdzip", f"{name}.usdz", f"{name}.usdc"], cwd=folder, check=True)
            destination.write_bytes((folder / f"{name}.usdz").read_bytes())
        records.append(dict(model=name, fma=identifier, elements=elements, vertices=vertices,
                            faces=faces, bytes=destination.stat().st_size))
        print(name, vertices, faces, destination.stat().st_size, flush=True)
    assert sum(record["bytes"] for record in records) <= 150 * 1024 * 1024
    (output / "BodyParts3D-models.json").write_text(json.dumps(records, indent=2)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    run(args.source, args.output)
