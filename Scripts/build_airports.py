#!/usr/bin/env python3
"""Regenerate Resources/airports.json from OurAirports airports.csv (public domain)."""
from __future__ import annotations

import csv
import json
import sys
import urllib.request
from pathlib import Path

try:
    from timezonefinder import TimezoneFinder
except ImportError as exc:  # pragma: no cover
    raise SystemExit("pip install timezonefinder") from exc

CSV_URL = "https://davidmegginson.github.io/ourairports-data/airports.csv"
AIRPORT_TYPES = {"large_airport", "medium_airport", "small_airport"}


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    out_path = root / "Resources" / "airports.json"
    csv_path = root / "Scripts" / ".cache" / "airports.csv"
    csv_path.parent.mkdir(parents=True, exist_ok=True)
    urllib.request.urlretrieve(CSV_URL, csv_path)

    tf = TimezoneFinder()
    out: list[dict] = []
    seen: set[str] = set()

    with csv_path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            iata = (row["iata_code"] or "").strip().upper()
            if not iata or len(iata) != 3 or iata in seen:
                continue
            if row["type"] not in AIRPORT_TYPES:
                continue
            if row["scheduled_service"] != "yes":
                continue
            lat = float(row["latitude_deg"])
            lng = float(row["longitude_deg"])
            tz = tf.timezone_at(lng=lng, lat=lat) or "UTC"
            city = (row["municipality"] or row["name"] or iata).strip()
            icao = (row["icao_code"] or row["gps_code"] or "").strip() or None
            if icao and len(icao) != 4:
                icao = None
            out.append(
                {
                    "iata": iata,
                    "icao": icao,
                    "name": row["name"].strip(),
                    "city": city,
                    "country": row["iso_country"].strip(),
                    "tz": tz,
                    "lat": round(lat, 4),
                    "lon": round(lng, 4),
                }
            )
            seen.add(iata)

    out.sort(key=lambda x: (x["city"].casefold(), x["iata"]))
    out_path.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {len(out)} airports -> {out_path} ({out_path.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())