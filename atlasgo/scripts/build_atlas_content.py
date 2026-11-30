#!/usr/bin/env python3
"""Convert Natural Earth public-domain data to the AtlasGo offline collection."""
import argparse
import json
import unicodedata
from collections import defaultdict
from pathlib import Path

import shapefile  # Build-time only. The application has no third-party dependencies.

# 193 UN members and both observer states, represented by ISO alpha-2 identifiers.
CODES = set("""
AD AE AF AG AL AM AO AR AT AU AZ
BA BB BD BE BF BG BH BI BJ BN BO BR BS BT BW BY BZ
CA CD CF CG CH CI CL CM CN CO CR CU CV CY CZ
DE DJ DK DM DO DZ
EC EE EG ER ES ET
FI FJ FM FR
GA GB GD GE GH GM GN GQ GR GT GW GY
HN HR HT HU
ID IE IL IN IQ IR IS IT
JM JO JP
KE KG KH KI KM KN KP KR KW KZ
LA LB LC LI LK LR LS LT LU LV LY
MA MC MD ME MG MH MK ML MM MN MR MT MU MV MW MX MY MZ
NA NE NG NI NL NO NP NR NZ
OM
PA PE PG PH PK PL PS PT PW PY
QA
RO RS RU RW
SA SB SC SD SE SG SI SK SL SM SN SO SR SS ST SV SY SZ
TD TG TH TJ TL TM TN TO TR TT TV TZ
UA UG US UY UZ
VA VC VE VN VU
WS YE ZA ZM ZW
""".split())
assert len(CODES) == 195

# The 2022 point layer predates this 2022 name change. Coordinates are unchanged.
POINT_NAMES = {"KZ": ("Astana", "阿斯塔纳")}

# Avoid asking disputed or recently changing capital questions. The country still appears in the catalog.
WITHHELD_CAPITAL_QUESTION = {"IL", "PS", "GQ"}

PROVINCES = [
    ("BJ", "Beijing", "北京", "Beijing", "北京"),
    ("TJ", "Tianjin", "天津", "Tianjin", "天津"),
    ("HE", "Hebei", "河北", "Shijiazhuang", "石家庄"),
    ("SX", "Shanxi", "山西", "Taiyuan", "太原"),
    ("NM", "Inner Mongolia", "内蒙古", "Hohhot", "呼和浩特"),
    ("LN", "Liaoning", "辽宁", "Shenyang", "沈阳"),
    ("JL", "Jilin", "吉林", "Changchun", "长春"),
    ("HL", "Heilongjiang", "黑龙江", "Harbin", "哈尔滨"),
    ("SH", "Shanghai", "上海", "Shanghai", "上海"),
    ("JS", "Jiangsu", "江苏", "Nanjing", "南京"),
    ("ZJ", "Zhejiang", "浙江", "Hangzhou", "杭州"),
    ("AH", "Anhui", "安徽", "Hefei", "合肥"),
    ("FJ", "Fujian", "福建", "Fuzhou", "福州"),
    ("JX", "Jiangxi", "江西", "Nanchang", "南昌"),
    ("SD", "Shandong", "山东", "Jinan", "济南"),
    ("HA", "Henan", "河南", "Zhengzhou", "郑州"),
    ("HB", "Hubei", "湖北", "Wuhan", "武汉"),
    ("HN", "Hunan", "湖南", "Changsha", "长沙"),
    ("GD", "Guangdong", "广东", "Guangzhou", "广州"),
    ("GX", "Guangxi", "广西", "Nanning", "南宁"),
    ("HI", "Hainan", "海南", "Haikou", "海口"),
    ("CQ", "Chongqing", "重庆", "Chongqing", "重庆"),
    ("SC", "Sichuan", "四川", "Chengdu", "成都"),
    ("GZ", "Guizhou", "贵州", "Guiyang", "贵阳"),
    ("YN", "Yunnan", "云南", "Kunming", "昆明"),
    ("XZ", "Tibet", "西藏", "Lhasa", "拉萨"),
    ("SN", "Shaanxi", "陕西", "Xi'an", "西安"),
    ("GS", "Gansu", "甘肃", "Lanzhou", "兰州"),
    ("QH", "Qinghai", "青海", "Xining", "西宁"),
    ("NX", "Ningxia", "宁夏", "Yinchuan", "银川"),
    ("XJ", "Xinjiang", "新疆", "Ürümqi", "乌鲁木齐"),
    ("HK", "Hong Kong", "香港", "Hong Kong", "香港"),
    ("MO", "Macao", "澳门", "Macao", "澳门"),
    ("TW", "Taiwan", "台湾", "Taipei", "台北"),
]

