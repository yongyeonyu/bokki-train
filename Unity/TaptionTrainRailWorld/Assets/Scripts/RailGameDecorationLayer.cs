using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Lightweight, deterministic game decoration for the paper map.
///
/// This layer is deliberately data-agnostic: the bridge can provide station and
/// route positions through <see cref="SetExclusionPoints"/> and the layer will
/// place a small, pooled set of wayfinding props in the remaining map space.
/// Props are decorative only; they render below rails and station tokens and are
/// hidden at deep zoom so they never compete with labels or live trains.
/// </summary>
public sealed class RailGameDecorationLayer : MonoBehaviour
{
    [Header("Placement")]
    [Min(0)] public int maximumProps = 12;
    public Bounds mapBounds = new Bounds(Vector3.zero, new Vector3(64f, 0f, 64f));
    [Min(0.1f)] public float exclusionRadius = 0.75f;
    [Min(0.1f)] public float minimumSpacing = 1.15f;
    public int randomSeed = 11001;

    [Header("Screen LOD")]
    [Min(0f)] public float hideAtOrthographicSize = 1.25f;
    [Min(0f)] public float fadeStartOrthographicSize = 8f;
    [Min(0f)] public float overviewWorldSpan = 1.05f;
    [Range(0f, 1f)] public float opacity = 0.56f;

    private const string PropsResource = "Art/Generated/DotParkPatch-choice3-v1";
    private const string SpriteShaderResource = "RailWorldSprite";
    private const string ChildRootName = "Game Map Decorations";

    private readonly List<Vector3> exclusionPoints = new List<Vector3>();
    private readonly List<GameObject> pooledProps = new List<GameObject>();
    private Camera worldCamera;
    private Material sharedMaterial;
    private Texture2D propTexture;
    private Transform propRoot;
    private bool populated;
    private float lastLodOrthographicSize = -1f;

    /// <summary>
    /// Set the station/route positions before calling Populate. Values are in
    /// the same world plane as the rail vectors (x/z); y is ignored for tests.
    /// </summary>
    public void SetExclusionPoints(IList<Vector3> points)
    {
        exclusionPoints.Clear();
        if (points == null) return;
        for (var i = 0; i < points.Count; i++)
        {
            var point = points[i];
            point.y = 0f;
            exclusionPoints.Add(point);
        }
        if (populated) Populate();
    }

    /// <summary>Creates the deterministic pooled decorations once.</summary>
    public void Populate()
    {
        EnsureRootAndMaterial();
        if (propRoot == null || sharedMaterial == null) return;

        // Populate can be called again after the native dataset refreshes the
        // exclusion points. Force one LOD pass so newly pooled props inherit
        // the current zoom visibility instead of the previous cache state.
        lastLodOrthographicSize = -1f;

        for (var i = 0; i < pooledProps.Count; i++)
        {
            if (pooledProps[i] != null) DestroyRailObject(pooledProps[i]);
        }
        pooledProps.Clear();

        var random = new System.Random(randomSeed);
        var accepted = new List<Vector3>();
        var attempts = Mathf.Max(maximumProps * 18, 12);
        for (var attempt = 0; attempt < attempts && accepted.Count < maximumProps; attempt++)
        {
            var candidate = new Vector3(
                Mathf.Lerp(mapBounds.min.x, mapBounds.max.x, (float)random.NextDouble()),
                0.012f,
                Mathf.Lerp(mapBounds.min.z, mapBounds.max.z, (float)random.NextDouble()));
            if (!IsValid(candidate, accepted)) continue;

            accepted.Add(candidate);
            var prop = CreateProp(accepted.Count - 1, candidate, random);
            if (prop != null) pooledProps.Add(prop);
        }

        populated = true;
        UpdateLOD();
    }

    private void Awake()
    {
        ResolveWorldCamera();
        EnsureRootAndMaterial();
    }

    private void OnEnable()
    {
        ResolveWorldCamera();
        if (!populated) Populate();
    }

    private void LateUpdate()
    {
        ResolveWorldCamera();
        UpdateLOD();
    }

