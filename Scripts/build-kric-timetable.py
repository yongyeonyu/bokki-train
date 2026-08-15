#!/usr/bin/env python3
"""Build the bundled 수도권 timetable from KRIC's public XLSX release.

The source workbook is intentionally not checked in.  This script normalizes
its train-by-stop rows into the app's timetable catalog and writes a separate
audit report for every source/app line mapping.  A journey is omitted when a
station or a stop time cannot be verified; it never receives a synthetic
duration or a guessed stop sequence.
"""

from __future__ import annotations

import argparse
import collections
import datetime as dt
import json
import math
import re
import struct
import sys
import unicodedata
from pathlib import Path
from typing import Any, Iterable

try:
    import openpyxl
except ImportError as error:  # pragma: no cover - makes the update failure clear
    raise SystemExit("openpyxl is required; use the bundled workspace Python runtime") from error


# KRIC calls the infrastructure corridors by their legal line names while the
# app renders the public 수도권 service names.  Multiple KRIC corridors can be
# part of one passenger service (for example 1/3/4/7호선), hence this explicit
# table rather than name guessing.
KRIC_TO_APP_LINE = {
    "경부선": "1호선",
    "경인선": "1호선",
    "서울 도시철도 1호선": "1호선",
    "서울 도시철도 2호선": "2호선",
    "일산선": "3호선",
    "서울 도시철도 3호선": "3호선",
    "안산과천선": "4호선",
    "서울 도시철도 4호선": "4호선",
    "서울 도시철도 5호선": "5호선",
    "서울 도시철도 6호선": "6호선",
    "서울 도시철도 7호선": "7호선",
    "수도권 도시철도 7호선": "7호선",
    "서울 도시철도 8호선": "8호선",
    "서울 도시철도 9호선": "9호선",
    "인천지하철 1호선": "인천1호선",
    "인천지하철 2호선": "인천2호선",
    "경의중앙선": "경의중앙",
    "수인분당선": "수인분당선",
    "신분당선": "신분당선",
    "경춘선": "경춘선",
    "경강선": "경강선",
    "서해선": "서해선",
    "인천국제공항선": "공항철도",
    "김포골드라인": "김포골드라인",
    "수도권 경량도시철도 우이신설선": "우이신설선",
    "수도권 경량도시철도 신림선": "신림선",
    "의정부": "의정부경전철",
    "에버라인": "용인경전철",
}

# The public bundle currently uses a few passenger-facing names that differ
# from the KRIC station string.  Keep each correction explicit and auditable.
STATION_ALIASES: dict[str, dict[str, str]] = {
    "1호선": {
        "1지청": "청량리", "1동대": "동대문", "1종로": "종로3가",
        "가산디": "가산디지털단지", "금천구": "금천구청", "동두중": "동두천중앙",
        "성균관": "성균관대", "쌍용나": "쌍용", "온양온": "온양온천",
        "종로5": "종로5가", "평지제": "평택지제",
    },
    "3호선": {
        "3도곡": "도곡", "3수서": "수서", "3옥수": "옥수", "3을지": "을지로3가",
        "3종로": "종로3가", "3충무": "충무로", "가락시": "가락시장",
        "경찰병": "경찰병원", "고속터": "고속터미널", "금호3": "금호",
        "남부터": "남부터미널", "동대입": "동대입구",
    },
    "4호선": {
        "4서울": "서울", "4동대": "동대문", "4동운": "동대문역사문화공원",
        "4이촌": "이촌", "4창동": "창동", "4충무": "충무로", "경마공": "경마공원",
        "과천청": "정부과천청사", "미아4": "미아사거리", "성신여": "성신여대입구",
        "숙대입": "숙대입구", "신길온": "신길온천", "총신대입구": "총신대입구이수",
        "한성대": "한성대입구",
    },
    "5호선": {"마포": "마포", "여의나루": "여의나루"},
    "9호선": {
        "동작현충원": "동작", "마곡나루서울식물원": "마곡나루",
        "흑석중앙대입구": "흑석",
    },
    "경강선": {"신판교": "판교", "신이매": "이매", "경광주": "경기광주", "도예촌": "신둔도예촌", "세종릉": "세종왕릉"},
    "경의중앙": {
        "1양원": "양원", "1양정": "양정", "디엠시": "디지털미디어시티",
        "항공대": "한국항공대", "홍대입": "홍대입구", "효창공": "효창공원앞",
    },
    "경춘선": {"평내호": "평내호평"},
    "공항철도": {
        "인천국제공항1터미널": "인천공항1터미널", "인천국제공항2터미널": "인천공항2터미널",
        "디지털미디어시티": "디지털미디어시티",
    },
    "김포골드라인": {"사우김포시청": "사우"},
    "수인분당선": {
        "강남구": "강남구청", "남동인": "남동인더스파크", "대모산": "대모산입구",
        "로데오": "압구정로데오", "매탄권": "매탄권선", "소래포": "소래포구",
        "수원시": "수원시청", "신길온": "신길온천", "신수원": "수원",
        "신인천": "인천", "인천논": "인천논현",
    },
    "서해선": {
        "부천종": "부천종합운동장", "시흥능": "시흥능곡", "시흥대": "시흥대야",
        "시흥청": "시흥시청", "신김포": "김포공항", "신소사": "소사",
        "신신천": "신천", "신신현": "신현", "신초지": "초지",
    },
    "의정부경전철": {"의정부": "경전철의정부", "어룡용현산업단지": "어룡"},
    "용인경전철": {"기흥백남준아트센터": "기흥", "시청용인대": "시청용인대", "운동장송담대": "운동장송담대"},
    "인천1호선": {"센럴파크": "센트럴파크"},
}