OUT = Path(__file__).resolve().parents[1] / "Packages/AtlasGoCore/Sources/AtlasGoCore/Resources"

def rows(path):
    reader = shapefile.Reader(str(path))
    return ((record.record.as_dict(), record.shape) for record in reader.iterShapeRecords())

def write(name, payload):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / name).write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")

def city(record, local_name=None):
    return dict(
        english=record["name"],
        chinese=local_name or record.get("NAME_ZH") or record.get("name_zh"),
        latitude=round(record["latitude"], 4),
        longitude=round(record["longitude"], 4),
    )

def rounded_coordinates(coords):
    if isinstance(coords[0], (float, int)):
        return [
            round(min(180, max(-180, coords[0])), 4),
            round(min(90, max(-90, coords[1])), 4),
        ]
    return [rounded_coordinates(value) for value in coords]

def normalized_name(text):
    return "".join(character for character in unicodedata.normalize("NFKD", text.casefold()) if character.isalnum())

def city_rank(row):
    return row["adm0cap"] == 1, row["pop_max"]

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("countries")
    parser.add_argument("places")
    args = parser.parse_args()

    points = defaultdict(list)
    all_points = defaultdict(list)
    for raw_point, _ in rows(args.places):
        point = {key.lower(): value for key, value in raw_point.items()}
        if point["adm0cap"] == 1 or point["featurecla"] == "Admin-0 capital":
            points[point["iso_a2"]].append(point)
            points[point["adm0_a3"]].append(point)
        for name in [point["name"], point["nameascii"], point["namealt"]]:
            if name:
                all_points[normalized_name(name)].append(point)

    countries = {}
    geometries = []
    for country, geometry in rows(args.countries):
        code = country["ISO_A2_EH"]
        if code not in CODES or (country["ISO_A2"] == "-99" and country["TYPE"] == "Dependency"):
            continue
        if code in countries:
            raise ValueError(f"Duplicate selected country {code}")
        options = points[code] + points[country["ADM0_A3"]]
        capital = None
        if options and code not in WITHHELD_CAPITAL_QUESTION:
            capital = city(max(options, key=city_rank))
            if code in POINT_NAMES:
                capital["english"], capital["chinese"] = POINT_NAMES[code]
        countries[code] = dict(
            id=code, english=country["NAME_EN"], chinese=country["NAME_ZH"],
            continent=country["CONTINENT"], capital=capital,
        )
        shape = geometry.__geo_interface__
        geometries.append({
            "type": "Feature",
            "id": code,
            "geometry": {"type": shape["type"], "coordinates": rounded_coordinates(shape["coordinates"])},
        })

    if CODES - countries.keys():
        raise ValueError(f"Missing Natural Earth records: {sorted(CODES - countries.keys())}")
    write("countries_195.json", [countries[code] for code in sorted(CODES)])
    write("world_50m.json", {"type": "FeatureCollection", "features": geometries})

    provinces = []
    for code, english, chinese, center, local_center in PROVINCES:
        sources = [center] + (["Macau"] if code == "MO" else [])
        candidates = [row for name in sources for row in all_points[normalized_name(name)]]
        if not candidates:
            raise ValueError(f"No Natural Earth city candidate for {center}")
        actual = max(candidates, key=city_rank)
        if actual["iso_a2"] not in {"CN", "HK", "MO", "TW"}:
            raise ValueError(f"Unmatched province center {center}: {actual['iso_a2']}")
        capital = city(actual, local_center)
        capital["english"] = center
        provinces.append(dict(
            id="CN-" + code, english=english, chinese=chinese, continent="Asia", capital=capital,
        ))
    assert len(provinces) == 34 and len({row["id"] for row in provinces}) == 34
    write("china_provinces_34.json", provinces)
    print(f"{len(countries)} country records, {sum(bool(c['capital']) for c in countries.values())} verified-source capital points, "
          f"{len(geometries)} geometry features and {len(provinces)} provincial-level records.")

if __name__ == "__main__":
    main()
