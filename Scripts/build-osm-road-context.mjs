#!/usr/bin/env node

/**
 * Converts a one-time OSM Overpass road extract into the compact Unity
 * resource consumed by OsmMapContextLayer.  It keeps only actual geometry
 * and highway class; styling remains in Unity so the map can retain the
 * selected paper-reference treatment without redrawing or fabricating roads.
 *
 * Usage:
 *   node Scripts/build-osm-road-context.mjs input-overpass.json output.json
 */
import fs from "node:fs";
import path from "node:path";

const [, , inputPath, outputPath] = process.argv;
if (!inputPath || !outputPath) {
  throw new Error("Usage: build-osm-road-context.mjs input-overpass.json output.json");
}

const input = JSON.parse(fs.readFileSync(inputPath, "utf8"));
const acceptedKinds = new Set([
  "primary",
  "primary_link",
  "secondary",
  "secondary_link",
  "tertiary",
  "tertiary_link"
]);

const roads = (input.elements ?? []).flatMap((element) => {
  const kind = element?.tags?.highway;
  const geometry = element?.geometry;
  if (!acceptedKinds.has(kind) || !Array.isArray(geometry)) return [];
  const points = geometry.flatMap((coordinate) => {
    const lat = Number(coordinate?.lat);
    const lon = Number(coordinate?.lon);
    return Number.isFinite(lat) && Number.isFinite(lon) ? [{ lat, lon }] : [];
  });
  return points.length > 1 ? [{ kind, points }] : [];
});

if (roads.length === 0) {
  throw new Error("No renderable OSM road geometry found in input.");
}

const output = {
  attribution: "© OpenStreetMap contributors, ODbL",
  capturedAt: "2026-08-16",
  source: "Overpass API one-time build extract",
  roadCount: roads.length,
  pointCount: roads.reduce((count, road) => count + road.points.length, 0),
  roads
};

fs.mkdirSync(path.dirname(outputPath), { recursive: true });
fs.writeFileSync(outputPath, `${JSON.stringify(output)}\n`);
process.stdout.write(
  `PASS: OSM road context ${output.roadCount} ways / ${output.pointCount} points -> ${outputPath}\n`
);
