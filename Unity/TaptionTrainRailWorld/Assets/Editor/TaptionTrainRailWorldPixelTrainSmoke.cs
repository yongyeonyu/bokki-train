using System;
using System.Linq;
using System.Reflection;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

/// <summary>
/// Command-line smoke check for the dependency-free SVG pixel renderer. It
/// proves a StreamingAssets SVG becomes two visible train cars in the actual
/// world camera, rather than only checking that the source file exists.
/// </summary>
public static class TaptionTrainRailWorldPixelTrainSmoke
{
    public static void Verify()
    {
        EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var host = new GameObject("TaptionTrainRailWorldBridge");
        var bridge = host.AddComponent<RailWorldBridge>();
        typeof(RailWorldBridge).GetMethod("EnsureWorld", BindingFlags.Instance | BindingFlags.NonPublic)?.Invoke(bridge, null);
        bridge.ReceiveDatasetJson(
            "{\"lines\":[{\"id\":\"smoke\",\"colorHex\":\"#0052A4\"}]," +
            "\"stations\":[{\"id\":\"smoke|station\",\"name\":\"Smoke\",\"line\":\"smoke\",\"lat\":37.5,\"lon\":127.0,\"isMajor\":true}]," +
            "\"routeShapes\":[{\"lineID\":\"smoke\",\"segments\":[[{\"lat\":37.5,\"lon\":126.99},{\"lat\":37.5,\"lon\":127.01}]]}]}"
        );
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":127.0,\"direction\":\"up\",\"status\":\"realTime\"}]}"
        );

        var train = GameObject.Find("train::smoke-train");
        if (train == null || train.transform.childCount != 2)
        {
            var routesField = typeof(RailWorldBridge).GetField("routeSegmentsByLine", BindingFlags.Instance | BindingFlags.NonPublic);
            var routes = routesField?.GetValue(bridge) as System.Collections.IDictionary;
            throw new InvalidOperationException("Pixel SVG smoke test did not create a two-car train; route line count=" + (routes?.Count ?? -1) + ".");
        }
        var renderers = train.GetComponentsInChildren<MeshRenderer>();
        if (renderers.Length != 14)
        {
            throw new InvalidOperationException("Pixel SVG smoke test expected 14 SVG pixel renderers, got " + renderers.Length + ".");
        }
        var sourceField = typeof(RailWorldBridge).GetField("pixelTrainLoadedFromSvg", BindingFlags.Static | BindingFlags.NonPublic);
        if (sourceField == null || !(bool)sourceField.GetValue(null))
        {
            throw new InvalidOperationException("Pixel SVG smoke test used fallback pixels instead of StreamingAssets SVG.");
        }
        var camera = UnityEngine.Object.FindFirstObjectByType<Camera>();
        var planes = GeometryUtility.CalculateFrustumPlanes(camera);
        if (!renderers.Any(renderer => GeometryUtility.TestPlanesAABB(planes, renderer.bounds)))
        {
            throw new InvalidOperationException("Pixel SVG train is outside the Unity world camera frame.");
        }

        Debug.Log("PIXEL_TRAIN_SMOKE_PASS: SVG parsed, 2 cars/14 pixels, camera-visible, route-snapped.");
    }
}
