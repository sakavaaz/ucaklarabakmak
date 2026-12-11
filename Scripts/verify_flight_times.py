#!/usr/bin/env python3
"""CI check: local times per airport TZ; no arrival derived from departure instant."""
from __future__ import annotations

import json
import math
import sys
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
AIRPORTS_JSON = ROOT / "Resources" / "airports.json"

CRUISE_KMH = 800.0
TAXI_MIN = 20


def load_airport(iata: str) -> dict:
    data = json.loads(AIRPORTS_JSON.read_text(encoding="utf-8"))
    for row in data:
        if row["iata"] == iata:
            return row
    raise KeyError(iata)


def great_circle_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    r = 6371.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dphi / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def estimate_arrival(dep: datetime, origin: dict, dest: dict) -> datetime:
    km = great_circle_km(origin["lat"], origin["lon"], dest["lat"], dest["lon"])
    seconds = (km / CRUISE_KMH) * 3600 + TAXI_MIN * 60
    return dep + timedelta(seconds=seconds)


def hm(dt: datetime, tz: ZoneInfo) -> str:
    return dt.astimezone(tz).strftime("%H:%M")


def main() -> int:
    saw = load_airport("SAW")
    fra = load_airport("FRA")
    ist = ZoneInfo(saw["tz"])
    fra_tz = ZoneInfo(fra["tz"])

    dep = datetime(2026, 12, 8, 14, 30, tzinfo=ist)
    assert hm(dep, ist) == "14:30"

    wrong_arrival = hm(dep, fra_tz)
    assert wrong_arrival in ("12:30", "13:30"), f"expected wrong instant in FRA ~12:30, got {wrong_arrival}"

    arr_est = estimate_arrival(dep, saw, fra)
    arr_hm = hm(arr_est, fra_tz)
    print(f"SAW dep local: {hm(dep, ist)}")
    print(f"Wrong (dep instant in FRA): {wrong_arrival}")
    print(f"Estimated arrival FRA local: {arr_hm}")

    assert arr_hm not in (wrong_arrival, "12:47"), "arrival must not be departure instant in dest TZ"
    assert arr_hm > "15:00", f"SAW→FRA estimate should be afternoon FRA local, got {arr_hm}"

    print("verify_flight_times: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())