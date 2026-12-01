#!/usr/bin/env python3
"""Build original offline orthographic vector anatomy from licensed DBCLS mesh components."""
import argparse
import hashlib
import json
import math
from collections import defaultdict
from functools import lru_cache
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

from PIL import Image, ImageDraw

ARCHIVE = "isa_BP3D_4.0_obj_99.zip"
ARCHIVE_SHA = "ac7d9ab0b3d75b4c75445f0f39e3782f309bbb321d2191f449773107ae504793"
ANGLES = {
    "anterior": (0, 1, 1, -1),
    "posterior": (0, -1, 1, 1),
    "rightLateral": (1, -1, 0, -1),
}
DIRECTIONS = ((1, 0), (0, 1), (-1, 0), (0, -1))


class MeshArchive:
    def __init__(self, source):
        with source.open("rb") as file:
            if hashlib.file_digest(file, "sha256").hexdigest() != ARCHIVE_SHA:
                raise ValueError("Unexpected BodyParts3D archive hash")
        self.package = ZipFile(source)
        self.members = {PurePosixPath(name).stem: name for name in self.package.namelist() if name.endswith(".obj")}

    @lru_cache(maxsize=128)
    def mesh(self, component):
        vertices, faces = [], []
        with self.package.open(self.members[component]) as source:
            for line in source:
                if line.startswith(b"v "):
                    point = tuple(map(float, line.split()[1:4]))
                    if len(point) != 3 or not all(math.isfinite(axis) for axis in point):
                        raise ValueError(f"Invalid source vertex {component}")
                    vertices.append(point)
                elif line.startswith(b"f "):
                    face = [int(token.split(b"/")[0]) for token in line.split()[1:]]
                    indices = tuple(i - 1 if i > 0 else len(vertices) + i for i in face)
                    if len(indices) < 3 or not all(0 <= i < len(vertices) for i in indices):
                        raise ValueError(f"Invalid mesh face {component}")
                    faces.append(indices)
        if not vertices or not faces:
            raise ValueError(f"Incomplete source asset {component}")
        return vertices, faces


def boundaries(image):
    width, height = image.size
    pixels = image.tobytes()
    edges = defaultdict(set)
    for y in range(1, height - 1):
        for x in range(1, width - 1):
            pos = y * width + x
            if not pixels[pos]:
                continue
            if not pixels[pos - width]:
                edges[x, y].add((x + 1, y))
            if not pixels[pos + 1]:
                edges[x + 1, y].add((x + 1, y + 1))
            if not pixels[pos + width]:
                edges[x + 1, y + 1].add((x, y + 1))
            if not pixels[pos - 1]:
                edges[x, y + 1].add((x, y))
    while edges:
        first = next(iter(edges))
        previous, here = first, min(edges[first])
        loop = [first]
        while True:
            edges[previous].remove(here)
            if not edges[previous]:
                del edges[previous]
            if here == first:
                break
            loop.append(here)
            options = edges[here]
            if len(options) == 1:
                following = next(iter(options))
            else:
                axis = DIRECTIONS.index((here[0] - previous[0], here[1] - previous[1]))
                following = next(
                    (here[0] + DIRECTIONS[i % 4][0], here[1] + DIRECTIONS[i % 4][1])
                    for i in (axis + 1, axis, axis - 1, axis + 2)
                    if (here[0] + DIRECTIONS[i % 4][0], here[1] + DIRECTIONS[i % 4][1]) in options
                )
            previous, here = here, following
        if len(loop) >= 4:
            yield loop


