using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Lightweight two-car map token used by the Unity 2D rail world.  The factual
/// route tangent still owns position and heading; this factory only supplies a
/// screen-readable sprite plus small route/status colour layers.
/// </summary>
public static class RailVehicleMeshFactory
{
    public const float TwoCarLength = 2.55f;

    private static Mesh unitBox;
    private static Mesh unitQuad;
    private static Mesh unitCylinder;
    private static Shader railWorldShader;
    private static Shader railWorldSpriteShader;
    private static Mesh beveledBody;
    private static Material generatedTrainArtMaterial;
    private static Texture2D generatedTrainArtTexture;
    private static readonly System.Collections.Generic.Dictionary<Color32, Material> generatedTrainArtMaterialsByColor =
        new System.Collections.Generic.Dictionary<Color32, Material>();
    private static readonly System.Collections.Generic.Dictionary<Color32, Material> materialsByColor =
        new System.Collections.Generic.Dictionary<Color32, Material>();

    public static GameObject CreateTwoCar(string stableID, Color lineColor, Color statusColor)
    {
        var train = new GameObject("train::" + stableID);
        // Retain stable car/joint transforms for direction and articulation
        // contracts while rendering one coherent dot-art silhouette.  Empty
        // transforms are effectively free and avoid the former 30+ renderer
        // cost per live vehicle.
        CreateAnchor(train.transform, "car-1", -0.62f);
        CreateAnchor(train.transform, "car-2", 0.62f);
        CreateAnchor(train.transform, "articulation", 0f);
        AddGeneratedTrainArt(train.transform, lineColor);

        var stripe = new GameObject("vehicle-stripe");
        stripe.transform.SetParent(train.transform, false);
        stripe.transform.localPosition = new Vector3(0f, 0.095f, 0.02f);
        stripe.transform.localScale = new Vector3(0.105f, 1f, 1.72f);
        stripe.AddComponent<MeshFilter>().sharedMesh = UnitQuad;
        var stripeRenderer = stripe.AddComponent<MeshRenderer>();
        stripeRenderer.sharedMaterial = MaterialFor(new Color(lineColor.r, lineColor.g, lineColor.b, 0.94f));
        stripeRenderer.shadowCastingMode = ShadowCastingMode.Off;
        stripeRenderer.receiveShadows = false;
        stripeRenderer.sortingOrder = 13;

        var status = new GameObject("vehicle-status");
        status.transform.SetParent(train.transform, false);
        status.transform.localPosition = new Vector3(0f, 0.10f, -1.05f);
        status.transform.localScale = new Vector3(0.18f, 0.012f, 0.18f);
        status.AddComponent<MeshFilter>().sharedMesh = UnitCylinder;
        var statusRenderer = status.AddComponent<MeshRenderer>();
        statusRenderer.sharedMaterial = MaterialFor(statusColor);
        statusRenderer.shadowCastingMode = ShadowCastingMode.Off;
        statusRenderer.receiveShadows = false;
        statusRenderer.sortingOrder = 14;
        return train;
    }

    private static void CreateAnchor(Transform parent, string name, float longitudinalOffset)
    {
        var anchor = new GameObject(name);
        anchor.transform.SetParent(parent, false);
        anchor.transform.localPosition = new Vector3(0f, 0f, longitudinalOffset);
    }

    public static void ApplyColors(GameObject train, Color lineColor, Color statusColor)
    {
        foreach (var renderer in train.GetComponentsInChildren<Renderer>())
        {
            if (renderer.gameObject.name == "vehicle-stripe" || renderer.gameObject.name == "overview-stripe")
            {
                renderer.sharedMaterial = MaterialFor(lineColor);
            }
            else if (renderer.gameObject.name == "vehicle-art-decal")
            {
                renderer.sharedMaterial = GeneratedTrainArtMaterialFor(lineColor);
            }
            else if (renderer.gameObject.name == "vehicle-status" || renderer.gameObject.name == "overview-status")
            {
                renderer.sharedMaterial = MaterialFor(statusColor);
            }
        }
    }