    // The Unity-as-a-Library surface owns a deliberately untagged camera so it
    // cannot conflict with the Swift host. Resolve that named camera before
    // falling back to Camera.main; otherwise decoration LOD would stay active
    // forever and could crowd close station labels.
    private void ResolveWorldCamera()
    {
        if (worldCamera != null) return;
        worldCamera = Camera.main;
        if (worldCamera != null) return;
        var railCamera = GameObject.Find("RailWorldCamera");
        worldCamera = railCamera == null ? null : railCamera.GetComponent<Camera>();
    }

    private void EnsureRootAndMaterial()
    {
        if (propRoot == null)
        {
            var existing = transform.Find(ChildRootName);
            propRoot = existing != null ? existing : new GameObject(ChildRootName).transform;
            propRoot.SetParent(transform, false);
        }
        if (sharedMaterial != null) return;

        propTexture = Resources.Load<Texture2D>(PropsResource);
        var shader = Resources.Load<Shader>(SpriteShaderResource) ?? Shader.Find("Unlit/Transparent");
        if (propTexture == null || shader == null) return;
        sharedMaterial = new Material(shader) { name = "Rail Game Wayfinding Props (Runtime)", enableInstancing = true };
        sharedMaterial.mainTexture = propTexture;
        sharedMaterial.color = new Color(1f, 1f, 1f, opacity);
    }

    private bool IsValid(Vector3 candidate, IList<Vector3> accepted)
    {
        var radiusSquared = exclusionRadius * exclusionRadius;
        for (var i = 0; i < exclusionPoints.Count; i++)
        {
            if (FlatDistanceSquared(candidate, exclusionPoints[i]) < radiusSquared) return false;
        }
        var spacingSquared = minimumSpacing * minimumSpacing;
        for (var i = 0; i < accepted.Count; i++)
        {
            if (FlatDistanceSquared(candidate, accepted[i]) < spacingSquared) return false;
        }
        return true;
    }

    private GameObject CreateProp(int index, Vector3 position, System.Random random)
    {
        var prop = GameObject.CreatePrimitive(PrimitiveType.Quad);
        prop.name = "wayfinding-prop::" + index.ToString("00");
        prop.transform.SetParent(propRoot, false);
        prop.transform.localPosition = position;
        prop.transform.localRotation = Quaternion.Euler(90f, 0f, 0f);
        var worldSpan = Mathf.Lerp(overviewWorldSpan * 0.72f, overviewWorldSpan * 1.18f, (float)random.NextDouble());
        prop.transform.localScale = new Vector3(worldSpan, worldSpan, 1f);

        var meshRenderer = prop.GetComponent<MeshRenderer>();
        meshRenderer.sharedMaterial = sharedMaterial;
        meshRenderer.shadowCastingMode = ShadowCastingMode.Off;
        meshRenderer.receiveShadows = false;
        meshRenderer.sortingOrder = -8;
        var collider = prop.GetComponent<Collider>();
        if (collider != null) DestroyRailObject(collider);
        return prop;
    }

    private void UpdateLOD()
    {
        if (worldCamera == null || sharedMaterial == null) return;
        var size = worldCamera.orthographicSize;
        // Decoration visibility and alpha are zoom-only. Skip the shared
        // material write and pooled-object SetActive loop while panning.
        if (lastLodOrthographicSize >= 0f &&
            Mathf.Abs(size - lastLodOrthographicSize) < 0.0005f)
        {
            return;
        }
        lastLodOrthographicSize = size;
        var visible = size > hideAtOrthographicSize;
        var fade = Mathf.InverseLerp(hideAtOrthographicSize, fadeStartOrthographicSize, size);
        var color = sharedMaterial.color;
        color.a = opacity * fade;
        sharedMaterial.color = color;
        for (var i = 0; i < pooledProps.Count; i++)
        {
            if (pooledProps[i] != null) pooledProps[i].SetActive(visible && color.a > 0.01f);
        }
    }

    private static float FlatDistanceSquared(Vector3 a, Vector3 b)
    {
        var dx = a.x - b.x;
        var dz = a.z - b.z;
        return dx * dx + dz * dz;
    }

    private static void DestroyRailObject(UnityEngine.Object target)
    {
        if (target == null) return;
        if (Application.isPlaying) Destroy(target);
        else DestroyImmediate(target);
    }
}
