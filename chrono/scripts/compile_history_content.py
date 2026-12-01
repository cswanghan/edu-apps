#!/usr/bin/env python3
"""Compile authored bilingual selections and cited historical associations."""

import argparse
from collections import defaultdict, deque
import json
from pathlib import Path
import re
import time
from urllib.parse import urlencode, urlparse
from urllib.request import Request, urlopen

PROJECT = Path(__file__).resolve().parents[1]
CONTENT = PROJECT / "content"
RESOURCES = PROJECT / "Packages/ChronoCore/Sources/ChronoCore/Resources"

EVENT_FIELDS = (
    "key wiki date track place_en place_zh longitude latitude title_en title_zh "
    "references context_en context_zh event_en event_zh consequence_en consequence_zh"
).split()


def rows(path, columns):
    for line_number, row in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not row.strip() or row.startswith("#"):
            continue
        values = [value.strip() for value in row.split("|")]
        if len(values) != len(columns) or not all(values):
            raise ValueError(f"{path.name}:{line_number}: expected {len(columns)} populated fields")
        yield dict(zip(columns, values, strict=True))


def encode(value):
    return json.dumps(value, ensure_ascii=False, indent=2) + "\n"


def text(english, chinese):
    return {"english": english, "chinese": chinese}


def update_ids(titles, existing):
    pending = sorted(set(titles) - existing.keys())
    for start in range(0, len(pending), 30):
        batch = pending[start:start + 30]
        query = urlencode({"action":"query", "format":"json", "formatversion":"2", "redirects":"1",
                           "prop":"pageprops", "ppprop":"wikibase_item|disambiguation", "titles":"|".join(batch)})
        request = Request("https://en.wikipedia.org/w/api.php?" + query, headers={
            "User-Agent": "ChronoHistoryCitationCompiler/1.0 (offline historical exhibit source verification)"
        })
        with urlopen(request, timeout=24) as response:
            result = json.load(response)["query"]
        redirects = {record["from"]: record["to"] for key in ("normalized", "redirects")
                     for record in result.get(key, [])}
        found = {item["title"]: item["pageprops"]["wikibase_item"] for item in result["pages"]
                 if "wikibase_item" in item.get("pageprops", {}) and "disambiguation" not in item["pageprops"]}
        for title in batch:
            target = title
            visited = set()
            while target in redirects and target not in visited:
                visited.add(target)
                target = redirects[target]
            if target in found:
                existing[title] = found[target]
            else:
                print(f"Unresolved historical identifier: {title}")
        time.sleep(0.35)
    (CONTENT / "wikidata_ids.json").write_text(encode(dict(sorted(existing.items()))), encoding="utf-8")


def load_references():
    records = {}
    for item in rows(CONTENT / "references.tsv", ["id", "en", "zh", "url"]):
        key = item["id"]
        url = urlparse(item["url"])
        if key in records or url.scheme != "https" or not url.hostname:
            raise ValueError(f"Invalid or duplicate reference {key}")
        records[key] = dict(id=key, title=text(item["en"], item["zh"]), url=item["url"])
    return records


def compile_events(eras, references, resolve):
    raw = [
        (era, entry)
        for era in eras
        if (path := CONTENT / f"{era['id']}.tsv").exists()
        for entry in rows(path, EVENT_FIELDS)
    ]
    ids_path = CONTENT / "wikidata_ids.json"
    ids = json.loads(ids_path.read_text()) if ids_path.exists() else {}
    if resolve:
        update_ids((entry["wiki"] for _,entry in raw if not re.fullmatch(r"Q\d+", entry["wiki"])), ids)

    baseline = json.loads((CONTENT / "initial_events.json").read_text())
    keys = {entry["id"]: entry for entry in baseline}
    used_ids = set(keys)
    for era, entry in raw:
        item_id = entry["wiki"] if re.fullmatch(r"Q\d+", entry["wiki"]) else ids.get(entry["wiki"])
        if item_id is None:
            raise ValueError(f"Unverified Wikidata item: {entry['wiki']}")
        key = entry["key"]
        if key in keys or item_id in used_ids:
            raise ValueError(f"Duplicate event {key}: {item_id}")
        year = int(entry["date"].removeprefix("~"))
        if not era["startYear"] <= year <= era["endYear"] or year == 0:
            raise ValueError(f"{key}: inappropriate year {year} for {era['id']}")
        source_ids = entry["references"].split(",")
        if not all(source in references for source in source_ids):
            raise ValueError(f"{key}: unrecognized historical references")
        track = {"w":"world", "c":"china"}[entry["track"]]
        event = dict(id=item_id, year=year, track=track, approximate=entry["date"].startswith("~"),
                     longitude=float(entry["longitude"]), latitude=float(entry["latitude"]),
                     referenceIDs=source_ids)
        for field in ("title", "place", "context", "event", "consequence"):
            event[field] = text(entry[f"{field}_en"], entry[f"{field}_zh"])
        keys[key] = event
        used_ids.add(item_id)
    return keys