    /// <summary>
    /// At network overview, rendering every roof sensor and bogie turns a
    /// live metropolitan feed into visual noise. Keep the same moving two-car
    /// train root, but switch to a compact, high-contrast twin-car token.
    /// </summary>
    public static void SetCompactPresentation(GameObject train, bool compact)
    {
        if (train == null) return;
        // One sprite silhouette is retained at every zoom; LOD only changes
        // admission and screen footprint, never the train design.
        var sprite = train.transform.Find("vehicle-art-decal");
        if (sprite != null && !sprite.gameObject.activeSelf) sprite.gameObject.SetActive(true);
    }

    /// <summary>Returns the cached material used by static rail geometry.</summary>
    public static Material SharedMaterial(Color color)
    {
        return MaterialFor(color);
    }

    /// <summary>
    /// Runtime-generated geometry used by the rail map. This deliberately
    /// avoids GameObject.CreatePrimitive: Unity may strip its collider types
    /// from an iOS-as-a-Library build even though only the visual mesh is used.
    /// </summary>
    public static Mesh StaticMesh(PrimitiveType type)
    {
        switch (type)
        {
            case PrimitiveType.Plane:
                return UnitQuad;
            case PrimitiveType.Cylinder:
            case PrimitiveType.Sphere:
                return UnitCylinder;
            default:
                return UnitBox;
        }
    }

    /// <summary>Returns the exact multiplier that keeps two cars at the requested point size.</summary>
    public static float WorldUnitsPerPoint(Camera camera)
    {
        if (camera == null || !camera.orthographic)
        {
            return 1f;
        }
        // Screen.height is physical pixels on iOS. Screen.dpi is not reliable
        // on every device, therefore the three-pixel fallback matches modern
        // Retina iPhones conservatively rather than allowing a too-small token.
        var pixelsPerPoint = Screen.dpi > 0f
            ? Mathf.Clamp(Screen.dpi / 163f, 1f, 3.5f)
            : 3f;
        var pixelHeight = camera.pixelHeight > 0
            ? camera.pixelHeight
            : (Screen.height > 0 ? Screen.height : 1080);
        var pointsHigh = Mathf.Max(1f, pixelHeight / pixelsPerPoint);
        return Mathf.Max(0.000001f, camera.orthographicSize * 2f / pointsHigh);
    }

    public static float ScreenFixedScale(Camera camera, float screenPoints)
    {
        return ScreenFixedScale(camera, screenPoints, TwoCarLength);
    }

    /// <summary>
    /// Converts a requested point footprint into a scale for any authored
    /// world-space token.  Stations use this as well as trains so zoom cannot
    /// make an icon cover the map.
    /// </summary>
    public static float ScreenFixedScale(Camera camera, float screenPoints, float authoredWorldSpan)
    {
        return Mathf.Max(0.001f, screenPoints * WorldUnitsPerPoint(camera) / Mathf.Max(0.0001f, authoredWorldSpan));
    }

    private static void AddGeneratedTrainArt(Transform parent, Color lineColor)
    {
        var material = GeneratedTrainArtMaterialFor(lineColor);
        if (material == null)
        {
            return;
        }

        // One transparent, app-owned top-down sprite replaces the previous
        // tactical 3D stack.  Position and rotation remain route-derived.
        var decal = new GameObject("vehicle-art-decal");
        decal.transform.SetParent(parent, false);
        decal.transform.localPosition = new Vector3(0f, 0.085f, 0f);
        decal.transform.localRotation = Quaternion.Euler(0f, 90f, 0f);
        decal.transform.localScale = new Vector3(TwoCarLength, 1f, 0.82f);
        decal.AddComponent<MeshFilter>().sharedMesh = UnitQuad;
        var renderer = decal.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = 12;
    }

