using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text.RegularExpressions;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// The only UnitySendMessage target exposed to the native Taption Train host.
/// It intentionally receives already-normalized JSON: provider networking,
/// timetable decisions and advertising remain in the Swift host application.
/// </summary>
public sealed class RailWorldBridge : MonoBehaviour
{
    private const string BridgeObjectName = "TaptionTrainRailWorldBridge";
    private const int MaximumVisibleStations = 180;
    // WorldPoint maps one world unit to about 6 km around Seoul; accept a source
    // fix only when it is within roughly 3 km of the supplied line geometry.
    private const float MaximumTrainSnapDistance = 0.55f;
    private const float TrainHeight = 0.28f;
    private const float StationPlatformHeight = 0.06f;
    private const float PixelUnit = 0.028f;
    private const string PixelTrainAssetName = "PixelTrain.svg";

    private readonly Dictionary<string, GameObject> stationMarkers = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, GameObject> trainMarkers = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, GameObject> routeMeshes = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, List<RouteVectorSegment>> routeSegmentsByLine = new Dictionary<string, List<RouteVectorSegment>>();
    private readonly Dictionary<string, Color> lineColorsByID = new Dictionary<string, Color>();
    private static List<PixelTrainRect> pixelTrainRects;
    private static bool pixelTrainLoadedFromSvg;
    private Camera worldCamera;
    private GameObject statusMarker;

    [Serializable]
    private sealed class DatasetPayload
    {
        public string bundleDate;
        public RailLine[] lines;
        public RailStation[] stations;
        public RailRouteShape[] routeShapes;
    }

    [Serializable]
    private sealed class RailLine
    {
        public string id;
        public string colorHex;
    }

    [Serializable]
    private sealed class RailStation
    {
        public string id;
        public string name;
        public string line;
        public double lat;
        public double lon;
        public bool isMajor;
        public bool isTransfer;
    }

    [Serializable]
    private sealed class RailRouteShape
    {
        public string lineID;
        public RailCoordinate[][] segments;
    }

    [Serializable]
    private sealed class RailCoordinate
    {
        public double lat;
        public double lon;
    }

    [Serializable]
    private sealed class RealtimePayload
    {
        public RailTrain[] trains;
    }

    [Serializable]
    private sealed class RailTrain
    {
        public string stableID;
        public string lineID;
        public double lat;
        public double lon;
        public string direction;
        public string status;
    }

    private struct RouteVectorSegment
    {
        public Vector3 start;
        public Vector3 end;

        public RouteVectorSegment(Vector3 start, Vector3 end)
        {
            this.start = start;
            this.end = end;
        }
    }

    private struct PixelTrainRect
    {
        public float x;
        public float y;
        public float width;
        public float height;
        public Color color;
        public string role;

        public PixelTrainRect(float x, float y, float width, float height, Color color, string role)
        {
            this.x = x;
            this.y = y;
            this.width = width;
            this.height = height;
            this.color = color;
            this.role = role;
        }
    }

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    private static void InstallIfNeeded()
    {
        if (FindFirstObjectByType<RailWorldBridge>() != null)
        {
            return;
        }

        var host = new GameObject(BridgeObjectName);
        host.AddComponent<RailWorldBridge>();
    }

    private void Awake()
    {
        gameObject.name = BridgeObjectName;
        DontDestroyOnLoad(gameObject);
        EnsureWorld();
    }

