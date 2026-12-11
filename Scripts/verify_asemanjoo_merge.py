#!/usr/bin/env python3
"""CI: Asemanjoo merge — board tagging, arrival-only legs, VF533 / XQ790 fixtures."""
from __future__ import annotations

import json
import math
import sys
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
FIXTURE_XQ790 = ROOT / "docs" / "samples" / "asemanjoo-merge-xq790.json"
FIXTURE_VF533_ARR = ROOT / "docs" / "samples" / "asemanjoo-merge-vf533-arr-only.json"
FIXTURE_VF533_FULL = ROOT / "docs" / "samples" / "asemanjoo-merge-vf533-full.json"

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


def local_day_key(dt: datetime, tz: ZoneInfo) -> str:
    return dt.astimezone(tz).strftime("%Y-%m-%d")


def load_airports() -> dict[str, dict]:
    data = json.loads((ROOT / "Resources" / "airports.json").read_text(encoding="utf-8"))
    return {a["iata"]: a for a in data}


def great_circle_km(a: dict, b: dict) -> float:
    r = 6371.0
    p1, p2 = math.radians(a["lat"]), math.radians(b["lat"])
    dphi = math.radians(b["lat"] - a["lat"])
    dl = math.radians(b["lon"] - a["lon"])
    x = math.sin(dphi / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return r * 2 * math.atan2(math.sqrt(x), math.sqrt(1 - x))


def estimate_departure(arrival: datetime, origin: dict, dest: dict) -> datetime:
    km = great_circle_km(origin, dest)
    seconds = (km / CRUISE_KMH) * 3600 + TAXI_MIN * 60
    return arrival - timedelta(seconds=seconds)


def leg_key(fn: str, dep_iso: str, otz: ZoneInfo) -> str:
    return f"{fn.upper()}|{origin_local_day(dep_iso, otz)}"


def merge_flights(
    origin_dep: list,
    dest_arr: list,
    origin: str,
    dest: str,
    day_key: str,
    airports: dict[str, dict],
) -> list[tuple[str, str, bool]]:
    otz = ZoneInfo(airports[origin]["tz"])
    dtz = ZoneInfo(airports[dest]["tz"])
    by_key: dict[str, dict] = {}

    for row in origin_dep:
        if row.get("orig") != origin or row.get("dest") != dest:
            continue
        sched = row.get("sched_ts")
        if not sched or origin_local_day(sched, otz) != day_key:
            continue
        fn = (row.get("flight_number") or "?").upper()
        key = leg_key(fn, sched, otz)
        by_key.setdefault(key, {})["dep"] = row

    for row in dest_arr:
        if row.get("orig") != origin or row.get("dest") != dest:
            continue
        arr_sched = row.get("sched_ts")
        if not arr_sched:
            continue
        fn = (row.get("flight_number") or "?").upper()
        attached = False
        for key in list(by_key):
            if key.startswith(fn + "|"):
                by_key[key].setdefault("arr", row)
                attached = True
        if attached:
            continue
        arr_dt = parse_iso(arr_sched)
        est_dep = estimate_departure(arr_dt, airports[origin], airports[dest])
        if local_day_key(est_dep, otz) != day_key:
            continue
        dep_iso = est_dep.isoformat()
        key = leg_key(fn, dep_iso, otz)
        by_key.setdefault(key, {})["arr"] = row

    out: list[tuple[str, str, bool]] = []
    for key, acc in by_key.items():
        dep = acc.get("dep")
        arr = acc.get("arr")
        if not dep and not arr:
            continue
        dep_estimate = dep is None
        if dep:
            dep_iso = dep["sched_ts"]
        else:
            arr_dt = parse_iso(arr["sched_ts"])
            dep_iso = estimate_departure(arr_dt, airports[origin], airports[dest]).isoformat()
        if not arr:
            continue
        arr_iso = arr["sched_ts"]
        dep_h = hm(parse_iso(dep_iso), otz)
        arr_h = hm(parse_iso(arr_iso), dtz)
        if dep_h == arr_h and dep_iso == arr_iso:
            raise AssertionError(f"dep==arr for {key}: {dep_h}")
        out.append((dep_h, arr_h, dep_estimate))
    return out


def board_before_parameter(selected_day: str, today_key: str) -> str:
    return "5" if selected_day == today_key else "0"


def main() -> int:
    airports = load_airports()
    otz = ZoneInfo(airports["ESB"]["tz"])
    dtz = ZoneInfo(airports["STR"]["tz"])

    # XQ790 tagged merge
    data = json.loads(FIXTURE_XQ790.read_text(encoding="utf-8"))
    legs = merge_flights(data["origin_dep"], data["dest_arr"], "ESB", "STR", data["selected_day"], airports)
    xq = next((l for l in legs if l[0] == "07:05"), None)
    assert xq is not None, "XQ790 not merged"
    assert xq[1] == "08:35", xq
    bad_arr = hm(parse_iso(data["dest_arr"][0]["sched_ts"]), otz)
    assert bad_arr == "10:35", bad_arr
    print("XQ790 OK", xq)

    # VF533 arrival-only (truncated 120-row dep cap)
    vf_arr_only = json.loads(FIXTURE_VF533_ARR.read_text(encoding="utf-8"))
    assert not any(
        (r.get("flight_number") or "").upper() == "VF533" for r in vf_arr_only["origin_dep"]
    ), "fixture must omit VF533 from dep"
    legs = merge_flights(
        vf_arr_only["origin_dep"],
        vf_arr_only["dest_arr"],
        "ESB",
        "STR",
        vf_arr_only["selected_day"],
        airports,
    )
    vf = next((l for l in legs if l[1] == "15:20"), None)
    assert vf is not None, f"VF533 arr-only merge failed: {legs[:5]}..."
    dep_h, arr_h, dep_est = vf
    assert arr_h == "15:20", arr_h
    assert dep_est is True, "departure must be estimated from arrival board"
    assert dep_h != arr_h
    print("VF533 arr-only OK", vf, "(tahmini kalkış)")

    # VF533 with before=0 dep row present
    vf_full = json.loads(FIXTURE_VF533_FULL.read_text(encoding="utf-8"))
    legs = merge_flights(
        vf_full["origin_dep"],
        vf_full["dest_arr"],
        "ESB",
        "STR",
        vf_full["selected_day"],
        airports,
    )
    vf2 = next((l for l in legs if l[1] == "15:20"), None)
    assert vf2 is not None, "VF533 full dep+arr merge failed"
    assert vf2[0] == "13:45" and vf2[1] == "15:20"
    assert vf2[2] is False, "dep row present — not estimate-only"
    print("VF533 before=0 dep fixture OK", vf2)

    assert board_before_parameter("2026-12-12", "2026-12-11") == "0"
    assert board_before_parameter("2026-12-11", "2026-12-11") == "5"

    # Live: before=0 dep board must list VF533 for tomorrow search window
    req = urllib.request.Request(
        "https://asemanjoo.ir/api/airport/ESB/board?kind=dep&after=36&before=0",
        headers={"User-Agent": "ucaklarabakmak-ci/1.0"},
    )
    live_dep = json.load(urllib.request.urlopen(req, timeout=30))
    live_vf = [
        r
        for r in live_dep.get("rows", [])
        if (r.get("flight_number") or "").upper() == "VF533"
        and r.get("orig") == "ESB"
        and r.get("dest") == "STR"
        and r.get("sched_ts") == "2026-12-12T10:45:00+00:00"
    ]
    assert live_vf, "live ESB dep before=0 must include VF533"
    assert hm(parse_iso(live_vf[0]["sched_ts"]), otz) == "13:45"
    arr_req = urllib.request.Request(
        "https://asemanjoo.ir/api/airport/STR/board?kind=arr&after=36&before=0",
        headers={"User-Agent": "ucaklarabakmak-ci/1.0"},
    )
    live_arr = json.load(urllib.request.urlopen(arr_req, timeout=30))
    live_arr_vf = [
        r
        for r in live_arr.get("rows", [])
        if (r.get("flight_number") or "").upper() == "VF533" and r.get("sched_ts")
    ]
    assert live_arr_vf, "live STR arr must include VF533"
    assert hm(parse_iso(live_arr_vf[0]["sched_ts"]), dtz) == "15:20"

    print("verify_asemanjoo_merge: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())