using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Source-backed physical context for the rail world.
///
/// The payload is a corridor-sized reduction of Natural Earth physical
/// vectors.  A cropped SRTM-derived Natural Earth relief texture gives the
/// tourist-map feel; coast, rivers, lakes, and named elevation points remain
/// vector features so the railway never has to be baked into a picture.
/// </summary>
public sealed class KoreaTerrainLayer : MonoBehaviour
{
    private const string PayloadResource = "Map/korea-natural-earth-terrain-2026-08-16";
    private const string ReliefResource = "Map/korea-relief-srtm-natural-earth-2026-08-16";
    private const string SpriteShaderResource = "RailWorldSprite";
    private const string RouteShaderResource = "RailScreenSpaceLine";
    private const string ReliefRootName = "Korea physical terrain (Natural Earth)";
    private const int MaximumMountainMarkers = 24;

    [Serializable]
    private sealed class Payload
    {
        public string source;
        public string sourceURL;
        public string license;
        public BBox bbox;
        public TerrainFeature[] land;
        public TerrainFeature[] coastline;
        public TerrainFeature[] lakes;
        public TerrainFeature[] rivers;
        public Mountain[] mountains;
    }

    [Serializable]
    private sealed class BBox
    {
        public double minLon;
        public double minLat;
        public double maxLon;
        public double maxLat;
    }

    [Serializable]
    private sealed class TerrainFeature
    {
        public string name;
        public Ring[] rings;
    }

    [Serializable]
    private sealed class Ring
    {
        public Point[] points;
    }

    [Serializable]
    private sealed class Point
    {
        public double lat;
        public double lon;
    }

    [Serializable]
    private sealed class Mountain
    {
        public string name;
        public float elevation;
        public double lat;
        public double lon;
    }

    private Camera worldCamera;
    private Transform root;
    private Transform mountainRoot;
    private GameObject reliefPlane;
    private Material reliefMaterial;
    private Material coastlineMaterial;
    private Material lakeMaterial;
    private Material riverMaterial;
    private Material mountainMaterial;
    private Font labelFont;
    private bool rebuilt;
    private BBox bbox;
    private readonly List<GameObject> mountainMarkers = new List<GameObject>();
    private float lastMountainLodOrthographicSize = -1f;

    public void Rebuild()
    {
        if (rebuilt) return;
        ResolveCamera();
        var payloadAsset = Resources.Load<TextAsset>(PayloadResource);
        if (payloadAsset == null)
        {
            Debug.LogWarning("[TERRAINMAP1] missing Natural Earth terrain payload");
            return;
        }

        Payload payload;
        try
        {
            payload = JsonUtility.FromJson<Payload>(payloadAsset.text);
        }
        catch (ArgumentException exception)
        {
            Debug.LogWarning("[TERRAINMAP1] invalid terrain payload: " + exception.Message);
            return;
        }
        if (payload == null || payload.bbox == null) return;
        bbox = payload.bbox;
        EnsureRoot();

        CreateReliefPlane();
        CreateVectorLayer("coastline", payload.coastline, CoastlineMaterial, 0.006f, -18);
        CreateVectorLayer("rivers", payload.rivers, RiverMaterial, 0.007f, -17);
        CreateVectorLayer("lakes", payload.lakes, LakeMaterial, 0.0075f, -17);
        CreateMountainMarkers(payload.mountains);
        rebuilt = true;
        UpdateMountainLOD();
        Debug.Log(string.Format(
            "[TERRAINMAP1] ready source={0} coast={1} rivers={2} lakes={3} mountains={4}",
            payload.source,
            Count(payload.coastline),
            Count(payload.rivers),
            Count(payload.lakes),
            Count(payload.mountains)));
    }

    private void Awake()
    {
        ResolveCamera();
    }

    private void LateUpdate()
    {
        if (!rebuilt) return;
        ResolveCamera();
        UpdateMountainLOD();
    }

    private void ResolveCamera()
    {
        if (worldCamera != null) return;
        var named = GameObject.Find("RailWorldCamera");
        worldCamera = named == null ? Camera.main : named.GetComponent<Camera>();
    }

    private void EnsureRoot()
    {
        if (root != null) return;
        var existing = transform.Find(ReliefRootName);
        root = existing != null ? existing : new GameObject(ReliefRootName).transform;
        root.SetParent(transform, false);
    }

