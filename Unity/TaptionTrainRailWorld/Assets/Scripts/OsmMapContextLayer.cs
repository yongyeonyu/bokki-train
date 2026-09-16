using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Draws a deliberately quiet, source-backed geographic context below the
/// railway.  Every line and park position comes from the bundled OSM extract;
/// this layer never invents roads, rivers, or park locations to decorate the
/// game presentation.
/// </summary>
public sealed class OsmMapContextLayer : MonoBehaviour
{
    private const string ContextResource = "Map/osm-context-2026-08-15";
    private const string HanRiverResource = "Map/han-river-osm-2026-08-15";
    private const string YeouidoIslandResource = "Map/yeouido-island-osm-2026-08-16";
    private const string RoadResource = "Map/osm-roads-2026-08-16";
    private const string ParkTextureResource = "Art/Generated/DotParkPatch-choice3-v1";
    private const string SpriteShaderResource = "RailWorldSprite";
    private const string RouteShaderResource = "RailScreenSpaceLine";
    private const string RootName = "OSM Map Context (2026-08-15)";
    private const int MaximumParkDecals = 160;

    [Serializable]
    private sealed class Payload
    {
        public string attribution;
        public string capturedAt;
        public Feature[] rivers;
        public Feature[] waters;
        public Feature[] parks;
        public Feature[] holes;
    }

    [Serializable]
    private sealed class Feature
    {
        public Point[] points;
        public double area;
    }

    [Serializable]
    private sealed class IslandPayload
    {
        public string source;
        public string sourceURL;
        public string license;
        public string capturedAt;
        public Island[] islands;
    }

    [Serializable]
    private sealed class Island
    {
        public string id;
        public string name;
        public Point[] points;
    }

    [Serializable]
    private sealed class RoadPayload
    {
        public string attribution;
        public string capturedAt;
        public Road[] roads;
    }

    [Serializable]
    private sealed class Road
    {
        public string kind;
        public Point[] points;
    }

    [Serializable]
    private sealed class Point
    {
        public double lat;
        public double lon;
    }

    private Transform contextRoot;
    private Transform parkRoot;
    private Camera worldCamera;
    private Material riverMaterial;
    private Material waterMaterial;
    private Material waterFillMaterial;
    private Material largeRiverFillMaterial;
    private Material waterHoleMaterial;
    private Material parkOutlineMaterial;
    private Material parkDecalMaterial;
    private Material primaryRoadMaterial;
    private Material secondaryRoadMaterial;
    private Material tertiaryRoadMaterial;
    private Transform roadRoot;
    private bool rebuilt;
    private float lastLodOrthographicSize = -1f;

    /// <summary>
    /// Rebuilds the factual context once when the rail world receives its map
    /// dataset. The input is bundled, so this never adds network work to a
    /// pan or pinch frame.
    /// </summary>
    public void Rebuild()
    {
        if (rebuilt) return;
        EnsureRoot();

        var asset = Resources.Load<TextAsset>(ContextResource);
        if (asset == null)
        {
            Debug.LogWarning("[OSMCONTEXT01] missing OSM context resource");
            return;
        }

        Payload payload;
        try
        {
            payload = JsonUtility.FromJson<Payload>(asset.text);
        }
        catch (ArgumentException exception)
        {
            Debug.LogWarning("[OSMCONTEXT01] invalid OSM context: " + exception.Message);
            return;
        }

        if (payload == null)
        {
            return;
        }

        // Closed OSM water features get a low, translucent vector fill first;
        // their exact perimeter then remains visible as a separate stroke.
        // This supplies real water-area context without introducing a painted
        // river shape that could drift away from the actual map.
        CreateFilledWaterLayer("water-fills", payload.waters, WaterFillMaterial, 0.0015f);
        CreateVectorLayer("rivers", payload.rivers, RiverMaterial, 0.0035f);
        CreateVectorLayer("waters", payload.waters, WaterMaterial, 0.0040f);
        CreateVectorLayer("parks", payload.parks, ParkOutlineMaterial, 0.0045f);
        CreateParkDecals(payload.parks);
        CreateHanRiverLayer();
        CreateRoadLayers();
        rebuilt = true;
        Debug.Log(string.Format(
            "[OSMCONTEXT01] ready rivers={0} waters={1} parks={2} source={3}",
            Count(payload.rivers), Count(payload.waters), Count(payload.parks), payload.attribution));
    }