    /// <summary>
    /// UnitySendMessage(BridgeObjectName, "ReceiveDatasetJson", json).
    /// Payload fields: bundleDate, lines[{id,colorHex}],
    /// stations[{id,name,line,lat,lon,isMajor,isTransfer}].
    /// </summary>
    public void ReceiveDatasetJson(string json)
    {
        var payload = Parse<DatasetPayload>(json);
        if (payload == null || payload.stations == null)
        {
            return;
        }

        ClearStationsAndRoutes();
        var lineColors = BuildLineColors(payload.lines);
        lineColorsByID.Clear();
        foreach (var item in lineColors)
        {
            lineColorsByID[item.Key] = item.Value;
        }
        var stride = Mathf.Max(1, Mathf.CeilToInt((float)payload.stations.Length / MaximumVisibleStations));

        for (var index = 0; index < payload.stations.Length; index += stride)
        {
            var station = payload.stations[index];
            if (station == null || string.IsNullOrEmpty(station.id))
            {
                continue;
            }

            var color = lineColors.TryGetValue(station.line ?? string.Empty, out var resolved)
                ? resolved
                : new Color(0.31f, 0.36f, 0.43f, 1f);
            var marker = CreateStationMarker(station, color);
            stationMarkers[station.id] = marker;
        }

        // JsonUtility handles the surrounding payload but not reliably jagged
        // SVG-like coordinate arrays on every iOS Unity runtime. Parse the
        // routeShapes subtree explicitly so the same native JSON always builds
        // rail meshes and the train snap cache.
        var routeShapes = ParseRouteShapes(json);
        CreateRouteMeshes(routeShapes.Length > 0 ? routeShapes : payload.routeShapes, lineColors);
        FrameWorldCamera(payload.stations);

        NativeHostEvent("datasetReady");
    }

    /// <summary>
    /// UnitySendMessage(BridgeObjectName, "ReceiveRealtimeJson", json).
    /// Payload fields: trains[{stableID,lineID,lat,lon,direction,status}]. A train is
    /// rendered only when its source coordinate can be snapped to that line's
    /// bundled route shape; the line geometry must therefore arrive first.
    /// </summary>
    public void ReceiveRealtimeJson(string json)
    {
        var payload = Parse<RealtimePayload>(json);
        if (payload == null || payload.trains == null)
        {
            return;
        }

        var retained = new HashSet<string>();
        foreach (var train in payload.trains)
        {
            if (train == null || string.IsNullOrEmpty(train.stableID))
            {
                continue;
            }

            if (!TrySnapTrainToRoute(train, out var snappedPosition, out var rotation))
            {
                // A bad source coordinate must never show a train outside a
                // rail vector. Existing markers are removed below as stale.
                continue;
            }

            retained.Add(train.stableID);
            if (!trainMarkers.TryGetValue(train.stableID, out var marker))
            {
                marker = CreateTrainMarker(train.stableID);
                trainMarkers[train.stableID] = marker;
            }

            var lineColor = lineColorsByID.TryGetValue(train.lineID, out var resolvedLineColor)
                ? resolvedLineColor
                : new Color(0.31f, 0.36f, 0.43f, 1f);
            SetTrainAppearance(marker, lineColor, StatusColor(train.status));
            if (IsReverseDirection(train.direction))
            {
                rotation *= Quaternion.Euler(0f, 180f, 0f);
            }
            marker.transform.SetPositionAndRotation(snappedPosition + Vector3.up * TrainHeight, rotation);
        }

        var removed = new List<string>();
        foreach (var item in trainMarkers)
        {
            if (!retained.Contains(item.Key))
            {
                Destroy(item.Value);
                removed.Add(item.Key);
            }
        }
        foreach (var key in removed)
        {
            trainMarkers.Remove(key);
        }
    }

    /// <summary>Highlights a station selected by the native Swift UI.</summary>
    public void SelectStation(string stationID)
    {
        if (statusMarker == null || !stationMarkers.TryGetValue(stationID ?? string.Empty, out var marker))
        {
            return;
        }

        statusMarker.transform.position = marker.transform.position + Vector3.up * 0.08f;
        statusMarker.SetActive(true);
    }

    /// <summary>Accepts "overview", "standard" or "detail" from the host.</summary>
    public void SetDetailLevel(string level)
    {
        var scale = string.Equals(level, "detail", StringComparison.OrdinalIgnoreCase) ? 1f
            : string.Equals(level, "standard", StringComparison.OrdinalIgnoreCase) ? 0.75f
            : 0.52f;
        foreach (var station in stationMarkers.Values)
        {
            station.transform.localScale = Vector3.one * scale;
        }
    }