    private void CreateReliefPlane()
    {
        var texture = Resources.Load<Texture2D>(ReliefResource);
        var shader = Resources.Load<Shader>(SpriteShaderResource);
        if (texture == null || shader == null || bbox == null) return;

        var width = (float)(bbox.maxLon - bbox.minLon) * 18f;
        var depth = (float)(bbox.maxLat - bbox.minLat) * 18f;
        var center = RailWorldBridge.WorldPoint(
            (bbox.minLat + bbox.maxLat) * 0.5d,
            (bbox.minLon + bbox.maxLon) * 0.5d);

        reliefPlane = new GameObject("natural-earth-srtm-relief");
        reliefPlane.transform.SetParent(root, false);
        reliefPlane.transform.position = new Vector3(center.x, 0.0007f, center.z);
        reliefPlane.transform.localScale = new Vector3(width / 10f, 1f, depth / 10f);
        reliefPlane.AddComponent<MeshFilter>().sharedMesh = RailVehicleMeshFactory.StaticMesh(PrimitiveType.Plane);
        var renderer = reliefPlane.AddComponent<MeshRenderer>();
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = -30;

        reliefMaterial = new Material(shader)
        {
            name = "Natural Earth SRTM relief (Runtime)",
            mainTexture = texture,
            color = new Color(0.92f, 0.94f, 0.88f, 0.46f),
            enableInstancing = true,
            renderQueue = 1995
        };
        // The source raster is north-up while Unity's Plane starts at v=0 on
        // the south edge.  Flip only UVs; world coordinates remain untouched.
        reliefMaterial.mainTextureScale = new Vector2(1f, -1f);
        reliefMaterial.mainTextureOffset = new Vector2(0f, 1f);
        texture.filterMode = FilterMode.Bilinear;
        texture.wrapMode = TextureWrapMode.Clamp;
        renderer.sharedMaterial = reliefMaterial;
    }

    private void CreateVectorLayer(
        string layerID,
        TerrainFeature[] features,
        Material material,
        float height,
        int sortingOrder)
    {
        if (features == null || material == null) return;
        var sourceSegments = new List<IList<Vector3>>();
        for (var featureIndex = 0; featureIndex < features.Length; featureIndex++)
        {
            var feature = features[featureIndex];
            if (feature == null || feature.rings == null) continue;
            for (var ringIndex = 0; ringIndex < feature.rings.Length; ringIndex++)
            {
                var source = feature.rings[ringIndex]?.points;
                if (source == null || source.Length < 2) continue;
                var segment = new List<Vector3>(source.Length);
                for (var pointIndex = 0; pointIndex < source.Length; pointIndex++)
                {
                    var point = source[pointIndex];
                    if (point == null) continue;
                    var world = RailWorldBridge.WorldPoint(point.lat, point.lon);
                    segment.Add(new Vector3(world.x, height, world.z));
                }
                if (segment.Count > 1) sourceSegments.Add(segment);
            }
        }
        var build = RailRouteMeshBuilder.Build(sourceSegments, "terrain::" + layerID);
        if (!build.IsValid) return;

        var layer = new GameObject("terrain-" + layerID);
        layer.transform.SetParent(root, false);
        layer.AddComponent<MeshFilter>().sharedMesh = build.mesh;
        var renderer = layer.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = sortingOrder;
    }

    private void CreateMountainMarkers(Mountain[] mountains)
    {
        if (mountains == null || mountains.Length == 0) return;
        mountainRoot = new GameObject("named mountain markers").transform;
        mountainRoot.SetParent(root, false);
        labelFont = Resources.Load<Font>("Fonts/NotoSansKR-Regular");
        for (var index = 0; index < mountains.Length && index < MaximumMountainMarkers; index++)
        {
            var mountain = mountains[index];
            if (mountain == null || !IsValidCoordinate(mountain.lat, mountain.lon)) continue;
            var position = RailWorldBridge.WorldPoint(mountain.lat, mountain.lon);
            var marker = new GameObject("mountain::" + index.ToString("00"));
            marker.transform.SetParent(mountainRoot, false);
            marker.transform.position = position + Vector3.up * 0.012f;
            marker.AddComponent<MeshFilter>().sharedMesh = TriangleMesh();
            var renderer = marker.AddComponent<MeshRenderer>();
            renderer.sharedMaterial = MountainMaterial;
            renderer.shadowCastingMode = ShadowCastingMode.Off;
            renderer.receiveShadows = false;
            renderer.sortingOrder = -14;

            if (!string.IsNullOrWhiteSpace(mountain.name))
            {
                var label = new GameObject("mountain-label");
                label.transform.SetParent(marker.transform, false);
                label.transform.localPosition = new Vector3(0f, 0.01f, 0.18f);
                var text = label.AddComponent<TextMesh>();
                text.text = mountain.name;
                text.anchor = TextAnchor.MiddleCenter;
                text.alignment = TextAlignment.Center;
                text.fontSize = 22;
                text.characterSize = 0.08f;
                text.color = new Color(0.18f, 0.24f, 0.20f, 0.9f);
                text.font = labelFont;
                if (labelFont != null) label.GetComponent<MeshRenderer>().sharedMaterial = labelFont.material;
            }
            mountainMarkers.Add(marker);
        }
    }

