using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Self-contained paper surface matching the HTML map card background.
/// Attach this component to the map root; it creates only its own child plane.
/// It intentionally does not own route geometry, camera state, or bridge data.
/// </summary>
[ExecuteAlways]
public sealed class HtmlMapPaperBackground : MonoBehaviour
{
    [Header("Surface")]
    [Min(1f)] public float width = 80f;
    [Min(1f)] public float depth = 80f;
    public float height = 0.001f;
    public int sortingOrder = -30;

    [Header("HTML visual tokens")]
    public Color paperColor = new Color(0.98431373f, 0.96470588f, 0.91764706f, 1f);
    public Color whiteColor = new Color(1f, 0.99215686f, 0.96078431f, 1f);
    [Range(0f, 1f)] public float diagonalWhiteStrength = 0.58f;
    public Color gridColor = new Color(0.894f, 0.91f, 0.929f, 1f);
    [Range(0f, 1f)] public float paperTextureStrength = 0.46f;
    // The HTML map card has no tactical grid. These optional controls remain
    // disabled by default for an exact paper-background match.
    [Range(0f, 1f)] public float gridOpacity = 0f;
    [Min(0.01f)] public float gridSpacing = 2f;
    [Range(0.001f, 0.25f)] public float gridWidth = 0.018f;
    [Range(0f, 0.2f)] public float boundaryWidth = 0.04f;
    [Range(0f, 1f)] public float boundaryOpacity = 0f;

    private const string ChildName = "HTML Map Paper Background";
    private const string ShaderName = "Taption/HtmlMapPaperBackground";
    private GameObject surface;
    private Material material;
    private Texture2D paperTexture;

    private void OnEnable() => Rebuild();
    private void OnValidate() => Rebuild();
    private void OnDisable()
    {
        if (surface == null) return;
        if (Application.isPlaying) Destroy(surface);
        else DestroyImmediate(surface);
        surface = null;
    }

    /// <summary>Recreates the configurable surface after changing dimensions or tokens.</summary>
    public void Rebuild()
    {
        if (!isActiveAndEnabled) return;
        if (surface == null)
        {
            surface = transform.Find(ChildName)?.gameObject;
            if (surface == null)
            {
                surface = new GameObject(ChildName);
                surface.transform.SetParent(transform, false);
                surface.AddComponent<MeshFilter>().sharedMesh = RailVehicleMeshFactory.StaticMesh(PrimitiveType.Plane);
                surface.AddComponent<MeshRenderer>();
            }
        }

        surface.transform.localPosition = new Vector3(0f, height, 0f);
        surface.transform.localRotation = Quaternion.identity;
        surface.transform.localScale = new Vector3(width / 10f, 1f, depth / 10f);
        var renderer = surface.GetComponent<MeshRenderer>();
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = sortingOrder;
        var shader = Resources.Load<Shader>("HtmlMapPaperBackground") ?? Shader.Find(ShaderName);
        if (shader == null) return;
        if (material == null || material.shader != shader)
        {
            material = new Material(shader) { name = "HTML Map Paper Background (Runtime)" };
        }
        material.SetColor("_PaperColor", paperColor);
        material.SetColor("_WhiteColor", whiteColor);
        material.SetFloat("_DiagonalStrength", diagonalWhiteStrength);
        material.SetColor("_GridColor", gridColor);
        if (paperTexture == null)
        {
            paperTexture = Resources.Load<Texture2D>("Art/Generated/DotMapPaper-choice3-v1");
        }
        material.SetTexture("_PaperTexture", paperTexture);
        material.SetFloat("_PaperTextureStrength", paperTexture == null ? 0f : paperTextureStrength);
        material.SetFloat("_GridOpacity", gridOpacity);
        material.SetFloat("_GridSpacing", gridSpacing);
        material.SetFloat("_GridWidth", gridWidth);
        material.SetFloat("_BoundaryWidth", boundaryWidth);
        material.SetFloat("_BoundaryOpacity", boundaryOpacity);
        renderer.sharedMaterial = material;
    }
}
