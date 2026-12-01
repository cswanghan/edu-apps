#!/usr/bin/env python3
"""Build AtlasGo's offline map from three pinned Natural Earth v5.1.2 GeoJSON layers."""
import argparse
import hashlib
import json
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "Packages/AtlasGoCore/Sources/AtlasGoCore/Resources"
SOURCES = {
    "countries_lakes": "b4c14911c7eec4a5d920b90294de6c16fdb078425b2caa6974a38a0b261f9667",
    "breakaway_disputed_areas": "e91f0f9518b24355ceec6668f4df874d6f39db7d0bc9ec22d9b14429bfb6be01",
    "tiny_countries": "e44d2a67feed7fd0c74b4b2c0342ade1983c038e43e32acc461c82bfa6538009",
}


def read(source, layer):
    filename = f"ne_50m_admin_0_{layer}.geojson"
    payload = (source / filename).read_bytes()
    if hashlib.sha256(payload).hexdigest() != SOURCES[layer]:
        raise ValueError(f"{filename} differs from Natural Earth v5.1.2")
    return json.loads(payload)["features"]


def write(name, payload):
    (OUT / name).write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")


def rounded(coordinates):
    if isinstance(coordinates[0], (int, float)):
        x, y = coordinates[:2]
        if not (-180.00001 <= x <= 180.00001 and -90.00001 <= y <= 90.00001):
            raise ValueError(f"Out-of-range geographic coordinate: {x}, {y}")
        return [round(x, 4), round(y, 4)]
    return [rounded(element) for element in coordinates]


def feature(row, identifier):
    geometry = row["geometry"]
    return {
        "type": "Feature", "id": identifier,
        "geometry": {"type": geometry["type"], "coordinates": rounded(geometry["coordinates"])},
    }


def polygons(row):
    geometry = row["geometry"]
    coordinates = geometry["coordinates"]
    return [coordinates] if geometry["type"] == "Polygon" else coordinates


def rings_at_latitude(polygon, latitude):
    intersections = []
    for ring in polygon:
        for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
            if (y1 > latitude) != (y2 > latitude):
                intersections.append(x1 + (x2 - x1) * (latitude - y1) / (y2 - y1))
    intersections.sort()
    return list(zip(intersections[::2], intersections[1::2]))


def contains(polygons, coordinate):
    x, y = coordinate
    return any(
        left < x < right
        for polygon in polygons
        for left, right in rings_at_latitude(polygon, y)
    )


def representative(country, masks, preferences):
    for coordinate in preferences:
        if contains(country, coordinate) and not contains(masks, coordinate):
            return coordinate

    candidates = []
    for polygon in country:
        minimum = min(point[1] for point in polygon[0])
        maximum = max(point[1] for point in polygon[0])
        for slice_index in range(1, 16):
            y = minimum + (maximum - minimum) * slice_index / 16
            for left, right in rings_at_latitude(polygon, y):
                for fraction in (0.5, 0.25, 0.75):
                    x = left + (right - left) * fraction
                    candidates.append(((right - left) * math.cos(math.radians(y)), [x, y]))
    for _, coordinate in sorted(candidates, reverse=True):
        if not contains(masks, coordinate):
            return coordinate
    raise ValueError("No source-backed location outside disputed areas")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Directory containing the three original Natural Earth GeoJSON files")
    args = parser.parse_args()
    catalog = {row["id"]: row for row in json.loads((OUT / "countries_195.json").read_text())}
    countries, context, locations = {}, {}, []
    tiny = {row["properties"]["ADM0_A3"]: row for row in read(args.source, "tiny_countries")}
    disputed = [
        feature(row, row["properties"]["BRK_A3"])
        for row in read(args.source, "breakaway_disputed_areas")
    ]
    masks = [polygon for f in disputed for polygon in polygons(f)]
    for row in read(args.source, "countries_lakes"):
        props = row["properties"]
        code = props["ISO_A2_EH"]
        if code not in catalog or (props["ISO_A2"] == "-99" and props["TYPE"] == "Dependency"):
            key = props["ADM0_A3"]
            context[key] = feature(row, key)
            continue
        if code in countries:
            raise ValueError(f"Duplicate country geometry: {code}")
        country = feature(row, code)
        countries[code] = country
        marker = tiny.get(props["ADM0_A3"])
        preferences = [[props["LABEL_X"], props["LABEL_Y"]]]
        if capital := catalog[code]["capital"]:
            preferences.append([capital["longitude"], capital["latitude"]])
        if marker:
            preferences.insert(0, marker["geometry"]["coordinates"])
        x, y = representative(polygons(country), masks, preferences)
        locations.append(dict(id=code, longitude=x, latitude=y, isSmall=marker is not None))
    if set(countries) != set(catalog):
        raise ValueError(f"Country catalog and geometry disagree: {set(catalog) ^ set(countries)}")
    for name, values in (
        ("world_50m.json", list(countries.values())),
        ("world_50m_context.json", list(context.values())),
        ("world_50m_disputed.json", disputed),
    ):
        write(name, {"type": "FeatureCollection", "features": sorted(values, key=lambda item: item["id"])})
    write("world_50m_locations.json", sorted(locations, key=lambda item: item["id"]))
    print(f"{len(countries)} country shapes, {len(context)} context shapes, {len(disputed)} disputed masks, and {len(locations)} verified interior locations")


if __name__ == "__main__":
    main()