    private void EnsureWorld()
    {
        if (worldCamera == null)
        {
            var cameraObject = new GameObject("RailWorldCamera");
            worldCamera = cameraObject.AddComponent<Camera>();
            worldCamera.orthographic = true;
            worldCamera.orthographicSize = 14f;
            worldCamera.backgroundColor = new Color(0.94f, 0.97f, 1f, 1f);
            worldCamera.nearClipPlane = 0.01f;
            worldCamera.farClipPlane = 100f;
            cameraObject.transform.SetPositionAndRotation(
                new Vector3(0f, 30f, 0f),
                Quaternion.LookRotation(Vector3.down, Vector3.forward)
            );
        }

        var lightObject = new GameObject("RailWorldLight");
        var light = lightObject.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 0.8f;
        lightObject.transform.rotation = Quaternion.Euler(50f, -30f, 0f);

        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "RailWorldGround";
        ground.transform.localScale = new Vector3(4f, 1f, 4f);
        ground.GetComponent<Renderer>().material.color = new Color(0.9f, 0.94f, 0.98f, 1f);
        RemoveCollider(ground);

        statusMarker = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        statusMarker.name = "selected-station";
        statusMarker.transform.localScale = new Vector3(1.2f, 0.08f, 1.2f);
        statusMarker.GetComponent<Renderer>().material.color = new Color(1f, 0.62f, 0.1f, 0.9f);
        statusMarker.SetActive(false);
        RemoveCollider(statusMarker);
    }

    private GameObject CreateStationMarker(RailStation station, Color color)
    {
        var stationRoot = new GameObject("station::" + station.id);
        stationRoot.transform.position = WorldPoint(station.lat, station.lon) + Vector3.up * StationPlatformHeight;

        var platform = CreateStationPart(
            "platform",
            PrimitiveType.Cube,
            new Vector3(0.66f, StationPlatformHeight, 0.30f),
            Vector3.zero,
            new Color(0.10f, 0.16f, 0.25f, 1f),
            stationRoot.transform
        );
        platform.GetComponent<Renderer>().shadowCastingMode = ShadowCastingMode.Off;

        var iconSize = station.isMajor ? 0.22f : station.isTransfer ? 0.19f : 0.14f;
        if (station.isTransfer)
        {
            CreateStationPart(
                "transfer-ring",
                PrimitiveType.Cylinder,
                new Vector3(iconSize * 2.7f, 0.035f, iconSize * 2.7f),
                Vector3.up * 0.08f,
                Color.white,
                stationRoot.transform
            );
        }
        CreateStationPart(
            station.isTransfer ? "transfer-icon" : "station-icon",
            station.isMajor ? PrimitiveType.Cylinder : PrimitiveType.Sphere,
            new Vector3(iconSize * 2f, iconSize * 0.9f, iconSize * 2f),
            Vector3.up * (station.isTransfer ? 0.13f : 0.10f),
            color,
            stationRoot.transform
        );

        if (station.isMajor || station.isTransfer)
        {
            CreateStationLabel(station, stationRoot.transform);
        }
        return stationRoot;
    }

    private static GameObject CreateStationPart(
        string name,
        PrimitiveType type,
        Vector3 scale,
        Vector3 position,
        Color color,
        Transform parent
    )
    {
        var part = GameObject.CreatePrimitive(type);
        part.name = name;
        part.transform.SetParent(parent, false);
        part.transform.localPosition = position;
        part.transform.localScale = scale;
        var renderer = part.GetComponent<Renderer>();
        renderer.material.color = color;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        RemoveCollider(part);
        return part;
    }

