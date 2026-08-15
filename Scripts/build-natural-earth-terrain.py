#!/usr/bin/env python3
"""Build a compact South-Korea physical-map payload for the Unity rail world.

Natural Earth is intentionally reduced to the corridor used by the bundled
rail network.  The output keeps source geometry (land/coast/lakes/rivers) and
named elevation points; it does not invent tourist landmarks or train lines.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from typing import Any, Iterable, List, Sequence, Tuple


# Covers all current bundled rail coordinates with a generous physical-map
# margin, including the west/east coast and the southern end of Line 1.
BBOX = (124.5, 32.5, 130.5, 39.5)  # minLon, minLat, maxLon, maxLat


def inside(point: Sequence[float]) -> bool:
    lon, lat = float(point[0]), float(point[1])
    return BBOX[0] <= lon <= BBOX[2] and BBOX[1] <= lat <= BBOX[3]


def distance(point: Sequence[float], a: Sequence[float], b: Sequence[float]) -> float:
    # Equirectangular approximation is sufficient for simplification at this
    # scale and avoids a heavyweight GIS dependency in the build machine.
    lon, lat = float(point[0]), float(point[1])
    ax, ay = float(a[0]), float(a[1])
    bx, by = float(b[0]), float(b[1])
    dx = bx - ax
    dy = by - ay
    if dx == 0.0 and dy == 0.0:
        return math.hypot(lon - ax, lat - ay)
    t = max(0.0, min(1.0, ((lon - ax) * dx + (lat - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(lon - (ax + t * dx), lat - (ay + t * dy))


def rdp(points: Sequence[Sequence[float]], tolerance: float) -> List[List[float]]:
    if len(points) <= 2:
        return [[float(p[0]), float(p[1])] for p in points]
    first, last = points[0], points[-1]
    index = -1
    maximum = tolerance
    for i in range(1, len(points) - 1):
        current = distance(points[i], first, last)
        if current > maximum:
            index = i
            maximum = current
    if index < 0:
        return [[float(first[0]), float(first[1])], [float(last[0]), float(last[1])]]
    left = rdp(points[: index + 1], tolerance)
    right = rdp(points[index:], tolerance)
    return left[:-1] + right


def in_or_near(points: Sequence[Sequence[float]]) -> bool:
    if any(inside(point) for point in points):
        return True
    lons = [float(p[0]) for p in points]
    lats = [float(p[1]) for p in points]
    return not (max(lons) < BBOX[0] or min(lons) > BBOX[2] or max(lats) < BBOX[1] or min(lats) > BBOX[3])


def clipped_line(points: Sequence[Sequence[float]], tolerance: float) -> List[List[float]]:
    selected = [[float(p[0]), float(p[1])] for p in points if inside(p)]
    if len(selected) < 2:
        return []
    simplified = rdp(selected, tolerance)
    return simplified if len(simplified) >= 2 else []


def polygon_rings(geometry: dict[str, Any], tolerance: float) -> List[List[List[float]]]:
    coords = geometry.get("coordinates") or []
    output: List[List[List[float]]] = []

    def walk(value: Any) -> None:
        if not isinstance(value, list) or not value:
            return
        if isinstance(value[0], (int, float)):
            return
        if isinstance(value[0], list) and value[0] and isinstance(value[0][0], (int, float)):
            if in_or_near(value):
                simplified = rdp(value, tolerance)
                if len(simplified) >= 3:
                    output.append(simplified)
            return
        for child in value:
            walk(child)

    walk(coords)
    return output


def line_paths(geometry: dict[str, Any], tolerance: float) -> List[List[List[float]]]:
    coords = geometry.get("coordinates") or []
    output: List[List[List[float]]] = []

    def walk(value: Any) -> None:
        if not isinstance(value, list) or not value:
            return
        if isinstance(value[0], list) and value[0] and isinstance(value[0][0], (int, float)):
            path = clipped_line(value, tolerance)
            if path:
                output.append(path)
            return
        for child in value:
            walk(child)

    walk(coords)
    return output


def source_features(path: Path) -> Iterable[dict[str, Any]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    return data.get("features", [])


def make_feature(rings: List[List[List[float]]], name: str = "", elevation: float = 0.0) -> dict[str, Any]:
    return {
        "name": name or "",
        "elevation": float(elevation or 0.0),
        "rings": [{"points": ring} for ring in rings],
    }


def build(source: Path, output: Path) -> dict[str, Any]:
    land: List[dict[str, Any]] = []
    coastline: List[dict[str, Any]] = []
    lakes: List[dict[str, Any]] = []
    rivers: List[dict[str, Any]] = []
    mountains: List[dict[str, Any]] = []

    for feature in source_features(source / "ne_10m_land.geojson"):
        rings = polygon_rings(feature.get("geometry") or {}, 0.018)
        if rings:
            land.append(make_feature(rings))

    for feature in source_features(source / "ne_10m_coastline.geojson"):
        paths = line_paths(feature.get("geometry") or {}, 0.010)
        coastline.extend(make_feature([path]) for path in paths)

    for feature in source_features(source / "ne_10m_lakes.geojson"):
        rings = polygon_rings(feature.get("geometry") or {}, 0.004)
        if rings:
            props = feature.get("properties") or {}
            lakes.append(make_feature(rings, str(props.get("name") or "")))

    for feature in source_features(source / "ne_10m_rivers_lake_centerlines.geojson"):
        paths = line_paths(feature.get("geometry") or {}, 0.006)
        props = feature.get("properties") or {}
        name = str(props.get("name") or "")
        rivers.extend(make_feature([path], name) for path in paths)

    for feature in source_features(source / "ne_10m_geography_regions_elevation_points.geojson"):
        geometry = feature.get("geometry") or {}
        coordinates = geometry.get("coordinates") or []
        if len(coordinates) < 2 or not inside(coordinates):
            continue
        props = feature.get("properties") or {}
        elevation = float(props.get("elevation") or 0.0)
        if elevation < 250:
            continue
        mountains.append(
            {
                "name": str(props.get("name") or "산지"),
                "elevation": elevation,
                "lat": float(coordinates[1]),
                "lon": float(coordinates[0]),
            }
        )
    mountains.sort(key=lambda item: (-item["elevation"], item["name"]))

    payload = {
        "source": "Natural Earth 10m physical vectors 5.1.1/5.0.0 and elevation points",
        "sourceURL": "https://www.naturalearthdata.com/downloads/10m-physical-vectors/",
        "license": "Public domain (Natural Earth); source geometry retained and simplified for this app",
        "bbox": {"minLon": BBOX[0], "minLat": BBOX[1], "maxLon": BBOX[2], "maxLat": BBOX[3]},
        "land": land,
        "coastline": coastline,
        "lakes": lakes,
        "rivers": rivers,
        "mountains": mountains[:96],
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return payload


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    payload = build(args.source, args.output)
    print(
        "terrain payload: land={} coast={} lakes={} rivers={} mountains={} bytes={}".format(
            len(payload["land"]),
            len(payload["coastline"]),
            len(payload["lakes"]),
            len(payload["rivers"]),
            len(payload["mountains"]),
            args.output.stat().st_size,
        )
    )


if __name__ == "__main__":
    main()