    private void LateUpdate()
    {
        if (!rebuilt || parkRoot == null) return;
        if (worldCamera == null)
        {
            var cameraObject = GameObject.Find("RailWorldCamera");
            worldCamera = cameraObject == null ? Camera.main : cameraObject.GetComponent<Camera>();
        }
        // Park artwork is an overview context cue; the exact OSM outlines
        // remain visible at every scale, but the decorative texture gets out
        // of the way when the player is reading individual station labels.
        if (worldCamera != null)
        {
            var orthographicSize = worldCamera.orthographicSize;
            // Context visibility depends only on zoom, not on pan. Avoid
            // touching 160 decal objects and the road root on every render
            // frame while a 240 Hz touch stream is being coalesced.
            if (lastLodOrthographicSize >= 0f &&
                Mathf.Abs(orthographicSize - lastLodOrthographicSize) < 0.0005f)
            {
                return;
            }
            lastLodOrthographicSize = orthographicSize;
            // The selected x21 city reference still carries the illustrated
            // park texture as a major geographic cue.  Keep source-backed
            // OSM park decals present through that level, then step aside
            // only for true station-by-station inspection.
            parkRoot.gameObject.SetActive(orthographicSize > 0.72f);
            // A dense city-road layer helps the selected illustrated map read
            // as a real map at city scale.  It stays off at the nationwide
            // overview so its 31k source points never tax an idle wide view.
            if (roadRoot != null)
            {
                roadRoot.gameObject.SetActive(orthographicSize <= 3.0f);
            }
        }
    }

    private void CreateRoadLayers()
    {
        var asset = Resources.Load<TextAsset>(RoadResource);
        if (asset == null) return;

        RoadPayload payload;
        try
        {
            payload = JsonUtility.FromJson<RoadPayload>(asset.text);
        }
        catch (ArgumentException exception)
        {
            Debug.LogWarning("[OSMCONTEXT01] invalid OSM road context: " + exception.Message);
            return;
        }
        if (payload?.roads == null || payload.roads.Length == 0) return;

        roadRoot = contextRoot.Find("roads") ?? new GameObject("roads").transform;
        roadRoot.SetParent(contextRoot, false);
        CreateRoadLayer("primary", payload.roads, PrimaryRoadMaterial, 0.0058f);
        CreateRoadLayer("secondary", payload.roads, SecondaryRoadMaterial, 0.0056f);
        CreateRoadLayer("tertiary", payload.roads, TertiaryRoadMaterial, 0.0054f);
    }

    private void CreateRoadLayer(string layerID, Road[] roads, Material material, float height)
    {
        if (roads == null || material == null || roadRoot == null) return;
        var sourceSegments = new List<IList<Vector3>>();
        for (var index = 0; index < roads.Length; index++)
        {
            var road = roads[index];
            if (!MatchesRoadLayer(road?.kind, layerID) || road.points == null || road.points.Length < 2)
            {
                continue;
            }
            var segment = new List<Vector3>(road.points.Length);
            for (var pointIndex = 0; pointIndex < road.points.Length; pointIndex++)
            {
                var point = road.points[pointIndex];
                if (point == null) continue;
                var world = RailWorldBridge.WorldPoint(point.lat, point.lon);
                segment.Add(new Vector3(world.x, height, world.z));
            }
            if (segment.Count > 1) sourceSegments.Add(segment);
        }
        var build = RailRouteMeshBuilder.Build(sourceSegments, "osm-road::" + layerID);
        if (!build.IsValid) return;

        var layer = new GameObject("osm-road-" + layerID);
        layer.transform.SetParent(roadRoot, false);
        layer.AddComponent<MeshFilter>().sharedMesh = build.mesh;
        var renderer = layer.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = -10;
    }

    private static bool MatchesRoadLayer(string kind, string layerID)
    {
        if (string.IsNullOrEmpty(kind)) return false;
        if (layerID == "primary") return kind == "primary" || kind == "primary_link";
        if (layerID == "secondary") return kind == "secondary" || kind == "secondary_link";
        return kind == "tertiary" || kind == "tertiary_link";
    }