    private void CreateStationLabel(RailStation station, Transform parent)
    {
        var label = new GameObject("label");
        label.transform.SetParent(parent, false);
        label.transform.localPosition = new Vector3(0f, 0.22f, 0.28f);
        // TextMesh faces the fixed top-down map camera and keeps Korean labels
        // independent from the native overlay/SwiftUI hierarchy.
        label.transform.localRotation = Quaternion.LookRotation(Vector3.up, Vector3.forward);
        var text = label.AddComponent<TextMesh>();
        text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
        text.text = string.IsNullOrEmpty(station.name) ? station.id : station.name;
        text.fontSize = 32;
        text.characterSize = 0.045f;
        text.anchor = TextAnchor.MiddleCenter;
        text.alignment = TextAlignment.Center;
        text.color = new Color(0.08f, 0.12f, 0.18f, 1f);
        var renderer = label.GetComponent<MeshRenderer>();
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = 2;
    }

    private GameObject CreateTrainMarker(string stableID)
    {
        var train = new GameObject("train::" + stableID);
        // The StreamingAssets SVG uses only rectangular pixels. Rendering its
        // declared rectangles as tiny cuboids avoids the unsupported optional
        // Vector Graphics package while preserving the bundled SVG design.
        var pixels = LoadPixelTrainRects();
        for (var carIndex = 0; carIndex < 2; carIndex++)
        {
            var car = new GameObject("car-" + (carIndex + 1));
            car.name = "car-" + (carIndex + 1);
            car.transform.SetParent(train.transform, false);
            car.transform.localPosition = new Vector3(0f, 0f, carIndex == 0 ? -0.54f : 0.54f);
            foreach (var pixel in pixels)
            {
                var part = GameObject.CreatePrimitive(PrimitiveType.Cube);
                part.name = "pixel-" + pixel.role;
                part.transform.SetParent(car.transform, false);
                part.transform.localPosition = new Vector3(
                    (8f - (pixel.y + pixel.height * 0.5f)) * PixelUnit,
                    0.05f + PixelLayerHeight(pixel.role),
                    (pixel.x + pixel.width * 0.5f - 16f) * PixelUnit
                );
                part.transform.localScale = new Vector3(
                    pixel.height * PixelUnit,
                    0.04f,
                    pixel.width * PixelUnit
                );
                part.GetComponent<Renderer>().material.color = pixel.color;
                RemoveCollider(part);
            }
        }
        return train;
    }

    private static float PixelLayerHeight(string role)
    {
        if (role == "outline") return 0f;
        if (role == "body") return 0.015f;
        return 0.03f;
    }

    private static void SetTrainAppearance(GameObject train, Color lineColor, Color statusColor)
    {
        foreach (var renderer in train.GetComponentsInChildren<Renderer>())
        {
            if (renderer.gameObject.name == "pixel-line")
            {
                renderer.material.color = lineColor;
            }
            else if (renderer.gameObject.name == "pixel-status")
            {
                renderer.material.color = statusColor;
            }
        }
    }

    private static List<PixelTrainRect> LoadPixelTrainRects()
    {
        if (pixelTrainRects != null)
        {
            return pixelTrainRects;
        }

        pixelTrainRects = new List<PixelTrainRect>();
        try
        {
            var svgPath = Path.Combine(Application.streamingAssetsPath, PixelTrainAssetName);
            var svg = File.ReadAllText(svgPath);
            var matches = Regex.Matches(
                svg,
                "<rect x=\"(?<x>[0-9.]+)\" y=\"(?<y>[0-9.]+)\" width=\"(?<width>[0-9.]+)\" height=\"(?<height>[0-9.]+)\" fill=\"(?<fill>#[0-9A-Fa-f]{6})\" data-role=\"(?<role>[a-z]+)\"\\s*/?>"
            );
            foreach (Match match in matches)
            {
                if (!float.TryParse(match.Groups["x"].Value, NumberStyles.Float, CultureInfo.InvariantCulture, out var x) ||
                    !float.TryParse(match.Groups["y"].Value, NumberStyles.Float, CultureInfo.InvariantCulture, out var y) ||
                    !float.TryParse(match.Groups["width"].Value, NumberStyles.Float, CultureInfo.InvariantCulture, out var width) ||
                    !float.TryParse(match.Groups["height"].Value, NumberStyles.Float, CultureInfo.InvariantCulture, out var height))
                {
                    continue;
                }
                pixelTrainRects.Add(new PixelTrainRect(x, y, width, height, ParseColor(match.Groups["fill"].Value), match.Groups["role"].Value));
            }
            pixelTrainLoadedFromSvg = pixelTrainRects.Count > 0;
        }
        catch (IOException)
        {
            // A visible minimal fallback keeps the map usable if an exported
            // Data folder was paired incorrectly. The normal path is the SVG.
        }

        if (pixelTrainRects.Count == 0)
        {
            pixelTrainRects.AddRange(DefaultPixelTrainRects());
        }
        return pixelTrainRects;
    }

