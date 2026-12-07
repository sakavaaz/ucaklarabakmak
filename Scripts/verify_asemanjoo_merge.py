#!/usr/bin/env python3
"""CI: Asemanjoo merge tagging — XQ790 ESB→STR dep/arr from tagged boards (07:05 / 08:35 local)."""
from __future__ import annotations

import json
import math
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
FIXTURE = ROOT / "docs" / "samples" / "asemanjoo-merge-xq790.json"

CRUISE_KMH = 800.0
TAXI_MIN = 20


def parse_iso(s: str) -> datetime:
    s = s.strip().replace(" ", "T")
    if s.endswith("Z"):
        return datetime.fromisoformat(s.replace("Z", "+00:00"))
    return datetime.fromisoformat(s)


def hm(dt: datetime, tz: ZoneInfo) -> str:
    return dt.astimezone(tz).strftime("%H:%M")


def origin_local_day(iso: str, tz: ZoneInfo) -> str:
    return parse_iso(iso).astimezone(tz).strftime("%Y-%m-%d")


def picker_day_key(d: datetime) -> str:
    return d.strftime("%Y-%m-%d")


def merge_fixture(origin_dep: list, dest_arr: list, origin: str, dest: str, day_key: str) -> tuple[str, str] | None:
    airports = json.loads((ROOT / "Resources" / "airports.json").read_text(encoding="utf-8"))
    by_iata = {a["iata"]: a for a in airports}
    otz = ZoneInfo(by_iata[origin]["tz"])
    dtz = ZoneInfo(by_iata[dest]["tz"])
    by_key: dict[str, dict] = {}

    for row in origin_dep:
        if row.get("orig") != origin or row.get("dest") != dest:
            continue
        sched = row.get("sched_ts")
        if not sched or origin_local_day(sched, otz) != day_key:
            continue
        fn = (row.get("flight_number") or "?").upper()
        key = f"{fn}|{origin_local_day(sched, otz)}"
        by_key.setdefault(key, {})["dep"] = row

    for row in dest_arr:
        if row.get("orig") != origin or row.get("dest") != dest:
            continue
        fn = (row.get("flight_number") or "?").upper()
        for key in list(by_key):
            if not key.startswith(fn + "|"):
                continue
            by_key[key].setdefault("arr", row)

    for key, acc in by_key.items():
        dep = acc.get("dep")
        arr = acc.get("arr")
        if not dep:
            continue
        dep_iso = dep["sched_ts"]
        arr_iso = arr["sched_ts"] if arr else None
        if not arr_iso:
            return None
        dep_h = hm(parse_iso(dep_iso), otz)
        arr_h = hm(parse_iso(arr_iso), dtz)
        if dep_h == arr_h and dep_iso == arr_iso:
            raise AssertionError(f"dep==arr local times for {key}: {dep_h}")
        return dep_h, arr_h
    return None


def main() -> int:
    if not FIXTURE.exists():
        print(f"Missing fixture {FIXTURE}", file=sys.stderr)
        return 1
    data = json.loads(FIXTURE.read_text(encoding="utf-8"))
    day = data["selected_day"]
    airports = json.loads((ROOT / "Resources" / "airports.json").read_text(encoding="utf-8"))
    by_iata = {a["iata"]: a for a in airports}
    otz = ZoneInfo(by_iata["ESB"]["tz"])
    res = merge_fixture(data["origin_dep"], data["dest_arr"], "ESB", "STR", day)
    assert res is not None, "XQ790 not merged"
    dep_h, arr_h = res
    print(f"XQ790 ESB dep local: {dep_h}, STR arr local: {arr_h}")
    assert dep_h == "07:05", dep_h
    assert arr_h == "08:35", arr_h
    assert dep_h != arr_h

    # Untagged bug: using arr row's instant in origin TZ looked like 10:35 (≠ real STR 08:35).
    bad_arr = hm(parse_iso(data["dest_arr"][0]["sched_ts"]), otz)
    assert bad_arr == "10:35", bad_arr
    assert bad_arr != arr_h, "dest-arr row must not be formatted with origin TZ"

    print("verify_asemanjoo_merge: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())