    private void EnsureRoot()
    {
        if (contextRoot != null) return;
        var existing = transform.Find(RootName);
        contextRoot = existing != null ? existing : new GameObject(RootName).transform;
        contextRoot.SetParent(transform, false);
    }

    private void CreateVectorLayer(string layerID, Feature[] features, Material material, float height)
    {
        if (features == null || features.Length == 0 || material == null) return;
        var sourceSegments = new List<IList<Vector3>>();
        for (var featureIndex = 0; featureIndex < features.Length; featureIndex++)
        {
            var points = features[featureIndex] == null ? null : features[featureIndex].points;
            if (points == null || points.Length < 2) continue;
            var segment = new List<Vector3>(points.Length);
            for (var pointIndex = 0; pointIndex < points.Length; pointIndex++)
            {
                var point = points[pointIndex];
                if (point == null) continue;
                var world = RailWorldBridge.WorldPoint(point.lat, point.lon);
                segment.Add(new Vector3(world.x, height, world.z));
            }
            if (segment.Count > 1) sourceSegments.Add(segment);
        }

        var build = RailRouteMeshBuilder.Build(sourceSegments, "osm-context::" + layerID);
        if (!build.IsValid) return;

        var layer = new GameObject("osm-" + layerID);
        layer.transform.SetParent(contextRoot, false);
        layer.AddComponent<MeshFilter>().sharedMesh = build.mesh;
        var renderer = layer.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = -12;
    }

    private void CreateParkDecals(Feature[] parks)
    {
        if (parks == null || parks.Length == 0 || ParkDecalMaterial == null) return;
        var existing = contextRoot.Find("park-overview-art");
        parkRoot = existing != null ? existing : new GameObject("park-overview-art").transform;
        parkRoot.SetParent(contextRoot, false);

        var created = 0;
        for (var index = 0; index < parks.Length && created < MaximumParkDecals; index++)
        {
            var feature = parks[index];
            if (feature == null || feature.points == null || feature.points.Length < 3) continue;
            var center = Centroid(feature.points);
            var sprite = new GameObject("park::" + created.ToString("000"));
            sprite.transform.SetParent(parkRoot, false);
            sprite.transform.position = new Vector3(center.x, 0.0025f, center.z);
            // The small texture marks a real OSM park centroid only.  It does
            // not pretend to be an exact park polygon; the vector perimeter
            // above remains the geographic boundary.
            // Keep the source park texture as a soft neighbourhood cue.  A
            // single large OSM polygon previously became a photo-sized blot
            // at the city reference scale and obscured rail geometry.
            var span = Mathf.Clamp(Mathf.Sqrt(Mathf.Max(0f, (float)feature.area)) * 52f, 0.18f, 0.72f);
            sprite.transform.localScale = new Vector3(span, 1f, span * 0.72f);
            sprite.AddComponent<MeshFilter>().sharedMesh = RailVehicleMeshFactory.StaticMesh(PrimitiveType.Plane);
            var renderer = sprite.AddComponent<MeshRenderer>();
            renderer.sharedMaterial = ParkDecalMaterial;
            renderer.shadowCastingMode = ShadowCastingMode.Off;
            renderer.receiveShadows = false;
            renderer.sortingOrder = -14;
            created++;
        }
    }

    private void CreateFilledWaterLayer(string layerID, Feature[] features, Material material, float height)
    {
        if (features == null || material == null) return;

        var vertices = new List<Vector3>();
        var triangles = new List<int>();
        for (var featureIndex = 0; featureIndex < features.Length; featureIndex++)
        {
            var feature = features[featureIndex];
            if (!IsClosed(feature)) continue;
            var polygon = SimplifiedClosedPolygon(feature.points, height);
            if (polygon.Count < 3) continue;
            var localTriangles = TriangulateSimplePolygon(polygon);
            if (localTriangles.Count == 0) continue;

            var baseIndex = vertices.Count;
            vertices.AddRange(polygon);
            for (var index = 0; index < localTriangles.Count; index++)
            {
                triangles.Add(baseIndex + localTriangles[index]);
            }
        }
        if (vertices.Count == 0 || triangles.Count == 0) return;

        var mesh = new Mesh { name = "osm-context::water-fills", indexFormat = IndexFormat.UInt32 };
        mesh.SetVertices(vertices);
        mesh.SetTriangles(triangles, 0, true);
        mesh.RecalculateBounds();

        var layer = new GameObject("osm-" + layerID);
        layer.transform.SetParent(contextRoot, false);
        layer.AddComponent<MeshFilter>().sharedMesh = mesh;
        var renderer = layer.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = -16;
    }