    private static PixelTrainRect[] DefaultPixelTrainRects()
    {
        return new[] {
            new PixelTrainRect(1, 2, 30, 12, new Color(0.06f, 0.10f, 0.16f, 1f), "outline"),
            new PixelTrainRect(3, 4, 26, 8, Color.white, "body"),
            new PixelTrainRect(4, 5, 24, 2, Color.white, "line"),
            new PixelTrainRect(6, 8, 5, 2, new Color(0.28f, 0.78f, 0.96f, 1f), "window"),
            new PixelTrainRect(13, 8, 5, 2, new Color(0.28f, 0.78f, 0.96f, 1f), "window"),
            new PixelTrainRect(20, 8, 5, 2, new Color(0.28f, 0.78f, 0.96f, 1f), "window"),
            new PixelTrainRect(28, 5, 2, 2, new Color(0.10f, 0.65f, 0.36f, 1f), "status")
        };
    }

    private void CreateRouteMeshes(RailRouteShape[] shapes, Dictionary<string, Color> lineColors)
    {
        if (shapes == null)
        {
            return;
        }

        foreach (var shape in shapes)
        {
            if (shape == null || string.IsNullOrEmpty(shape.lineID) || shape.segments == null || routeMeshes.ContainsKey(shape.lineID))
            {
                continue;
            }

            var vertices = new List<Vector3>();
            var triangles = new List<int>();
            var vectorSegments = new List<RouteVectorSegment>();
            foreach (var sourceSegment in shape.segments)
            {
                if (sourceSegment == null || sourceSegment.Length < 2)
                {
                    continue;
                }

                for (var index = 1; index < sourceSegment.Length; index++)
                {
                    var first = sourceSegment[index - 1];
                    var second = sourceSegment[index];
                    if (first == null || second == null)
                    {
                        continue;
                    }

                    var start = WorldPoint(first.lat, first.lon) + Vector3.up * 0.03f;
                    var end = WorldPoint(second.lat, second.lon) + Vector3.up * 0.03f;
                    var direction = end - start;
                    if (direction.sqrMagnitude < 0.000001f)
                    {
                        continue;
                    }

                    vectorSegments.Add(new RouteVectorSegment(start, end));

                    var normal = Vector3.Cross(Vector3.up, direction.normalized) * 0.028f;
                    var baseIndex = vertices.Count;
                    vertices.Add(start + normal);
                    vertices.Add(start - normal);
                    vertices.Add(end + normal);
                    vertices.Add(end - normal);
                    triangles.Add(baseIndex);
                    triangles.Add(baseIndex + 1);
                    triangles.Add(baseIndex + 2);
                    triangles.Add(baseIndex + 2);
                    triangles.Add(baseIndex + 1);
                    triangles.Add(baseIndex + 3);
                }
            }

            if (vertices.Count == 0)
            {
                continue;
            }

            var routeObject = new GameObject("route::" + shape.lineID);
            var mesh = new Mesh { name = "route-mesh::" + shape.lineID, indexFormat = IndexFormat.UInt32 };
            mesh.SetVertices(vertices);
            mesh.SetTriangles(triangles, 0, true);
            mesh.RecalculateBounds();
            routeObject.AddComponent<MeshFilter>().sharedMesh = mesh;
            var renderer = routeObject.AddComponent<MeshRenderer>();
            renderer.material.color = lineColors.TryGetValue(shape.lineID, out var color)
                ? color
                : new Color(0.31f, 0.36f, 0.43f, 1f);
            routeMeshes[shape.lineID] = routeObject;
            routeSegmentsByLine[shape.lineID] = vectorSegments;
        }
    }