def segment_distance(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    size = dx * dx + dy * dy
    take = min(1, max(0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / size)) if size else 0
    return math.hypot(p[0] - a[0] - take * dx, p[1] - a[1] - take * dy)


def simplify(points, tolerance):
    if len(points) < 3:
        return points
    maximum, index = max((segment_distance(p, points[0], points[-1]), i) for i, p in enumerate(points[1:-1], 1))
    if maximum <= tolerance:
        return [points[0], points[-1]]
    return simplify(points[:index + 1], tolerance)[:-1] + simplify(points[index:], tolerance)


def in_ring(point, ring):
    inside = False
    x, y = point
    ax, ay = ring[-1]
    for bx, by in ring:
        if (ay > y) != (by > y) and x < ax + (bx - ax) * (y - ay) / (by - ay):
            inside = not inside
        ax, ay = bx, by
    return inside


def select_anchor(image, rings):
    width, height = image.size
    pixels = image.tobytes()
    centers = []
    for y in range(1, height - 1):
        row = pixels[y * width:(y + 1) * width]
        x = 1
        while x < width - 1:
            if not row[x]:
                x += 1
                continue
            end = row.find(b"\0", x)
            run_width = end - x
            point = (x + run_width / 2, y + 0.5)
            score = run_width - abs(y - height / 2) * 0.45
            centers.append((score, point))
            x = end + 1
    for _, point in sorted(centers, reverse=True):
        if sum(in_ring(point, ring) for ring in rings) % 2 == 1:
            return point
    raise ValueError("Source mesh could not produce a clickable outline")


def outline(archive, elements, projection, context=False):
    x_axis, x_sign, depth_axis, depth_sign = ANGLES[projection]
    meshes = [archive.mesh(name) for name in elements]
    projected = [[(x_sign * p[x_axis], -p[2]) for p in vertices] for vertices, _ in meshes]
    low_x, low_y = (min(p[i] for group in projected for p in group) for i in range(2))
    high_x, high_y = (max(p[i] for group in projected for p in group) for i in range(2))
    largest = max(high_x - low_x, high_y - low_y)
    if largest <= 0:
        raise ValueError("Planar projection has no extent")
    scale = (480 if context else 220) / largest
    width, height = (int(math.ceil(a * scale)) + 6 for a in (high_x - low_x, high_y - low_y))
    image = Image.new("L", (width, height))
    canvas = ImageDraw.Draw(image)
    for (_, faces), vertices in zip(meshes, projected):
        points = [((x - low_x) * scale + 3, (y - low_y) * scale + 3) for x, y in vertices]
        for face in faces:
            canvas.polygon([points[i] for i in face], fill=255)
    rings = []
    for boundary in boundaries(image):
        contour = simplify(boundary + boundary[:1], 0.75)[:-1]
        if len(contour) < 3:
            contour = boundary
        rings.append(contour)

    def point(pair):
        x, y = pair
        return [round((x - 3) / scale + low_x, 3), round((y - 3) / scale + low_y, 3)]

    anchor = point(select_anchor(image, rings))
    result = [[point(value) for value in ring] for ring in rings]
    points = [value for ring in result for value in ring]
    min_x, min_y = (min(p[i] for p in points) for i in range(2))
    max_x, max_y = (max(p[i] for p in points) for i in range(2))
    n = sum(len(vertices) for vertices, _ in meshes)
    depth = depth_sign * sum(p[depth_axis] for vertices, _ in meshes for p in vertices) / n
    return {
        "bounds": dict(minX=min_x, minY=min_y, width=round(max_x-min_x, 3), height=round(max_y-min_y, 3)),
        "anchor": anchor, "depth": round(depth, 3), "rings": result,
    }


def build(source, selections, output):
    archive = MeshArchive(source / ARCHIVE)
    selection = json.loads(selections.read_text())
    ids = {row["id"] for row in selection}
    names = {row["english"].casefold() for row in selection}
    components = {tuple(row["components"]) for row in selection}
    if len(ids) != len(selection) or len(names) != len(selection) or len(components) != len(selection):
        raise ValueError("A structure repeats an identifier, name or set of source model components")
    vectors = {}
    skin = {}
    for angle in ANGLES:
        skin[angle] = outline(archive, ["FJ2810"], angle, context=True)
        vectors[angle] = {}
        for row in selection:
            vectors[angle][str(row["id"])] = outline(archive, row["components"], angle)
        print(angle, len(vectors[angle]), flush=True)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(dict(structures=selection, outlines=vectors, skin=skin), ensure_ascii=False, separators=(",", ":")) + "\n")
    print(output, output.stat().st_size, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("selections", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.source, args.selections, args.output)
