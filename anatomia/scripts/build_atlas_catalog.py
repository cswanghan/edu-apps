#!/usr/bin/env python3
"""Select independent BodyParts3D geometries with individually sourced TA2 terms."""
import argparse
import csv
import json
import re
import subprocess
import xml.etree.ElementTree as ET
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

CHAPTER_SYSTEM = {
    2: "skeletal", 3: "skeletal", 4: "muscular", 5: "digestive", 6: "respiratory",
    8: "urinary", 11: "endocrine", 12: "circulatory", 14: "nervous",
}

LATERALITY = re.compile(r"^(left|right) ", re.IGNORECASE)


def normalized(text):
    words = unicodedata.normalize("NFKD", text.casefold()).encode("ascii", "ignore").decode()
    return " ".join(re.findall(r"[a-z0-9]+", words))


def read_ta2(folder):
    result = []
    for part in range(2, 6):
        xml = folder / f"TA2-Part-{part}.xml"
        if not xml.is_file():
            subprocess.run(["pdftotext", "-bbox-layout", str(folder / f"TA2-Part-{part}.pdf"), str(xml)], check=True)
        chapter = None
        columns = None
        for page in ET.parse(xml).findall(".//{*}page"):
            lines = []
            for line in page.findall(".//{*}line"):
                words = [(word.text or "", float(word.get("xMin")), float(word.get("yMin")))
                         for word in line.findall("{*}word")]
                if words:
                    lines.append(words)
            grouped = defaultdict(list)
            for line in lines:
                for word, x, y in line:
                    grouped[round(y, 1)].append((x, word))
            header = None
            for y, words in sorted(grouped.items()):
                tokens = [word for _, word in sorted(words)]
                if tokens == ["Latin", "term", "Latin", "synonym", "UK", "English", "US", "English", "English", "synonym", "Other"]:
                    by_x = sorted(words)
                    header = y, [by_x[index][0] - 1.5 for index in (0, 2, 4, 6, 8, 10)]
                    break
            if header is not None:
                start_y, columns = header
            else:
                start_y = 57
            if columns is None:
                continue
            title = " ".join(
                " ".join(word for _, word in sorted(words))
                for y, words in sorted(grouped.items()) if y < start_y - 4
            )
            if found := re.search(r"Chapter\s+(\d+)\s*:", title, flags=re.IGNORECASE):
                chapter = int(found.group(1))
            if chapter not in CHAPTER_SYSTEM:
                continue

            numbers = sorted((y, int(word)) for y, words in grouped.items() for x, word in words
                             if start_y < y < float(page.get("height")) - 44 and x < columns[0] - 8 and re.fullmatch(r"\d{3,4}", word))
            for index, (y, code) in enumerate(numbers):
                next_y = numbers[index + 1][0] if index + 1 < len(numbers) else float(page.get("height")) - 44
                cells = [[] for _ in range(5)]
                for line_y, words in sorted(grouped.items()):
                    if y - 1.4 <= line_y < next_y - 1.4:
                        for x, word in sorted(words):
                            for column in range(5):
                                if columns[column] <= x < columns[column + 1]:
                                    cells[column].append(word)
                                    break
                latin, _, united_kingdom, united_states, aliases = map(" ".join, cells)
                if latin and united_states:
                    result.append(dict(
                        ta2=code, latin=latin, system=CHAPTER_SYSTEM[chapter], english=united_states,
                        aliases=[united_kingdom, united_states, *re.split(r";\s*", aliases)],
                    ))
    for row in result:
        row["latin"] = re.sub(r"\s+TA2, Part \d+.*$", "", row["latin"])
        row["english"] = re.sub(r"\s+TA2, Part \d+.*$", "", row["english"])
        row["aliases"] = [re.sub(r"\s+TA2, Part \d+.*$", "", alias) for alias in row["aliases"]]
    return result


def read_parts(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream, delimiter="\t"))


def name_keys(label, system):
    key = normalized(label)
    if not key:
        return set()
    result = {key}
    if system == "muscular":
        result.add(re.sub(r"^muscle | muscle$", "", key))
    return result