# KRIC's source labels are not uniform between operators.  A duplicated row
# is intentional when one published timetable explicitly covers more than one
# service-day bucket.  "명절" is deliberately excluded: it is an exceptional
# schedule, not a safe substitute for every national holiday.
DAY_BUCKETS = {
    "평일": ("weekday",),
    "토요일": ("saturday",),
    "일요일": ("sunday",),
    "휴일": ("sunday", "holiday"),
    "공휴일": ("sunday", "holiday"),
    "토요일+공휴일": ("saturday", "sunday", "holiday"),
    "토요일+일요일+공휴일": ("saturday", "sunday", "holiday"),
    "평일+토요일+공휴일": ("weekday", "saturday", "sunday", "holiday"),
    "주말+공휴일": ("saturday", "sunday", "holiday"),
    "토요일+휴일": ("saturday", "sunday", "holiday"),
    "토+공휴일": ("saturday", "sunday", "holiday"),
}

SERVICE_DAY_CODE = {"weekday": 0, "saturday": 1, "sunday": 2, "holiday": 3}
DIRECTION_CODE = {"up": 0, "down": 1, "clockwise": 2, "counterclockwise": 3}


def normalized(value: Any) -> str:
    text = unicodedata.normalize("NFKC", str(value or "")).strip().lower()
    text = text.replace("역", "")
    for token in (" ", "\u00b7", "ㆍ", "·", "-", "–", "—", "(", ")", ".", "'", "\""):
        text = text.replace(token, "")
    return text


def canonical_station_key(line_id: str, value: Any) -> str:
    key = normalized(value)
    return STATION_ALIASES.get(line_id, {}).get(key, key)


def clock_seconds(value: Any) -> int | None:
    if isinstance(value, dt.datetime):
        return value.hour * 3600 + value.minute * 60 + value.second
    if isinstance(value, dt.time):
        return value.hour * 3600 + value.minute * 60 + value.second
    if not isinstance(value, str):
        return None
    match = re.fullmatch(r"\s*(\d{1,2}):(\d{2})(?::(\d{2}))?\s*", value)
    if not match:
        return None
    hour, minute, second = int(match.group(1)), int(match.group(2)), int(match.group(3) or 0)
    if hour > 47 or minute > 59 or second > 59:
        return None
    return hour * 3600 + minute * 60 + second


def clock_text(seconds: int) -> str:
    hour, remainder = divmod(seconds, 3600)
    minute, second = divmod(remainder, 60)
    if second:
        return f"{hour:02d}:{minute:02d}:{second:02d}"
    return f"{hour:02d}:{minute:02d}"