    private static void CreateCar(
        Transform parent,
        string name,
        float longitudinalOffset,
        Color lineColor,
        Color statusColor,
        bool frontCab
    )
    {
        var car = new GameObject(name);
        car.transform.SetParent(parent, false);
        car.transform.localPosition = new Vector3(0f, 0f, longitudinalOffset);

        AddPart(car.transform, "vehicle-body", BodyMesh, new Vector3(0f, 0.23f, 0f), Vector3.one, new Color(0.80f, 0.87f, 0.93f, 1f));
        AddPart(car.transform, "vehicle-roof", UnitBox, new Vector3(0f, 0.47f, 0f), new Vector3(0.26f, 0.035f, 1.02f), new Color(0.06f, 0.12f, 0.20f, 1f));
        AddPart(car.transform, "vehicle-stripe", UnitBox, new Vector3(0f, 0.49f, 0f), new Vector3(0.11f, 0.025f, 0.92f), lineColor);
        AddPart(car.transform, "vehicle-roof-sensor", UnitCylinder, new Vector3(0f, 0.53f, 0f), new Vector3(0.07f, 0.035f, 0.18f), new Color(0.28f, 0.74f, 0.82f, 1f));

        // The map camera is an oblique orthographic view, so the train must
        // communicate its orientation from its sides as well as its roof.
        // These shallow panels are part of the same authored 2-car mesh (no
        // angle-specific sprites) and remain readable when the route turns.
        var sidePanel = new Color(0.16f, 0.23f, 0.31f, 1f);
        foreach (var side in new[] { -1f, 1f })
        {
            AddPart(car.transform, "vehicle-side-panel", UnitBox,
                new Vector3(side * 0.267f, 0.27f, 0f),
                new Vector3(0.018f, 0.15f, 0.90f), sidePanel);
            AddPart(car.transform, "vehicle-side-stripe", UnitBox,
                new Vector3(side * 0.278f, 0.31f, 0f),
                new Vector3(0.012f, 0.065f, 0.86f), lineColor);
            // Four windows make the longitudinal direction legible even when
            // a train is nearly broadside to the camera.
            foreach (var windowOffset in new[] { -0.32f, -0.10f, 0.13f, 0.35f })
            {
                AddPart(car.transform, "vehicle-side-window", UnitBox,
                    new Vector3(side * 0.281f, 0.39f, windowOffset),
                    new Vector3(0.010f, 0.095f, 0.15f), new Color(0.04f, 0.22f, 0.38f, 1f));
            }
        }

        // Top glazing is readable in the fixed isometric/top-down rail world.
        foreach (var offset in new[] { -0.28f, 0f, 0.28f })
        {
            AddPart(car.transform, "vehicle-window", UnitBox, new Vector3(0f, 0.505f, offset), new Vector3(0.20f, 0.018f, 0.18f), new Color(0.05f, 0.28f, 0.48f, 1f));
        }
        var cabOffset = frontCab ? -0.46f : 0.46f;
        AddPart(car.transform, "vehicle-cab", BodyMesh, new Vector3(0f, 0.50f, cabOffset), new Vector3(0.82f, 0.18f, 0.22f), new Color(0.04f, 0.11f, 0.18f, 1f));
        AddPart(car.transform, "vehicle-status", UnitBox, new Vector3(0f, 0.53f, cabOffset + (frontCab ? -0.08f : 0.08f)), new Vector3(0.08f, 0.025f, 0.05f), statusColor);

        // A thin end cap and two lamps give the leading/trailing ends a
        // stable silhouette. The sign/status material remains the caller's
        // status color, so ApplyColors continues to work unchanged.
        var end = frontCab ? -0.505f : 0.505f;
        AddPart(car.transform, "vehicle-end-cap", UnitBox,
            new Vector3(0f, 0.25f, end), new Vector3(0.46f, 0.24f, 0.018f), new Color(0.05f, 0.10f, 0.16f, 1f));
        AddPart(car.transform, "vehicle-front-window", UnitBox,
            new Vector3(0f, 0.38f, end + (frontCab ? -0.012f : 0.012f)),
            new Vector3(0.29f, 0.10f, 0.012f), new Color(0.04f, 0.28f, 0.46f, 1f));
        foreach (var lampX in new[] { -0.13f, 0.13f })
        {
            AddPart(car.transform, "vehicle-status-lamp", UnitBox,
                new Vector3(lampX, 0.24f, end + (frontCab ? -0.024f : 0.024f)),
                new Vector3(0.055f, 0.045f, 0.012f), statusColor);
        }

        foreach (var offset in new[] { -0.30f, 0.30f })
        {
            AddPart(car.transform, "vehicle-bogie", UnitBox, new Vector3(0f, 0.075f, offset), new Vector3(0.28f, 0.10f, 0.15f), new Color(0.07f, 0.09f, 0.12f, 1f));
        }

        // Door seams and a lower sill add depth without increasing the
        // footprint, which is important for the fixed-on-screen train size.
        foreach (var doorOffset in new[] { -0.20f, 0.20f })
        {
            foreach (var side in new[] { -1f, 1f })
            {
                AddPart(car.transform, "vehicle-door-seam", UnitBox,
                    new Vector3(side * 0.289f, 0.225f, doorOffset),
                    new Vector3(0.008f, 0.14f, 0.012f), new Color(0.03f, 0.07f, 0.11f, 1f));
            }
        }
        AddPart(car.transform, "vehicle-side-sill", UnitBox,
            new Vector3(0f, 0.125f, 0f), new Vector3(0.55f, 0.045f, 0.84f), new Color(0.08f, 0.12f, 0.17f, 1f));
    }