    private void ClearStationsAndRoutes()
    {
        foreach (var marker in stationMarkers.Values)
        {
            Destroy(marker);
        }
        stationMarkers.Clear();
        foreach (var route in routeMeshes.Values)
        {
            Destroy(route);
        }
        routeMeshes.Clear();
        routeSegmentsByLine.Clear();
    }

    private void FrameWorldCamera(RailStation[] stations)
    {
        if (worldCamera == null || stations == null || stations.Length == 0)
        {
            return;
        }

        var hasBounds = false;
        var bounds = new Bounds();
        foreach (var station in stations)
        {
            if (station == null || !IsValidCoordinate(station.lat, station.lon))
            {
                continue;
            }
            var point = WorldPoint(station.lat, station.lon);
            if (!hasBounds)
            {
                bounds = new Bounds(point, Vector3.zero);
                hasBounds = true;
            }
            else
            {
                bounds.Encapsulate(point);
            }
        }
        if (!hasBounds)
        {
            return;
        }

        var center = bounds.center;
        var aspect = Mathf.Max(0.45f, worldCamera.aspect);
        var verticalHalfExtent = bounds.size.z * 0.5f + 1.2f;
        var horizontalHalfExtent = bounds.size.x / (2f * aspect) + 1.2f;
        worldCamera.orthographicSize = Mathf.Max(4.5f, verticalHalfExtent, horizontalHalfExtent);
        worldCamera.transform.SetPositionAndRotation(
            new Vector3(center.x, 30f, center.z),
            Quaternion.LookRotation(Vector3.down, Vector3.forward)
        );
    }

    private bool TrySnapTrainToRoute(RailTrain train, out Vector3 snappedPosition, out Quaternion rotation)
    {
        snappedPosition = Vector3.zero;
        rotation = Quaternion.identity;
        if (train == null || string.IsNullOrEmpty(train.lineID) || !IsValidCoordinate(train.lat, train.lon) ||
            !routeSegmentsByLine.TryGetValue(train.lineID, out var segments) || segments.Count == 0)
        {
            return false;
        }

        var sourcePosition = WorldPoint(train.lat, train.lon) + Vector3.up * 0.03f;
        var nearestDistanceSquared = float.PositiveInfinity;
        var nearestDirection = Vector3.forward;
        foreach (var segment in segments)
        {
            var candidate = ClosestPointOnSegment(sourcePosition, segment.start, segment.end);
            var distanceSquared = (candidate - sourcePosition).sqrMagnitude;
            if (distanceSquared >= nearestDistanceSquared)
            {
                continue;
            }

            nearestDistanceSquared = distanceSquared;
            snappedPosition = candidate;
            nearestDirection = segment.end - segment.start;
        }

        if (nearestDistanceSquared > MaximumTrainSnapDistance * MaximumTrainSnapDistance ||
            nearestDirection.sqrMagnitude < 0.000001f)
        {
            return false;
        }

        snappedPosition.y = 0f;
        rotation = Quaternion.LookRotation(nearestDirection.normalized, Vector3.up);
        return true;
    }

    private static Vector3 ClosestPointOnSegment(Vector3 point, Vector3 start, Vector3 end)
    {
        var vector = end - start;
        var lengthSquared = vector.sqrMagnitude;
        if (lengthSquared < 0.000001f)
        {
            return start;
        }

        var progress = Mathf.Clamp01(Vector3.Dot(point - start, vector) / lengthSquared);
        return start + vector * progress;
    }

