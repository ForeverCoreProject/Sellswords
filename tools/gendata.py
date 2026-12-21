#!/usr/bin/env python3
"""Generate Data.lua: where every hire broker stands on the world map.

Inputs:
  * tools/brokers.tsv: the brokers' spawns, from the world database (read-only):
      SELECT c.id, c.map, c.position_x, c.position_y, c.position_z, t.name, t.subname, t.faction
      FROM creature c JOIN creature_template t ON t.entry = c.id WHERE c.id BETWEEN 6110000 AND 6110299 ORDER BY c.id
  * the client's DB2 files (--dbc, enUS): UiMap.db2 (names, kinds) and UiMapAssignment.db2 (which world box each
    map shows), read by tools/db2.py (from TrinityForeverCore/addon-overseer).

A world position becomes a map position the way the client does it: the map's box spans Region min..max, its
x axis runs along world -Y and its y axis along world -X, scaled into UiMin..UiMax.
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from db2 import DB2  # noqa: E402

DEFAULT_DBC = os.path.expanduser("~/forever-server/data/dbc/enUS")
HERE = os.path.dirname(os.path.abspath(__file__))

# entry -> (town, faction A/H/N, the zone maps the pin is drawn on: its own zone first, then a capital's outer zone).
# The boxes of neighboring zones overlap, so the zone is named here rather than guessed; gendata refuses a zone
# whose box does not hold the spawn.
TOWNS = {
    6110000: ("Goldshire", "A", [1429]),            6110001: ("Kharanos", "A", [1426]),
    6110002: ("Dolanaar", "A", [1438]),             6110003: ("Lakeshire", "A", [1433]),
    6110004: ("Darkshire", "A", [1431]),            6110005: ("Menethil Harbor", "A", [1437]),
    6110006: ("Southshore", "A", [1424]),           6110007: ("Astranaar", "A", [1440]),
    6110008: ("Auberdine", "A", [1439]),            6110009: ("Theramore", "A", [1445]),
    6110010: ("Thelsamar", "A", [1432]),            6110011: ("Stonetalon Peak", "A", [1442]),
    6110012: ("Nijel's Point", "A", [1443]),        6110013: ("Feathermoon Stronghold", "A", [1444]),
    6110014: ("Aerie Peak", "A", [1425]),           6110030: ("Sentinel Hill", "A", [1436]),
    6110015: ("Razor Hill", "H", [1411]),           6110016: ("Bloodhoof Village", "H", [1412]),
    6110017: ("Brill", "H", [1420]),                6110018: ("The Crossroads", "H", [1413]),
    6110019: ("The Sepulcher", "H", [1421]),        6110020: ("Tarren Mill", "H", [1424]),
    6110021: ("Splintertree Post", "H", [1440]),    6110022: ("Hammerfall", "H", [1417]),
    6110023: ("Camp Taurajo", "H", [1413]),         6110024: ("Stonard", "H", [1435]),
    6110025: ("Freewind Post", "H", [1441]),        6110026: ("Sun Rock Retreat", "H", [1442]),
    6110027: ("Kargath", "H", [1418]),              6110028: ("Shadowprey Village", "H", [1443]),
    6110029: ("Camp Mojache", "H", [1444]),
    6110100: ("Stormwind", "A", [1453, 1429]),      6110101: ("Ironforge", "A", [1455, 1426]),
    6110102: ("Darnassus", "A", [1457, 1438]),      6110103: ("Orgrimmar", "H", [1454, 1411]),
    6110104: ("Thunder Bluff", "H", [1456, 1412]),  6110105: ("Undercity", "H", [1458, 1420]),
    6110200: ("Gadgetzan", "N", [1446]),            6110201: ("Booty Bay", "N", [1434]),
    6110202: ("Ratchet", "N", [1413]),
}


def load_maps(dbc):
    um = DB2(os.path.join(dbc, "UiMap.db2"))
    maps = {rid: {"name": um.string(at, 0, v), "type": um.value(rid, v, 5)} for rid, v, at in um.rows()}
    ua = DB2(os.path.join(dbc, "UiMapAssignment.db2"))
    boxes = []
    for rid, v, _ in ua.rows():
        region = [DB2.float(x) for x in v[2]]
        boxes.append({"ui": ua.value(rid, v, 4), "map": ua.value(rid, v, 6),
                      "umin": [DB2.float(x) for x in v[0]], "umax": [DB2.float(x) for x in v[1]],
                      "lo": region[:3], "hi": region[3:]})
    return maps, boxes


def positions(boxes, mapid, x, y):
    """uiMapID -> (x, y) in 0..1 for every map whose box holds the world point."""
    out = {}
    for b in boxes:
        lo, hi = b["lo"], b["hi"]
        if b["map"] != mapid or not (lo[0] <= x <= hi[0] and lo[1] <= y <= hi[1]):
            continue
        u = (hi[1] - y) / (hi[1] - lo[1])
        w = (hi[0] - x) / (hi[0] - lo[0])
        out.setdefault(b["ui"], (b["umin"][0] + u * (b["umax"][0] - b["umin"][0]),
                                 b["umin"][1] + w * (b["umax"][1] - b["umin"][1])))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--dbc", default=DEFAULT_DBC, help="the client's DB2 folder (enUS)")
    ap.add_argument("--brokers", default=os.path.join(HERE, "brokers.tsv"))
    ap.add_argument("--out", default=os.path.join(HERE, "..", "Data.lua"))
    args = ap.parse_args()
    maps, boxes = load_maps(args.dbc)
    rows, seen = [], set()
    for line in open(args.brokers, encoding="utf-8"):
        entry, mapid, x, y, _z, name, title, _faction = line.rstrip("\n").split("\t")
        entry = int(entry)
        if entry not in TOWNS:
            sys.exit("broker %d is not in TOWNS: name its town, faction and zone" % entry)
        town, side, zones = TOWNS[entry]
        at = positions(boxes, int(mapid), float(x), float(y))
        pins = {}
        for ui in zones:
            if ui not in at:
                sys.exit("broker %d (%s): zone map %d does not hold its spawn" % (entry, town, ui))
            pins[ui] = at[ui]
        for ui, pos in at.items():
            if maps.get(ui, {}).get("type") == 2:      # the continent maps
                pins[ui] = pos
        zone = maps[zones[0]]["name"]
        rows.append((entry, name.replace("''", "'"), title, town, zone, side, (entry - 6110000) // 100, pins))
        seen.add(entry)
    missing = sorted(set(TOWNS) - seen)
    if missing:
        sys.exit("TOWNS names brokers the spawn list lacks: %s" % missing)

    def q(s):
        return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

    out = ["-- Generated by tools/gendata.py from tools/brokers.tsv and the client's UiMap DB2 files. Do not edit.",
           "-- grade: 0 Sellsword Captain, 1 Veteran Recruiter, 2 Black Market Broker. pins: uiMapID = { x, y } (0..1).",
           "Sellswords = Sellswords or {}",
           "Sellswords.Data = {"]
    for entry, name, title, town, zone, side, grade, pins in rows:
        p = ", ".join("[%d] = { %.4f, %.4f }" % (ui, px, py) for ui, (px, py) in sorted(pins.items()))
        out.append("    { entry = %d, name = %s, title = %s, town = %s, zone = %s, side = %s, grade = %d, home = %d,\n"
                   "      pins = { %s } }," % (entry, q(name), q(title), q(town), q(zone), q(side), grade,
                                               TOWNS[entry][2][0], p))
    out.append("}")
    with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(out) + "\n")
    print("%s: %d brokers" % (os.path.normpath(args.out), len(rows)))


if __name__ == "__main__":
    main()