    private static void CreateOverviewToken(Transform parent, Color lineColor, Color statusColor)
    {
        var overview = new GameObject("overview-token");
        overview.transform.SetParent(parent, false);
        var body = new Color(0.82f, 0.90f, 0.96f, 1f);
        // A dark-cyan underlay makes the reduced two-car silhouette legible
        // above dense transfer icons without changing its route-bound centre.
        AddPart(overview.transform, "overview-underlay", UnitBox,
            new Vector3(0f, 0.135f, 0f), new Vector3(0.64f, 0.05f, 2.45f),
            new Color(0.04f, 0.34f, 0.54f, 0.98f));
        foreach (var offset in new[] { -0.62f, 0.62f })
        {
            AddPart(overview.transform, "overview-car", UnitBox,
                new Vector3(0f, 0.18f, offset), new Vector3(0.42f, 0.15f, 1.05f), body);
            AddPart(overview.transform, "overview-stripe", UnitBox,
                new Vector3(0f, 0.27f, offset), new Vector3(0.46f, 0.026f, 0.92f), lineColor);
            AddPart(overview.transform, "overview-window", UnitBox,
                new Vector3(0f, 0.29f, offset), new Vector3(0.23f, 0.014f, 0.52f), new Color(0.04f, 0.18f, 0.32f, 1f));
        }
        AddPart(overview.transform, "overview-articulation", UnitBox,
            new Vector3(0f, 0.17f, 0f), new Vector3(0.12f, 0.08f, 0.18f), new Color(0.04f, 0.07f, 0.11f, 1f));
        AddPart(overview.transform, "overview-status", UnitCylinder,
            new Vector3(0f, 0.31f, -1.16f), new Vector3(0.13f, 0.03f, 0.13f), statusColor);
        overview.SetActive(false);
    }

    private static void AddPart(Transform parent, string name, Mesh mesh, Vector3 position, Vector3 scale, Color color)
    {
        var part = new GameObject(name);
        part.transform.SetParent(parent, false);
        part.transform.localPosition = position;
        part.transform.localScale = scale;
        part.AddComponent<MeshFilter>().sharedMesh = mesh;
        var renderer = part.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = MaterialFor(color);
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
    }

    private static Material MaterialFor(Color color)
    {
        var key = (Color32)color;
        if (materialsByColor.TryGetValue(key, out var material))
        {
            return material;
        }
        var shader = RailWorldShader;
        if (shader == null)
        {
            throw new System.InvalidOperationException("Taption/RailWorldUnlit shader is missing from Resources.");
        }
        material = new Material(shader) { color = color };
        material.enableInstancing = true;
        materialsByColor[key] = material;
        return material;
    }