    private static bool IsValidCoordinate(double latitude, double longitude)
    {
        return !double.IsNaN(latitude) && !double.IsInfinity(latitude) &&
            !double.IsNaN(longitude) && !double.IsInfinity(longitude) &&
            latitude >= 33.0 && latitude <= 39.0 && longitude >= 124.0 && longitude <= 132.0;
    }

    private static bool IsReverseDirection(string direction)
    {
        return string.Equals(direction, "down", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(direction, "counterclockwise", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(direction, "하행", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(direction, "외선", StringComparison.OrdinalIgnoreCase);
    }

    private static Dictionary<string, Color> BuildLineColors(RailLine[] lines)
    {
        var output = new Dictionary<string, Color>();
        if (lines == null)
        {
            return output;
        }
        foreach (var line in lines)
        {
            if (line != null && !string.IsNullOrEmpty(line.id))
            {
                output[line.id] = ParseColor(line.colorHex);
            }
        }
        return output;
    }

    private static T Parse<T>(string json) where T : class
    {
        if (string.IsNullOrEmpty(json))
        {
            return null;
        }
        try
        {
            return JsonUtility.FromJson<T>(json);
        }
        catch (ArgumentException)
        {
            return null;
        }
    }

    private static RailRouteShape[] ParseRouteShapes(string json)
    {
        var shapesArray = JsonArrayValue(json, "routeShapes");
        if (string.IsNullOrEmpty(shapesArray))
        {
            return Array.Empty<RailRouteShape>();
        }

        var shapes = new List<RailRouteShape>();
        foreach (var shapeObject in JsonArrayItems(shapesArray))
        {
            var lineID = JsonStringValue(shapeObject, "lineID");
            var segmentsArray = JsonArrayValue(shapeObject, "segments");
            if (string.IsNullOrEmpty(lineID) || string.IsNullOrEmpty(segmentsArray))
            {
                continue;
            }

            var segments = new List<RailCoordinate[]>();
            foreach (var segmentArray in JsonArrayItems(segmentsArray))
            {
                var coordinates = new List<RailCoordinate>();
                foreach (var coordinateValue in JsonArrayItems(segmentArray))
                {
                    RailCoordinate coordinate = null;
                    if (coordinateValue.StartsWith("{", StringComparison.Ordinal))
                    {
                        if (JsonNumberValue(coordinateValue, "lat", out var latitude) &&
                            JsonNumberValue(coordinateValue, "lon", out var longitude))
                        {
                            coordinate = new RailCoordinate { lat = latitude, lon = longitude };
                        }
                    }
                    else if (coordinateValue.StartsWith("[", StringComparison.Ordinal))
                    {
                        var values = JsonArrayItems(coordinateValue);
                        if (values.Count >= 2 &&
                            double.TryParse(values[0], NumberStyles.Float, CultureInfo.InvariantCulture, out var latitude) &&
                            double.TryParse(values[1], NumberStyles.Float, CultureInfo.InvariantCulture, out var longitude))
                        {
                            coordinate = new RailCoordinate { lat = latitude, lon = longitude };
                        }
                    }
                    if (coordinate != null && IsValidCoordinate(coordinate.lat, coordinate.lon))
                    {
                        coordinates.Add(coordinate);
                    }
                }
                if (coordinates.Count >= 2)
                {
                    segments.Add(coordinates.ToArray());
                }
            }
            if (segments.Count > 0)
            {
                shapes.Add(new RailRouteShape { lineID = lineID, segments = segments.ToArray() });
            }
        }
        return shapes.ToArray();
    }

    private static string JsonArrayValue(string source, string key)
    {
        if (string.IsNullOrEmpty(source))
        {
            return null;
        }
        var keyIndex = source.IndexOf("\"" + key + "\"", StringComparison.Ordinal);
        if (keyIndex < 0)
        {
            return null;
        }
        var start = source.IndexOf('[', keyIndex);
        return start < 0 ? null : JsonEnclosedValue(source, start, '[', ']');
    }

    private static List<string> JsonArrayItems(string source)
    {
        var items = new List<string>();
        if (string.IsNullOrEmpty(source) || source[0] != '[')
        {
            return items;
        }
        for (var index = 1; index < source.Length - 1;)
        {
            while (index < source.Length - 1 && (char.IsWhiteSpace(source[index]) || source[index] == ','))
            {
                index++;
            }
            if (index >= source.Length - 1)
            {
                break;
            }
            if (source[index] == '[' || source[index] == '{')
            {
                var opening = source[index];
                var closing = opening == '[' ? ']' : '}';
                var enclosed = JsonEnclosedValue(source, index, opening, closing);
                if (string.IsNullOrEmpty(enclosed))
                {
                    break;
                }
                items.Add(enclosed);
                index += enclosed.Length;
                continue;
            }

            var end = index;
            while (end < source.Length - 1 && source[end] != ',')
            {
                end++;
            }
            items.Add(source.Substring(index, end - index).Trim());
            index = end + 1;
        }
        return items;
    }

    private static string JsonEnclosedValue(string source, int start, char opening, char closing)
    {
        var depth = 0;
        var inString = false;
        var escaped = false;
        for (var index = start; index < source.Length; index++)
        {
            var value = source[index];
            if (inString)
            {
                if (escaped)
                {
                    escaped = false;
                }
                else if (value == '\\')
                {
                    escaped = true;
                }
                else if (value == '"')
                {
                    inString = false;
                }
                continue;
            }
            if (value == '"')
            {
                inString = true;
            }
            else if (value == opening)
            {
                depth++;
            }
            else if (value == closing && --depth == 0)
            {
                return source.Substring(start, index - start + 1);
            }
        }
        return null;
    }

    private static string JsonStringValue(string source, string key)
    {
        var match = Regex.Match(source, "\\\"" + Regex.Escape(key) + "\\\"\\s*:\\s*\\\"(?<value>(?:\\\\.|[^\\\"])*)\\\"");
        return match.Success ? match.Groups["value"].Value : null;
    }

    private static bool JsonNumberValue(string source, string key, out double value)
    {
        var match = Regex.Match(source, "\\\"" + Regex.Escape(key) + "\\\"\\s*:\\s*(?<value>-?[0-9]+(?:\\.[0-9]+)?)");
        return double.TryParse(match.Groups["value"].Value, NumberStyles.Float, CultureInfo.InvariantCulture, out value);
    }

    private static Vector3 WorldPoint(double latitude, double longitude)
    {
        return new Vector3((float)((longitude - 127.0) * 18.0), 0f, (float)((37.5 - latitude) * 18.0));
    }

    private static Color ParseColor(string hex)
    {
        Color color;
        return !string.IsNullOrEmpty(hex) && ColorUtility.TryParseHtmlString(hex, out color)
            ? color
            : new Color(0.31f, 0.36f, 0.43f, 1f);
    }

    private static Color StatusColor(string status)
    {
        if (string.Equals(status, "realTime", StringComparison.OrdinalIgnoreCase)) return new Color(0.1f, 0.65f, 0.36f, 1f);
        if (string.Equals(status, "scheduleEstimate", StringComparison.OrdinalIgnoreCase)) return new Color(1f, 0.58f, 0.1f, 1f);
        return new Color(0.45f, 0.48f, 0.54f, 1f);
    }

    private static void RemoveCollider(GameObject objectWithCollider)
    {
        var collider = objectWithCollider.GetComponent<Collider>();
        if (collider != null)
        {
            Destroy(collider);
        }
    }

    private static void NativeHostEvent(string eventName)
    {
#if UNITY_IOS && !UNITY_EDITOR
        TaptionTrainRailWorldEvent(eventName);
#endif
    }

#if UNITY_IOS && !UNITY_EDITOR
    [System.Runtime.InteropServices.DllImport("__Internal")]
    private static extern void TaptionTrainRailWorldEvent(string eventName);
#endif
}