    private void CreateHanRiverLayer()
    {
        var asset = Resources.Load<TextAsset>(HanRiverResource);
        if (asset == null) return;
        Payload payload;
        try
        {
            payload = JsonUtility.FromJson<Payload>(asset.text);
        }
        catch (ArgumentException exception)
        {
            Debug.LogWarning("[OSMCONTEXT01] invalid Han River context: " + exception.Message);
            return;
        }
        if (payload == null || payload.waters == null || payload.waters.Length == 0) return;

        // These polygons are the OSM Han River multipolygon outer rings.
        // Inner island rings are rendered as paper cut-outs just above the
        // water, preserving the island/water distinction without moving any
        // actual railway or station geometry.
        CreateFilledWaterLayer("han-river-fill", payload.waters, LargeRiverFillMaterial, 0.0017f);
        CreateFilledWaterLayer("han-river-islands", payload.holes, WaterHoleMaterial, 0.0019f);
        CreateVectorLayer("han-river-shoreline", payload.waters, CreateLineMaterial(new Color(0.27f, 0.68f, 0.83f, 0.72f), 1.35f), 0.0041f);
        CreateVectorLayer("han-river-island-shoreline", payload.holes, CreateLineMaterial(new Color(0.27f, 0.68f, 0.83f, 0.58f), 0.9f), 0.00415f);
        CreateYeouidoIslandLayer();
    }

    private void CreateYeouidoIslandLayer()
    {
        var asset = Resources.Load<TextAsset>(YeouidoIslandResource);
        if (asset == null) return;

        IslandPayload payload;
        try
        {
            payload = JsonUtility.FromJson<IslandPayload>(asset.text);
        }
        catch (ArgumentException exception)
        {
            Debug.LogWarning("[OSMCONTEXT01] invalid Yeouido island context: " + exception.Message);
            return;
        }

        if (payload == null || payload.islands == null || payload.islands.Length == 0) return;
        var features = new List<Feature>(payload.islands.Length);
        for (var index = 0; index < payload.islands.Length; index++)
        {
            var island = payload.islands[index];
            if (island == null || island.points == null || island.points.Length < 4) continue;
            features.Add(new Feature { points = island.points });
        }
        if (features.Count == 0) return;

        // The Han outer ring is source-backed OSM water, but the extract did
        // not preserve Yeouido as an inner ring.  Reapply the exact OSM island
        // ring above the water fill so land/water remains visibly separated.
        var featureArray = features.ToArray();
        CreateFilledWaterLayer("yeouido-island-land", featureArray, WaterHoleMaterial, 0.0022f);
        CreateVectorLayer(
            "yeouido-island-shoreline",
            featureArray,
            CreateLineMaterial(new Color(0.22f, 0.61f, 0.74f, 0.82f), 1.2f),
            0.00425f);
        Debug.Log(string.Format(
            "[OSMCONTEXT01] Yeouido island restored source={0} rings={1} license={2}",
            payload.source,
            features.Count,
            payload.license));
    }

    private static Vector3 Centroid(Point[] points)
    {
        var latitude = 0d;
        var longitude = 0d;
        var count = 0;
        for (var index = 0; index < points.Length; index++)
        {
            var point = points[index];
            if (point == null) continue;
            latitude += point.lat;
            longitude += point.lon;
            count++;
        }
        return count == 0
            ? Vector3.zero
            : RailWorldBridge.WorldPoint(latitude / count, longitude / count);
    }