    private static Material GeneratedTrainArtMaterial
    {
        get
        {
            if (generatedTrainArtMaterial != null)
            {
                return generatedTrainArtMaterial;
            }
            var texture = GeneratedTrainArtTexture;
            var shader = RailWorldSpriteShader;
            if (texture == null || shader == null)
            {
                return null;
            }
            generatedTrainArtMaterial = new Material(shader)
            {
                mainTexture = texture,
                color = Color.white,
                enableInstancing = true
            };
            return generatedTrainArtMaterial;
        }
    }

    private static Texture2D GeneratedTrainArtTexture
    {
        get
        {
            if (generatedTrainArtTexture != null)
            {
                return generatedTrainArtTexture;
            }
            generatedTrainArtTexture = Resources.Load<Texture2D>("Art/Generated/DotTrain2Car-choice3-v2") ??
                Resources.Load<Texture2D>("Art/Generated/DotTrain2Car-v1") ??
                Resources.Load<Texture2D>("Art/Generated/CasualTrainTopDown");
            return generatedTrainArtTexture;
        }
    }

    private static Material GeneratedTrainArtMaterialFor(Color lineColor)
    {
        var key = (Color32)lineColor;
        if (generatedTrainArtMaterialsByColor.TryGetValue(key, out var material))
        {
            return material;
        }
        var texture = GeneratedTrainArtTexture;
        var shader = RailWorldSpriteShader;
        if (texture == null || shader == null)
        {
            return null;
        }
        // The selected paper-map reference uses clearly line-coloured rolling
        // stock.  Keep the illustrated windows and navy outline intact, but
        // make the body colour strong enough to survive a dense Seoul view.
        // This is a presentation tint only; route position/heading remain
        // sourced exclusively from the bundled OSM rail vectors.
        var tint = Color.Lerp(Color.white, new Color(lineColor.r, lineColor.g, lineColor.b, 1f), 0.68f);
        material = new Material(shader)
        {
            mainTexture = texture,
            color = tint,
            enableInstancing = true
        };
        generatedTrainArtMaterialsByColor[key] = material;
        return material;
    }

    private static Mesh UnitBox => unitBox ?? (unitBox = CreateBoxMesh("rail-vehicle-box"));
    private static Mesh UnitQuad => unitQuad ?? (unitQuad = CreateQuadMesh());
    private static Mesh UnitCylinder => unitCylinder ?? (unitCylinder = CreateCylinderMesh());
    private static Mesh BodyMesh => beveledBody ?? (beveledBody = CreateBeveledBodyMesh());
    private static Shader RailWorldShader => railWorldShader ?? (railWorldShader = Resources.Load<Shader>("RailWorldUnlit"));
    private static Shader RailWorldSpriteShader => railWorldSpriteShader ?? (railWorldSpriteShader = Resources.Load<Shader>("RailWorldSprite"));

    private static Mesh CreateBoxMesh(string name)
    {
        var mesh = new Mesh { name = name };
        mesh.vertices = new[] {
            new Vector3(-0.5f, -0.5f, -0.5f), new Vector3(0.5f, -0.5f, -0.5f),
            new Vector3(0.5f, 0.5f, -0.5f), new Vector3(-0.5f, 0.5f, -0.5f),
            new Vector3(-0.5f, -0.5f, 0.5f), new Vector3(0.5f, -0.5f, 0.5f),
            new Vector3(0.5f, 0.5f, 0.5f), new Vector3(-0.5f, 0.5f, 0.5f)
        };
        mesh.triangles = new[] {
            0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7,
            0, 1, 5, 0, 5, 4, 3, 7, 6, 3, 6, 2,
            0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5
        };
        mesh.RecalculateNormals();
        mesh.RecalculateBounds();
        return mesh;
    }