def numbered_stations(value: Any) -> list[tuple[int, str]]:
    """Parse both KRIC station encodings.

    Some operators publish one XLSX row per stop.  Others publish a complete
    route as ``001-성수+002-용답`` in the station column.  Treat the latter as
    a structured list instead of trying to match the whole string as a name.
    """
    if not isinstance(value, str):
        return [(1, str(value or "").strip())]
    token = r"(?:[A-Za-z])?(\d{2,4})\s*[-+]"
    if not re.match(r"\s*" + token, value):
        return [(1, value.strip())]
    pattern = re.compile(
        r"(?:^|[+,])\s*" + token + r"\s*(.*?)(?=(?:[+,]\s*" + token + r")|$)"
    )
    return [(int(match.group(1)), match.group(2).strip()) for match in pattern.finditer(value)]


def numbered_times(value: Any) -> dict[int, int]:
    """Parse KRIC's ``001-05:30`` / ``001+05:30`` time list."""
    scalar = clock_seconds(value)
    if scalar is not None:
        return {1: scalar}
    if not isinstance(value, str):
        return {}
    parsed: dict[int, int] = {}
    pattern = re.compile(r"(?:^|[+,/])\s*(?:[A-Za-z])?(\d{1,4})\s*[-+]\s*(\d{1,2}:\d{2}(?::\d{2})?)\s*(?=(?:[+,/]\s*(?:[A-Za-z])?\d{1,4}\s*[-+])|$)")
    for match in pattern.finditer(value):
        seconds = clock_seconds(match.group(2))
        if seconds is not None:
            parsed[int(match.group(1))] = seconds
    return parsed


def expanded_stops(rows: Iterable[tuple[Any, ...]]) -> Iterable[tuple[str, int | None, int | None]]:
    """Yield KRIC stops regardless of its per-stop or packed-row encoding."""
    for row in rows:
        station_parts = numbered_stations(row[7])
        arrivals = numbered_times(row[8])
        departures = numbered_times(row[9])
        packed = len(station_parts) > 1 or (isinstance(row[7], str) and re.match(r"\s*(?:[A-Za-z])?\d{2,4}\s*[-+]", row[7]))
        for sequence, station_name in station_parts:
            if packed:
                arrival = arrivals.get(sequence)
                departure = departures.get(sequence)
            else:
                arrival = arrivals.get(1)
                departure = departures.get(1)
            # 00:00 is used as an explicit "not applicable" sentinel at the
            # origin-arrival and terminal-departure cells of many operators.
            if arrival == 0 and departure not in (None, 0):
                arrival = None
            if departure == 0 and arrival not in (None, 0):
                departure = None
            yield station_name, arrival, departure


def source_release_date(rows: Iterable[tuple[Any, ...]]) -> str | None:
    values: set[dt.date] = set()
    for row in rows:
        value = row[12] if len(row) > 12 else None
        if isinstance(value, dt.datetime):
            values.add(value.date())
        elif isinstance(value, dt.date):
            values.add(value)
    return max(values).isoformat() if values else None


def app_station_index(dataset: dict[str, Any]) -> tuple[dict[str, dict[str, list[str]]], dict[str, dict[str, int]]]:
    names: dict[str, dict[str, list[str]]] = collections.defaultdict(lambda: collections.defaultdict(list))
    for station in dataset["stations"]:
        names[station["line"]][normalized(station["name"])].append(station["id"])

    rank: dict[str, dict[str, int]] = collections.defaultdict(dict)
    for line_id, labels in dataset.get("routeLabels", {}).items():
        for index, label in enumerate(labels):
            key = normalized(label)
            for station_id in names[line_id].get(key, []):
                rank[line_id].setdefault(station_id, index)
    return names, rank


def resolve_station_id(
    line_id: str,
    station_name: str,
    names: dict[str, dict[str, list[str]]],
    rank: dict[str, dict[str, int]],
) -> str | None:
    candidates = names.get(line_id, {}).get(canonical_station_key(line_id, station_name), [])
    if not candidates:
        return None
    return min(candidates, key=lambda item: (rank.get(line_id, {}).get(item, 1_000_000), item))