def compile_connections(events, references):
    edges = json.loads((CONTENT / "initial_connections.json").read_text())
    for row in rows(CONTENT / "connections.tsv", ["from", "to", "relation", "source", "en", "zh"]):
        if row["relation"] not in {"triggers", "enables", "accelerates", "respondsTo"}:
            raise ValueError(f"Unknown causal relation {row['relation']}")
        edges.append(dict(
            fromID=events[row["from"]]["id"], toID=events[row["to"]]["id"],
            relation=row["relation"], sourceURL=references[row["source"]]["url"],
            explanation=text(row["en"], row["zh"])
        ))
    items = {event["id"]: event for event in events.values()}
    pairs = set()
    adjacency = defaultdict(list)
    degree = dict.fromkeys(items, 0)
    for edge in edges:
        start, end = edge["fromID"], edge["toID"]
        pair = (start, end)
        if start == end or pair in pairs or items[start]["year"] > items[end]["year"]:
            raise ValueError(f"Invalid causal connection {pair}")
        pairs.add(pair)
        adjacency[start].append(end)
        degree[end] += 1
    ready = deque(node for node, count in degree.items() if count == 0)
    processed = 0
    while ready:
        node = ready.popleft()
        processed += 1
        for next_node in adjacency[node]:
            degree[next_node] -= 1
            if degree[next_node] == 0:
                ready.append(next_node)
    if processed != len(items):
        raise ValueError("The causal connections contain a cycle")
    return edges



def compile_quizzes(eras, events, edges):
    groups = defaultdict(list)
    connections = {(edge["fromID"], edge["toID"]) for edge in edges}
    ranges = {era["id"]: range(era["startYear"], era["endYear"] + 1) for era in eras}
    fields = "era id kind focus choices correct prompt_en prompt_zh explanation_en explanation_zh".split()
    for row in rows(CONTENT / "quizzes.tsv", fields):
        kind = row["kind"]
        era = row["era"]
        anchor = None if row["focus"] == "-" else events[row["focus"]]
        choices = [events[key] for key in row["choices"].split(",")]
        correct = [events[key] for key in row["correct"].split(",")]
        choice_ids = [event["id"] for event in choices]
        correct_ids = [event["id"] for event in correct]
        if len(set(choice_ids)) != 3 or not set(correct_ids) <= set(choice_ids):
            raise ValueError(f"Invalid quiz options for {row['id']}")
        if any(event["year"] not in ranges[era] for event in choices + ([anchor] if anchor else [])):
            raise ValueError(f"Quiz event outside era for {row['id']}")
        if kind == "order":
            if anchor is not None or sorted(choices, key=lambda event: event["year"]) != correct:
                raise ValueError(f"Invalid timeline answer for {row['id']}")
            if len({event["year"] for event in choices}) != 3:
                raise ValueError(f"Indeterminate chronological order for {row['id']}")
        elif kind == "alignment":
            if not anchor or anchor["track"] != "world" or len(correct) != 1:
                raise ValueError(f"Invalid bridge question {row['id']}")
            if any(event["track"] != "china" for event in choices):
                raise ValueError(f"Alignment choices must use the China track for {row['id']}")
            distances = [abs(event["year"] - anchor["year"]) for event in choices]
            if distances.count(min(distances)) != 1 or choices[distances.index(min(distances))] != correct[0]:
                raise ValueError(f"Misidentified contemporary event for {row['id']}")
        elif kind == "cause":
            if not anchor or len(correct) != 1 or (correct_ids[0], anchor["id"]) not in connections:
                raise ValueError(f"Causality question has no documented answer for {row['id']}")
            if sum((event["id"], anchor["id"]) in connections for event in choices) != 1:
                raise ValueError(f"Causality question has multiple supported answers for {row['id']}")
        else:
            raise ValueError(f"Unknown quiz kind {kind}")
        groups[era].append(dict(
            id=f"{era}-{row['id']}", kind=kind, anchorID=anchor["id"] if anchor else None,
            choices=choice_ids, correct=correct_ids, prompt=text(row["prompt_en"], row["prompt_zh"]),
            explanation=text(row["explanation_en"], row["explanation_zh"])
        ))
    for era in eras:
        if {question["kind"] for question in groups[era["id"]]} != {"alignment", "cause", "order"} or len(groups[era["id"]]) != 3:
            raise ValueError(f"Each era must include exactly one question of each kind: {era['id']}")
    return dict(groups)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--resolve-wikidata", action="store_true", help="Resolve new article titles to Wikidata identifiers.")
    parser.add_argument("--preview", action="store_true", help="Build a local milestone before the catalog meets release counts.")
    args = parser.parse_args()
    eras = json.loads((RESOURCES / "eras_v1.json").read_text())
    references = load_references()
    keys = compile_events(eras, references, args.resolve_wikidata)
    edges = compile_connections(keys, references)
    quizzes = compile_quizzes(eras, keys, edges)
    entries = sorted(keys.values(), key=lambda event: (event["year"], event["id"]))
    if not args.preview and len(entries) < 300:
        raise ValueError(f"Release requires at least 300 events, found {len(entries)}")
    if not args.preview and len(edges) < 100:
        raise ValueError(f"Release requires at least 100 cited connections, found {len(edges)}")
    (RESOURCES / "quizzes_v1.json").write_text(encode(quizzes), encoding="utf-8")
    (RESOURCES / "causal_edges_v1.json").write_text(encode(edges), encoding="utf-8")
    (RESOURCES / "references_v1.json").write_text(encode(list(references.values())), encoding="utf-8")
    (RESOURCES / "events_v1.json").write_text(encode(entries), encoding="utf-8")
    print(f"{len(eras)} eras, {len(entries)} events, {len(edges)} connections, {sum(map(len, quizzes.values()))} questions, {len(references)} source references")


if __name__ == "__main__":
    main()