    private static Mesh CreateBeveledBodyMesh()
    {
        var crossSection = new[] {
            new Vector2(-0.26f, -0.18f), new Vector2(0.26f, -0.18f),
            new Vector2(0.26f, 0.10f), new Vector2(0.17f, 0.20f),
            new Vector2(-0.17f, 0.20f), new Vector2(-0.26f, 0.10f)
        };
        var vertices = new Vector3[crossSection.Length * 2];
        for (var index = 0; index < crossSection.Length; index++)
        {
            vertices[index] = new Vector3(crossSection[index].x, crossSection[index].y, -0.50f);
            vertices[index + crossSection.Length] = new Vector3(crossSection[index].x, crossSection[index].y, 0.50f);
        }
        var triangles = new System.Collections.Generic.List<int>();
        for (var index = 0; index < crossSection.Length; index++)
        {
            var next = (index + 1) % crossSection.Length;
            triangles.Add(index);
            triangles.Add(next);
            triangles.Add(index + crossSection.Length);
            triangles.Add(next);
            triangles.Add(next + crossSection.Length);
            triangles.Add(index + crossSection.Length);
        }
        for (var index = 1; index < crossSection.Length - 1; index++)
        {
            triangles.Add(0);
            triangles.Add(index + 1);
            triangles.Add(index);
            triangles.Add(crossSection.Length);
            triangles.Add(crossSection.Length + index);
            triangles.Add(crossSection.Length + index + 1);
        }
        var mesh = new Mesh { name = "rail-vehicle-beveled-body" };
        mesh.vertices = vertices;
        mesh.SetTriangles(triangles, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateBounds();
        return mesh;
    }

    private static Mesh CreateQuadMesh()
    {
        var mesh = new Mesh { name = "rail-world-quad" };
        mesh.vertices = new[] {
            new Vector3(-0.5f, 0f, -0.5f), new Vector3(0.5f, 0f, -0.5f),
            new Vector3(0.5f, 0f, 0.5f), new Vector3(-0.5f, 0f, 0.5f)
        };
        mesh.triangles = new[] { 0, 2, 1, 0, 3, 2 };
        mesh.normals = new[] { Vector3.up, Vector3.up, Vector3.up, Vector3.up };
        mesh.uv = new[] {
            new Vector2(0f, 0f), new Vector2(1f, 0f),
            new Vector2(1f, 1f), new Vector2(0f, 1f)
        };
        mesh.RecalculateBounds();
        return mesh;
    }

    private static Mesh CreateCylinderMesh()
    {
        const int sides = 20;
        var vertices = new System.Collections.Generic.List<Vector3>(sides * 2 + 2);
        var triangles = new System.Collections.Generic.List<int>(sides * 12);
        for (var index = 0; index < sides; index++)
        {
            var angle = Mathf.PI * 2f * index / sides;
            var x = Mathf.Cos(angle) * 0.5f;
            var z = Mathf.Sin(angle) * 0.5f;
            vertices.Add(new Vector3(x, -0.5f, z));
            vertices.Add(new Vector3(x, 0.5f, z));
        }
        var bottomCenter = vertices.Count;
        vertices.Add(new Vector3(0f, -0.5f, 0f));
        var topCenter = vertices.Count;
        vertices.Add(new Vector3(0f, 0.5f, 0f));

        for (var index = 0; index < sides; index++)
        {
            var next = (index + 1) % sides;
            var bottom = index * 2;
            var top = bottom + 1;
            var nextBottom = next * 2;
            var nextTop = nextBottom + 1;
            triangles.Add(bottom);
            triangles.Add(top);
            triangles.Add(nextBottom);
            triangles.Add(nextBottom);
            triangles.Add(top);
            triangles.Add(nextTop);
            triangles.Add(bottomCenter);
            triangles.Add(nextBottom);
            triangles.Add(bottom);
            triangles.Add(topCenter);
            triangles.Add(top);
            triangles.Add(nextTop);
        }

        var mesh = new Mesh { name = "rail-world-cylinder" };
        mesh.SetVertices(vertices);
        mesh.SetTriangles(triangles, 0);
        mesh.RecalculateNormals();
        mesh.RecalculateBounds();
        return mesh;
    }
}