def route_distance_meters(latitude: float, longitude: float, segments: list[list[list[float]]]) -> float:
    """Approximate point-to-route distance in meters for OSM station selection."""
    latitude_scale = max(0.1, math.cos(math.radians(latitude)))
    target_x = longitude * 111_320 * latitude_scale
    target_y = latitude * 110_540
    best = float("inf")
    for segment in segments:
        for first, second in zip(segment, segment[1:]):
            if len(first) != 2 or len(second) != 2:
                continue
            first_x = first[1] * 111_320 * latitude_scale
            first_y = first[0] * 110_540
            second_x = second[1] * 111_320 * latitude_scale
            second_y = second[0] * 110_540
            dx, dy = second_x - first_x, second_y - first_y
            length_squared = dx * dx + dy * dy
            if length_squared <= 0:
                continue
            t = max(0.0, min(1.0, ((target_x - first_x) * dx + (target_y - first_y) * dy) / length_squared))
            distance = math.hypot(target_x - (first_x + dx * t), target_y - (first_y + dy * t))
            if distance < best:
                best = distance
    return best


def osm_name_index(osm_path: Path) -> dict[str, list[tuple[float, float]]]:
    with osm_path.open(encoding="utf-8") as handle:
        payload = json.load(handle)
    index: dict[str, list[tuple[float, float]]] = collections.defaultdict(list)
    for element in payload.get("elements", []):
        tags = element.get("tags") or {}
        name = tags.get("name:ko") or tags.get("name")
        if not name:
            continue
        latitude = element.get("lat")
        longitude = element.get("lon")
        if latitude is None or longitude is None:
            center = element.get("center") or {}
            latitude, longitude = center.get("lat"), center.get("lon")
        if latitude is None or longitude is None:
            continue
        try:
            latitude, longitude = float(latitude), float(longitude)
        except (TypeError, ValueError):
            continue
        if not (36.4 <= latitude <= 38.4 and 126.0 <= longitude <= 128.2):
            continue
        index[normalized(name)].append((latitude, longitude))
    return index