    private Material RiverMaterial => riverMaterial ?? (riverMaterial = CreateLineMaterial(new Color(0.30f, 0.70f, 0.85f, 0.72f), 2.35f));
    private Material WaterMaterial => waterMaterial ?? (waterMaterial = CreateLineMaterial(new Color(0.52f, 0.80f, 0.90f, 0.46f), 1.1f));
    private Material ParkOutlineMaterial => parkOutlineMaterial ?? (parkOutlineMaterial = CreateLineMaterial(new Color(0.39f, 0.67f, 0.49f, 0.24f), 0.9f));
    private Material PrimaryRoadMaterial => primaryRoadMaterial ?? (primaryRoadMaterial = CreateLineMaterial(new Color(0.63f, 0.60f, 0.54f, 0.45f), 1.20f));
    private Material SecondaryRoadMaterial => secondaryRoadMaterial ?? (secondaryRoadMaterial = CreateLineMaterial(new Color(0.71f, 0.68f, 0.62f, 0.38f), 0.92f));
    private Material TertiaryRoadMaterial => tertiaryRoadMaterial ?? (tertiaryRoadMaterial = CreateLineMaterial(new Color(0.79f, 0.76f, 0.69f, 0.32f), 0.72f));

    private Material WaterFillMaterial
    {
        get
        {
            if (waterFillMaterial != null) return waterFillMaterial;
            var shader = Resources.Load<Shader>("RailWorldUnlit");
            if (shader == null) return null;
            waterFillMaterial = new Material(shader)
            {
                name = "OSM Water Fill (Runtime)",
                color = new Color(0.52f, 0.80f, 0.90f, 0.28f),
                enableInstancing = true,
                renderQueue = 1998
            };
            return waterFillMaterial;
        }
    }

    private Material LargeRiverFillMaterial
    {
        get
        {
            if (largeRiverFillMaterial != null) return largeRiverFillMaterial;
            var shader = Resources.Load<Shader>("RailWorldUnlit");
            if (shader == null) return null;
            largeRiverFillMaterial = new Material(shader)
            {
                name = "OSM Han River Fill (Runtime)",
                color = new Color(0.55f, 0.82f, 0.90f, 0.52f),
                enableInstancing = true,
                renderQueue = 1997
            };
            return largeRiverFillMaterial;
        }
    }

    private Material WaterHoleMaterial
    {
        get
        {
            if (waterHoleMaterial != null) return waterHoleMaterial;
            var shader = Resources.Load<Shader>("RailWorldUnlit");
            if (shader == null) return null;
            waterHoleMaterial = new Material(shader)
            {
                name = "OSM Han River Island Cutout (Runtime)",
                color = new Color(0.98431373f, 0.96470588f, 0.91764706f, 1f),
                enableInstancing = true,
                renderQueue = 1998
            };
            return waterHoleMaterial;
        }
    }

    private Material ParkDecalMaterial
    {
        get
        {
            if (parkDecalMaterial != null) return parkDecalMaterial;
            var texture = Resources.Load<Texture2D>(ParkTextureResource);
            var shader = Resources.Load<Shader>(SpriteShaderResource);
            if (texture == null || shader == null) return null;
            parkDecalMaterial = new Material(shader)
            {
                name = "OSM Park Overview Art (Runtime)",
                mainTexture = texture,
                color = new Color(1f, 1f, 1f, 0.52f),
                enableInstancing = true
            };
            return parkDecalMaterial;
        }
    }

    private static Material CreateLineMaterial(Color color, float widthPixels)
    {
        var shader = Resources.Load<Shader>(RouteShaderResource);
        if (shader == null) return null;
        var material = new Material(shader)
        {
            name = "OSM Map Context Line (Runtime)",
            color = color,
            enableInstancing = true
        };
        material.SetFloat("_LineWidthPixels", widthPixels);
        return material;
    }

    private static int Count<T>(T[] value)
    {
        return value == null ? 0 : value.Length;
    }

    private static bool IsClosed(Feature feature)
    {
        if (feature == null || feature.points == null || feature.points.Length < 4) return false;
        var first = feature.points[0];
        var last = feature.points[feature.points.Length - 1];
        return first != null && last != null &&
            Math.Abs(first.lat - last.lat) < 0.0000001d &&
            Math.Abs(first.lon - last.lon) < 0.0000001d;
    }