def read_aliases(folder):
    by_fma = defaultdict(dict)
    for source in sorted((folder / "wikidata").glob("*.json")):
        for row in json.loads(source.read_text())["results"]["bindings"]:
            item = row["item"]["value"].rsplit("/", 1)[-1]
            record = by_fma[int(row["id"]["value"])].setdefault(item, {"ta2": set(), "labels": {}})
            if found := row.get("ta2"):
                token = found["value"]
                if token.isdecimal():
                    record["ta2"].add(int(token))
            if found := row.get("zh"):
                record["labels"][found["xml:lang"]] = found["value"]
    return by_fma


def matches(folder):
    terms = read_ta2(folder)
    by_name = defaultdict(dict)
    by_number = {term["ta2"]: term for term in terms}
    for row in terms:
        for label in row["aliases"]:
            for key in name_keys(label, row["system"]):
                by_name[key][row["ta2"]] = row
    parts = []
    named_large_models = {"heart", "left lung", "right lung", "liver", "brain", "skull"}
    for tree in ("partof", "isa"):
        elements_by_concept = defaultdict(set)
        for row in read_parts(folder / f"{tree}_element_parts.txt"):
            elements_by_concept[row["concept id"]].add(row["element file id"])
        for row in read_parts(folder / f"{tree}_parts_list_e.txt"):
            label = row["en"].strip()
            elements = sorted(elements_by_concept[row["concept id"]])
            if elements and (len(elements) <= 32 or label in named_large_models):
                parts.append((row["concept id"], label, elements, tree))

    aliases = read_aliases(folder)
    candidates = []
    for concept, label, elements, tree in parts:
        if not re.fullmatch(r"FMA\d+", concept):
            continue
        identifier = int(concept[3:])
        wikidata = aliases[identifier]
        crossrefs = {number for item in wikidata.values() for number in item["ta2"] if number in by_number}
        name = normalized(label)
        exact = by_name[name]
        base = normalized(LATERALITY.sub("", label))
        paired = by_name[base] if base != name else {}
        muscular = {term["ta2"]: term for term in by_name[re.sub(r"^muscle | muscle$", "", base)].values()
                    if term["system"] == "muscular"}
        mapping = "exact"
        if identifier == 19667:
            # FIPAT lists both the generic term and terms in the genital chapters.
            # The DBCLS urinary structure uses the generic urinary entry.
            term = by_number[3425]
        elif len(exact) == 1:
            term = list(exact.values())[0]
        elif len(crossrefs) == 1 and not LATERALITY.match(label):
            term = by_number[next(iter(crossrefs))]
            mapping = "wikidata"
        elif len(paired) == 1:
            term = list(paired.values())[0]
            mapping = "paired"
        elif len(muscular) == 1:
            term = list(muscular.values())[0]
            mapping = "paired" if LATERALITY.match(label) else "equivalent"
        else:
            continue

        choices = sorted(wikidata.items(), key=lambda item: (
            term["ta2"] not in item[1]["ta2"],
            not any(language in item[1]["labels"] for language in ("zh-hans", "zh-cn")),
            not item[1]["labels"], item[0],
        ))
        labels = choices[0][1]["labels"] if choices else {}
        chinese = next((labels[language] for language in ("zh-hans", "zh-cn", "zh") if language in labels), None)
        candidates.append(dict(
            fma=identifier, sourceName=label, elements=elements, chinese=chinese,
            wikidata=choices[0][0] if choices else None, mapping=mapping, tree=tree,
            **{key: value for key, value in term.items() if key != "aliases"},
        ))
    return candidates, by_number


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    candidates, terms = matches(args.folder)
    args.output.write_text(json.dumps(candidates, ensure_ascii=False, indent=2) + "\n")
    print(f"{len(terms)} selected-chapter TA2 entries")
    print(f"{len(candidates)} FIPAT matches with official mesh components")
    print(dict(Counter(row["system"] for row in candidates)))


if __name__ == "__main__":
    main()