def build_station_overrides(
    dataset: dict[str, Any],
    groups: dict[tuple[str, ...], list[tuple[Any, ...]]],
    osm_path: Path,
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Build accurate per-service station points without shipping raw OSM data."""
    existing_names, existing_rank = app_station_index(dataset)
    existing_stations = {station["id"]: station for station in dataset["stations"]}
    source_names: dict[str, dict[str, str]] = collections.defaultdict(dict)
    for key, rows in groups.items():
        app_line = KRIC_TO_APP_LINE[key[2]]
        for station_name, _, _ in expanded_stops(rows):
            canonical = canonical_station_key(app_line, station_name)
            if canonical:
                source_names[app_line].setdefault(canonical, str(station_name).strip())

    osm = osm_name_index(osm_path)
    routes = dataset.get("routeShapes") or {}
    stations: list[dict[str, Any]] = []
    report: dict[str, Any] = {"lines": {}, "unresolved": {}}
    for line_id, name_map in sorted(source_names.items()):
        route_segments = routes.get(line_id) or []
        line_entries: list[dict[str, Any]] = []
        unresolved: list[str] = []
        for canonical, original_name in sorted(name_map.items()):
            candidates = osm.get(canonical, [])
            scored = [
                (route_distance_meters(latitude, longitude, route_segments), latitude, longitude)
                for latitude, longitude in candidates
            ]
            scored.sort(key=lambda item: item[0])
            selected: tuple[float, float] | None = None
            if scored and scored[0][0] <= 4_000:
                _, latitude, longitude = scored[0]
                selected = (latitude, longitude)
            if selected is None:
                fallback_ids = existing_names.get(line_id, {}).get(canonical, [])
                fallback_id = min(
                    fallback_ids,
                    key=lambda item: (existing_rank.get(line_id, {}).get(item, 1_000_000), item),
                    default=None,
                )
                fallback = existing_stations.get(fallback_id) if fallback_id else None
                if fallback:
                    distance = route_distance_meters(float(fallback["lat"]), float(fallback["lon"]), route_segments)
                    if distance <= 4_000:
                        selected = (float(fallback["lat"]), float(fallback["lon"]))
            if selected is None:
                unresolved.append(original_name)
                continue
            fallback_ids = existing_names.get(line_id, {}).get(canonical, [])
            station_id = min(
                fallback_ids,
                key=lambda item: (existing_rank.get(line_id, {}).get(item, 1_000_000), item),
                default=f"{line_id}|{canonical}",
            )
            # Store the same canonical label used by the timetable resolver;
            # otherwise an alias such as `동작(현충원)` would create a station
            # that the compiled train rows can no longer look up.
            display = canonical if canonical.endswith("역") else f"{canonical}역"
            line_entries.append(
                {
                    "id": station_id,
                    "name": display,
                    "line": line_id,
                    "lat": selected[0],
                    "lon": selected[1],
                }
            )
        stations.extend(line_entries)
        report["lines"][line_id] = {"resolved": len(line_entries), "unresolved": len(unresolved)}
        if unresolved:
            report["unresolved"][line_id] = sorted(set(unresolved))
    return (
        {
            "schema": "rail-station-overrides.v1",
            "source": "OpenStreetMap station nodes/ways, ODbL-1.0; snapped to bundled OSM route geometry",
            "stations": stations,
        },
        report,
    )


def inferred_direction(line_id: str, station_ids: list[str], rank: dict[str, dict[str, int]]) -> str:
    if len(station_ids) < 2:
        return "up"
    indexes = [rank.get(line_id, {}).get(station_id) for station_id in station_ids]
    known = [(first, second) for first, second in zip(indexes, indexes[1:]) if first is not None and second is not None and first != second]
    if not known:
        return "up"
    first, second = known[0]
    if line_id == "2호선":
        return "clockwise" if second > first else "counterclockwise"
    return "up" if second > first else "down"


def group_rows(rows: Iterable[tuple[Any, ...]]) -> tuple[dict[tuple[str, ...], list[tuple[Any, ...]]], dict[str, int]]:
    grouped: dict[tuple[str, ...], list[tuple[Any, ...]]] = collections.defaultdict(list)
    unmapped: dict[str, int] = collections.Counter()
    for row in rows:
        if len(row) < 10 or not row[2] or not row[0]:
            continue
        source_line = str(row[2]).strip()
        if source_line not in KRIC_TO_APP_LINE:
            unmapped[source_line] += 1
            continue
        # Train number alone is not globally unique across KRIC corridors.
        key = tuple(str(value or "").strip() for value in (row[0], row[1], row[2], row[3], row[4], row[5], row[6]))
        grouped[key].append(row)
    return grouped, unmapped


def compile_catalog(
    workbook_path: Path,
    dataset_path: Path,
    osm_path: Path | None = None,
) -> tuple[dict[str, Any], dict[str, Any], dict[str, Any] | None]:
    with dataset_path.open(encoding="utf-8") as handle:
        dataset = json.load(handle)
    app_lines = {row["id"] for row in dataset["lines"]}

    workbook = openpyxl.load_workbook(workbook_path, read_only=True, data_only=True)
    sheet = workbook.active
    source_rows = list(sheet.iter_rows(min_row=2, values_only=True))
    release_date = source_release_date(source_rows)
    groups, ignored_source_lines = group_rows(source_rows)
    station_overrides: dict[str, Any] | None = None
    station_override_report: dict[str, Any] | None = None
    if osm_path:
        station_overrides, station_override_report = build_station_overrides(dataset, groups, osm_path)
        # Use precisely the same replacement policy as RailDataLoader: a
        # source-backed station point wins for a covered service line.
        covered_lines = {station["line"] for station in station_overrides["stations"]}
        augmented_dataset = dict(dataset)
        augmented_dataset["stations"] = [
            station for station in dataset["stations"] if station["line"] not in covered_lines
        ] + station_overrides["stations"]
        names, rank = app_station_index(augmented_dataset)
    else:
        names, rank = app_station_index(dataset)

    report: dict[str, Any] = {
        "sourceWorkbook": workbook_path.name,
        "sourceReleaseDate": release_date,
        "sourceRows": len(source_rows),
        "appLines": {line["id"]: {"acceptedJourneys": 0, "acceptedStops": 0, "rejectedJourneys": 0, "unmatchedStations": []} for line in dataset["lines"]},
        "ignoredSourceLines": dict(sorted(ignored_source_lines.items())),
        "unsupportedAppLines": sorted(app_lines - set(KRIC_TO_APP_LINE.values())),
        "rejectionReasons": collections.Counter(),
    }
    journeys: list[dict[str, Any]] = []

    for group_key, rows in sorted(groups.items()):
        train_no, source_line_no, source_line, origin, destination, service_type, source_day = group_key
        app_line = KRIC_TO_APP_LINE[source_line]
        buckets = DAY_BUCKETS.get(source_day, ())
        line_report = report["appLines"][app_line]
        if not buckets:
            line_report["rejectedJourneys"] += 1
            report["rejectionReasons"][f"unsupported-day:{source_day}"] += 1
            continue

        resolved: list[tuple[str, int, int, str]] = []
        unmatched: list[str] = []
        invalid_time = False
        last_departure = -1
        day_offset = 0
        for station_name, arrival, departure in expanded_stops(rows):
            station_name = str(station_name or "").strip()
            station_id = resolve_station_id(app_line, station_name, names, rank)
            if not station_id:
                unmatched.append(station_name)
                continue
            if arrival is None and departure is None:
                invalid_time = True
                continue
            arrival = arrival if arrival is not None else departure
            departure = departure if departure is not None else arrival
            assert arrival is not None and departure is not None
            # XLSX uses 00:xx after midnight.  Normalize one genuine
            # late-night rollover into 24:xx, but reject a daytime backward
            # jump instead of repeatedly adding whole days.  Some KRIC rows
            # combine incompatible partial paths; manufacturing a 25+ hour
            # journey from them would put a train at the wrong station.
            if arrival + day_offset < last_departure:
                is_overnight_rollover = (
                    day_offset == 0
                    and last_departure >= 18 * 60 * 60
                    and arrival <= 6 * 60 * 60
                )
                if not is_overnight_rollover:
                    invalid_time = True
                    break
                day_offset = 24 * 60 * 60
            arrival += day_offset
            departure += day_offset
            if departure < arrival:
                invalid_time = True
                break
            last_departure = departure
            resolved.append((station_id, arrival, departure, station_name))

        if unmatched or invalid_time or len(resolved) < 2:
            line_report["rejectedJourneys"] += 1
            if unmatched:
                report["rejectionReasons"]["unmatched-station"] += 1
                line_report["unmatchedStations"].extend(sorted(set(unmatched)))
            if invalid_time:
                report["rejectionReasons"]["non-explicit-time"] += 1
            if len(resolved) < 2:
                report["rejectionReasons"]["too-few-stops"] += 1
            continue

        direction = inferred_direction(app_line, [stop[0] for stop in resolved], rank)
        stable_train_id = ":".join(("KRIC", source_line_no, train_no, origin, destination, service_type or "일반"))
        for bucket in buckets:
            journeys.append(
                {
                    "trainID": stable_train_id,
                    "lineID": app_line,
                    "direction": direction,
                    "serviceDay": bucket,
                    "stops": [(station_id, arrival, departure) for station_id, arrival, departure, _ in resolved],
                }
            )
        line_report["acceptedJourneys"] += len(buckets)
        line_report["acceptedStops"] += len(resolved) * len(buckets)

    for value in report["appLines"].values():
        value["unmatchedStations"] = sorted(set(value["unmatchedStations"]))
    report["rejectionReasons"] = dict(sorted(report["rejectionReasons"].items()))
    if station_override_report is not None:
        report["stationCoordinateResolution"] = station_override_report

    source = "KRIC 전국도시철도운행정보 표준데이터 (data.kric.go.kr/rips/M_01_01/detail.do?id=900) / {} / 기준일 {}".format(
        workbook_path.name,
        release_date or "미표기",
    )
    catalog = {
        "schema": "rail-timetable.binary.v1",
        "source": source,
        "journeys": journeys,
    }
    return catalog, report, station_overrides


def binary_catalog_bytes(catalog: dict[str, Any]) -> bytes:
    """Write a compact, deterministic, app-bundled timetable format.

    JSON would repeat the same line, station and train strings for every one
    of the ~750k stop rows.  The binary keeps a UTF-8 string table and fixed
    width stop timing records; loading it does not require a JSON raw-to-model
    duplication on an iPhone.
    """
    journeys = catalog["journeys"]
    strings: dict[str, int] = {}
    ordered_strings: list[str] = []

    def string_index(value: str) -> int:
        if value not in strings:
            strings[value] = len(ordered_strings)
            ordered_strings.append(value)
        return strings[value]

    source = str(catalog["source"])
    for journey in journeys:
        string_index(journey["trainID"])
        string_index(journey["lineID"])
        for station_id, _, _ in journey["stops"]:
            string_index(station_id)

    data = bytearray(b"TPTTBL01")
    encoded_source = source.encode("utf-8")
    if len(encoded_source) > 65_535:
        raise ValueError("source metadata is too long")
    data.extend(struct.pack("<H", 1))
    data.extend(struct.pack("<H", len(encoded_source)))
    data.extend(encoded_source)
    data.extend(struct.pack("<I", len(ordered_strings)))
    for value in ordered_strings:
        encoded = value.encode("utf-8")
        if len(encoded) > 65_535:
            raise ValueError("timetable string is too long")
        data.extend(struct.pack("<H", len(encoded)))
        data.extend(encoded)
    data.extend(struct.pack("<I", len(journeys)))
    for journey in journeys:
        stops = journey["stops"]
        if len(stops) > 65_535:
            raise ValueError("journey has too many stops")
        data.extend(
            struct.pack(
                "<IIBBH",
                string_index(journey["trainID"]),
                string_index(journey["lineID"]),
                DIRECTION_CODE[journey["direction"]],
                SERVICE_DAY_CODE[journey["serviceDay"]],
                len(stops),
            )
        )
        for station_id, arrival, departure in stops:
            data.extend(struct.pack("<III", string_index(station_id), arrival, departure))
    return bytes(data)


def validate_catalog(catalog: dict[str, Any]) -> None:
    """Fail the build if a source row would create impossible service time.

    `24:xx` and the occasional `25:xx` are valid Korean railway service-day
    values.  Anything later than 47:59 is a parsing error, not a multi-day
    train, and must never reach the iOS renderer.
    """
    latest_allowed = 47 * 60 * 60 + 59 * 60 + 59
    for journey in catalog["journeys"]:
        stops = journey["stops"]
        if len(stops) < 2:
            raise ValueError(f"short journey: {journey['trainID']}")
        last_departure = -1
        for station_id, arrival, departure in stops:
            if not (0 <= arrival <= departure <= latest_allowed):
                raise ValueError(
                    f"invalid stop time: {journey['trainID']} {station_id} {arrival}/{departure}"
                )
            if arrival < last_departure:
                raise ValueError(
                    f"non-monotonic journey: {journey['trainID']} {station_id}"
                )
            last_departure = departure


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True, help="KRIC XLSX download")
    parser.add_argument("--dataset", type=Path, required=True, help="metropolitan-rail.json")
    parser.add_argument("--output", type=Path, required=True, help="bundled timetable binary")
    parser.add_argument("--report", type=Path, required=True, help="mapping audit JSON")
    parser.add_argument("--osm-stations", type=Path, help="one-time OSM station extract")
    parser.add_argument("--station-output", type=Path, help="bundled OSM-backed station override JSON")
    args = parser.parse_args()

    if (args.osm_stations is None) != (args.station_output is None):
        parser.error("--osm-stations and --station-output must be used together")
    catalog, report, station_overrides = compile_catalog(args.input, args.dataset, args.osm_stations)
    validate_catalog(catalog)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(binary_catalog_bytes(catalog))
    args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    if args.station_output and station_overrides:
        args.station_output.parent.mkdir(parents=True, exist_ok=True)
        args.station_output.write_text(json.dumps(station_overrides, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(
        "wrote {} journeys / {}".format(
            len(catalog["journeys"]),
            args.output,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