    private static List<Vector3> SimplifiedClosedPolygon(Point[] points, float height)
    {
        var usableCount = points.Length - 1;
        // The OSM outline itself remains available as the fine vector stroke.
        // The fill is intentionally decimated to a fixed ceiling so its one-
        // time triangulation cannot steal a frame from pinch or live-train UI.
        var stride = Mathf.Max(1, Mathf.CeilToInt(usableCount / 160f));
        var result = new List<Vector3>(Mathf.CeilToInt(usableCount / (float)stride));
        for (var index = 0; index < usableCount; index += stride)
        {
            var point = points[index];
            if (point == null) continue;
            var world = RailWorldBridge.WorldPoint(point.lat, point.lon);
            var candidate = new Vector3(world.x, height, world.z);
            if (result.Count == 0 || (result[result.Count - 1] - candidate).sqrMagnitude > 0.00000001f)
            {
                result.Add(candidate);
            }
        }
        if (result.Count > 2 && (result[0] - result[result.Count - 1]).sqrMagnitude < 0.00000001f)
        {
            result.RemoveAt(result.Count - 1);
        }
        return result;
    }

    private static List<int> TriangulateSimplePolygon(IList<Vector3> polygon)
    {
        var indices = new List<int>();
        if (polygon == null || polygon.Count < 3) return indices;

        var signedArea = SignedArea(polygon);
        if (Mathf.Abs(signedArea) < 0.00000001f) return indices;
        var counterClockwise = signedArea > 0f;
        var remaining = new List<int>(polygon.Count);
        for (var index = 0; index < polygon.Count; index++) remaining.Add(index);

        var safety = polygon.Count * polygon.Count;
        while (remaining.Count > 3 && safety-- > 0)
        {
            var clipped = false;
            for (var cursor = 0; cursor < remaining.Count; cursor++)
            {
                var previousIndex = remaining[(cursor - 1 + remaining.Count) % remaining.Count];
                var currentIndex = remaining[cursor];
                var nextIndex = remaining[(cursor + 1) % remaining.Count];
                var previous = polygon[previousIndex];
                var current = polygon[currentIndex];
                var next = polygon[nextIndex];
                var turn = Cross(previous, current, next);
                if (counterClockwise ? turn <= 0.00000001f : turn >= -0.00000001f) continue;

                var containsVertex = false;
                for (var candidateCursor = 0; candidateCursor < remaining.Count; candidateCursor++)
                {
                    var candidateIndex = remaining[candidateCursor];
                    if (candidateIndex == previousIndex || candidateIndex == currentIndex || candidateIndex == nextIndex) continue;
                    if (PointInTriangle(polygon[candidateIndex], previous, current, next))
                    {
                        containsVertex = true;
                        break;
                    }
                }
                if (containsVertex) continue;

                if (counterClockwise)
                {
                    indices.Add(previousIndex);
                    indices.Add(currentIndex);
                    indices.Add(nextIndex);
                }
                else
                {
                    indices.Add(nextIndex);
                    indices.Add(currentIndex);
                    indices.Add(previousIndex);
                }
                remaining.RemoveAt(cursor);
                clipped = true;
                break;
            }
            // Preserve correctness over visual fabrication: an unusual OSM
            // ring that cannot be safely triangulated simply keeps its outline.
            if (!clipped) return new List<int>();
        }
        if (remaining.Count == 3)
        {
            if (counterClockwise)
            {
                indices.Add(remaining[0]); indices.Add(remaining[1]); indices.Add(remaining[2]);
            }
            else
            {
                indices.Add(remaining[2]); indices.Add(remaining[1]); indices.Add(remaining[0]);
            }
        }
        return indices;
    }

    private static float SignedArea(IList<Vector3> polygon)
    {
        var area = 0f;
        for (var index = 0; index < polygon.Count; index++)
        {
            var current = polygon[index];
            var next = polygon[(index + 1) % polygon.Count];
            area += current.x * next.z - next.x * current.z;
        }
        return area * 0.5f;
    }

    private static float Cross(Vector3 a, Vector3 b, Vector3 c)
    {
        return (b.x - a.x) * (c.z - b.z) - (b.z - a.z) * (c.x - b.x);
    }

    private static bool PointInTriangle(Vector3 point, Vector3 a, Vector3 b, Vector3 c)
    {
        var first = Cross(a, b, point);
        var second = Cross(b, c, point);
        var third = Cross(c, a, point);
        var hasNegative = first < -0.00000001f || second < -0.00000001f || third < -0.00000001f;
        var hasPositive = first > 0.00000001f || second > 0.00000001f || third > 0.00000001f;
        return !(hasNegative && hasPositive);
    }
}