    private void UpdateMountainLOD()
    {
        if (worldCamera == null || mountainRoot == null) return;
        var orthographicSize = worldCamera.orthographicSize;
        // Mountain LOD is zoom-only. The map can pan at the display rate
        // without recomputing four marker transforms or label scales.
        if (lastMountainLodOrthographicSize >= 0f &&
            Mathf.Abs(orthographicSize - lastMountainLodOrthographicSize) < 0.0005f)
        {
            return;
        }
        lastMountainLodOrthographicSize = orthographicSize;
        var visible = orthographicSize >= 0.8f;
        mountainRoot.gameObject.SetActive(visible);
        if (!visible) return;
        var worldUnitsPerPixel = (worldCamera.orthographicSize * 2f) /
            Mathf.Max(1f, worldCamera.pixelHeight);
        var iconSize = Mathf.Clamp(worldUnitsPerPixel * 18f, 0.10f, 0.32f);
        for (var index = 0; index < mountainMarkers.Count; index++)
        {
            var marker = mountainMarkers[index];
            if (marker == null) continue;
            marker.transform.localScale = new Vector3(iconSize, 1f, iconSize * 0.82f);
            if (marker.transform.childCount == 0) continue;
            var label = marker.transform.GetChild(0);
            label.localScale = Vector3.one * Mathf.Max(0.6f, worldUnitsPerPixel * 13f);
            label.rotation = Quaternion.identity;
        }
    }

    private static Mesh TriangleMesh()
    {
        var mesh = new Mesh { name = "tourist-mountain-marker" };
        mesh.vertices = new[]
        {
            new Vector3(-0.5f, 0f, -0.5f),
            new Vector3(0f, 0f, 0.5f),
            new Vector3(0.5f, 0f, -0.5f)
        };
        mesh.triangles = new[] { 0, 1, 2 };
        mesh.RecalculateBounds();
        return mesh;
    }

    private Material CoastlineMaterial => coastlineMaterial ??
        (coastlineMaterial = CreateLineMaterial(new Color(0.30f, 0.43f, 0.40f, 0.62f), 1.2f));

    private Material RiverMaterial => riverMaterial ??
        (riverMaterial = CreateLineMaterial(new Color(0.25f, 0.60f, 0.77f, 0.66f), 1.4f));

    private Material LakeMaterial => lakeMaterial ??
        (lakeMaterial = CreateLineMaterial(new Color(0.25f, 0.60f, 0.77f, 0.58f), 1.1f));

    private Material MountainMaterial
    {
        get
        {
            if (mountainMaterial != null) return mountainMaterial;
            var shader = Resources.Load<Shader>("RailWorldUnlit");
            if (shader == null) return null;
            mountainMaterial = new Material(shader)
            {
                name = "Natural Earth mountain marker (Runtime)",
                color = new Color(0.33f, 0.43f, 0.29f, 0.82f),
                enableInstancing = true,
                renderQueue = 1999
            };
            return mountainMaterial;
        }
    }

    private static Material CreateLineMaterial(Color color, float widthPixels)
    {
        var shader = Resources.Load<Shader>(RouteShaderResource);
        if (shader == null) return null;
        var material = new Material(shader)
        {
            name = "Natural Earth physical vector (Runtime)",
            color = color,
            enableInstancing = true
        };
        material.SetFloat("_LineWidthPixels", widthPixels);
        return material;
    }

    private static bool IsValidCoordinate(double latitude, double longitude)
    {
        return latitude >= -90d && latitude <= 90d && longitude >= -180d && longitude <= 180d;
    }

    private static int Count<T>(T[] value)
    {
        return value == null ? 0 : value.Length;
    }
}
