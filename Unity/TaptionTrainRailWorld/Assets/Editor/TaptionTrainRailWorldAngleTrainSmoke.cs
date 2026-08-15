using System;
using System.Reflection;
using UnityEditor.SceneManagement;
using UnityEngine;

/// <summary>
/// Geometry-only command-line smoke test for angle-aware Unity train rendering.
/// It deliberately never calls Camera.Render so it is safe in no-graphics batch mode.
/// </summary>
public static class TaptionTrainRailWorldAngleTrainSmoke
{
    public static void Verify()
    {
        EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var host = new GameObject("TaptionTrainRailWorldAngleSmoke");
        var bridge = host.AddComponent<RailWorldBridge>();
        Invoke(bridge, "EnsureWorld");
        bridge.ReceiveDatasetJson(
            "{\"lines\":[{\"id\":\"angle\",\"colorHex\":\"#0052A4\"}]," +
            "\"stations\":[" +
            "{\"id\":\"angle|a\",\"name\":\"A\",\"line\":\"angle\",\"lat\":37.5,\"lon\":126.99,\"isMajor\":true}," +
            "{\"id\":\"angle|b\",\"name\":\"B\",\"line\":\"angle\",\"lat\":37.5,\"lon\":127.0,\"isMajor\":false}," +
            "{\"id\":\"angle|c\",\"name\":\"C\",\"line\":\"angle\",\"lat\":37.5,\"lon\":127.01,\"isMajor\":false}]," +
            "\"stationOrders\":[{\"lineID\":\"angle\",\"stationIDs\":[\"angle|a\",\"angle|b\",\"angle|c\"]}]," +
            "\"routeShapes\":[{\"lineID\":\"angle\",\"segments\":[" +
            "[{\"lat\":37.5,\"lon\":126.99},{\"lat\":37.5,\"lon\":127.01}]]}]}");

        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"angle-train\",\"lineID\":\"angle\",\"lat\":37.5,\"lon\":126.998," +
            "\"direction\":\"up\",\"status\":\"realTime\"}]}" );
        var train = GameObject.Find("train::angle-train");
        if (train == null || !train.activeSelf)
            throw new InvalidOperationException("Angle smoke train was not rendered.");
        if (train.transform.Find("car-1") == null || train.transform.Find("car-2") == null ||
            train.transform.Find("articulation") == null)
            throw new InvalidOperationException("Angle smoke train is not a complete articulated two-car unit.");

        var tangent = Vector3.right;
        if (Vector3.Dot(train.transform.forward, tangent) < 0.9f)
            throw new InvalidOperationException("Train heading is not aligned with the route tangent: dot=" +
                Vector3.Dot(train.transform.forward, tangent));
        var headingBefore = train.transform.forward;
        var camera = UnityEngine.Object.FindFirstObjectByType<Camera>();
        if (camera == null) throw new InvalidOperationException("Rail world camera is missing.");
        var originalCameraRotation = camera.transform.rotation;
        camera.transform.rotation = Quaternion.Euler(0f, 180f, 0f);
        Invoke(bridge, "UpdateTrainScreenScales");
        if (Vector3.Dot(headingBefore, train.transform.forward) < 0.999f)
            throw new InvalidOperationException("Camera direction change mirrored or flipped train heading.");
        camera.transform.rotation = originalCameraRotation;
        camera.targetTexture = new RenderTexture(1024, 768, 16);

        camera.orthographicSize = 2f;
        Invoke(bridge, "UpdateTrainScreenScales");
        var closeScale = train.transform.localScale.x;
        var closePixels = ProjectedHeight(camera, train);
        camera.orthographicSize = 8f;
        Invoke(bridge, "UpdateTrainScreenScales");
        var wideScale = train.transform.localScale.x;
        var widePixels = ProjectedHeight(camera, train);
        if (closeScale <= 0f || wideScale <= closeScale || closePixels < 5f || widePixels < 5f ||
            closePixels > 100f || widePixels > 100f)
            throw new InvalidOperationException("Train screen-fixed scale left the readable pixel band: closeScale=" +
                closeScale + ", wideScale=" + wideScale + ", closePx=" + closePixels + ", widePx=" + widePixels);

        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"angle-train\",\"lineID\":\"angle\",\"lat\":37.52,\"lon\":127.03," +
            "\"direction\":\"up\",\"status\":\"realTime\"}]}" );
        train = GameObject.Find("train::angle-train");
        if (train != null && train.activeSelf)
            throw new InvalidOperationException("Off-route train remained visible instead of being hidden.");

        Debug.Log("ANGTRAIN01_PASS: route-tangent heading, camera rotation continuity, articulated two-car unit, screen-fixed zoom scale, off-route hidden");
    }

    private static void Invoke(object target, string method)
    {
        var info = target.GetType().GetMethod(method, BindingFlags.Instance | BindingFlags.NonPublic);
        if (info == null) throw new MissingMethodException(target.GetType().Name, method);
        info.Invoke(target, null);
    }

    private static float ProjectedHeight(Camera camera, GameObject train)
    {
        var bounds = new Bounds(train.transform.position, Vector3.zero);
        foreach (var renderer in train.GetComponentsInChildren<Renderer>(true))
            bounds.Encapsulate(renderer.bounds);
        var min = float.PositiveInfinity;
        var max = float.NegativeInfinity;
        var center = bounds.center;
        var extents = bounds.extents;
        for (var x = -1; x <= 1; x += 2) for (var y = -1; y <= 1; y += 2) for (var z = -1; z <= 1; z += 2)
        {
            var point = camera.WorldToScreenPoint(center + Vector3.Scale(extents, new Vector3(x, y, z)));
            min = Mathf.Min(min, point.y);
            max = Mathf.Max(max, point.y);
        }
        return max - min;
    }
}
