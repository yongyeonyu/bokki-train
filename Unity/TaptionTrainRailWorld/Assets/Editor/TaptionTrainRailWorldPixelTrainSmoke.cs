using System;
using System.Linq;
using System.Reflection;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

/// <summary>
/// Command-line smoke check for the generated two-car rail vehicle mesh.
/// It proves the live bridge creates visible, route-snapped 3D cars rather
/// than only checking a source asset exists.
/// </summary>
public static class TaptionTrainRailWorldPixelTrainSmoke
{
    public static void Verify()
    {
        EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var host = new GameObject("TaptionTrainRailWorldBridge");
        var bridge = host.AddComponent<RailWorldBridge>();
        typeof(RailWorldBridge).GetMethod("EnsureWorld", BindingFlags.Instance | BindingFlags.NonPublic)?.Invoke(bridge, null);
        var paper = host.GetComponent<HtmlMapPaperBackground>();
        if (paper == null || paper.gridOpacity != 0f || paper.boundaryOpacity != 0f ||
            Vector4.Distance(paper.paperColor, new Color(0.98431373f, 0.96470588f, 0.91764706f, 1f)) > 0.0001f ||
            GameObject.Find("RailWorldBackdrop") != null || GameObject.Find("RailWorldTacticalGrid") != null)
        {
            throw new InvalidOperationException("HTML paper map background is missing or tactical background/grid is still active.");
        }
        AssertSourceBackedMapContext(host);
        AssertIndependentRouteMembersRemainSeparate();
        bridge.ReceiveDatasetJson(
            "{\"lines\":[{\"id\":\"smoke\",\"colorHex\":\"#0052A4\"}]," +
            "\"stations\":[" +
            "{\"id\":\"smoke|a\",\"name\":\"A\",\"line\":\"smoke\",\"lat\":37.5,\"lon\":126.99,\"isMajor\":true}," +
            "{\"id\":\"smoke|b\",\"name\":\"B\",\"line\":\"smoke\",\"lat\":37.501,\"lon\":127.0,\"alignedLat\":37.5,\"alignedLon\":127.0,\"isMajor\":false}," +
            "{\"id\":\"smoke|c\",\"name\":\"C\",\"line\":\"smoke\",\"lat\":37.5,\"lon\":127.01,\"isMajor\":false}]," +
            "\"stationOrders\":[{\"lineID\":\"smoke\",\"stationIDs\":[\"smoke|a\",\"smoke|b\",\"smoke|c\"]}]," +
            "\"routeShapes\":[{\"lineID\":\"smoke\",\"segments\":[" +
            "[{\"lat\":37.5,\"lon\":126.99},{\"lat\":37.5,\"lon\":126.997}]," +
            "[{\"lat\":37.5,\"lon\":127.004},{\"lat\":37.5,\"lon\":127.01}]," +
            "[{\"lat\":37.5,\"lon\":126.997},{\"lat\":37.5,\"lon\":127.004}]," +
            "[{\"lat\":37.54,\"lon\":127.04},{\"lat\":37.54,\"lon\":127.05}]]}]}"
        );
        var route = GameObject.Find("route::smoke");
        var routeRenderer = route == null ? null : route.GetComponent<MeshRenderer>();
        var routeMesh = route == null ? null : route.GetComponent<MeshFilter>()?.sharedMesh;
        if (routeRenderer == null || routeMesh == null || routeRenderer.sharedMaterial == null ||
            routeRenderer.sharedMaterial.shader == null ||
            routeRenderer.sharedMaterial.shader.name != "Taption/RailScreenSpaceLine" ||
            Mathf.Abs(routeRenderer.sharedMaterial.GetFloat("_LineWidthPixels") - 2f) > 0.0001f ||
            Mathf.Abs(routeRenderer.sharedMaterial.color.a - 0.82f) > 0.0001f)
        {
            throw new InvalidOperationException("Route material is not the fixed two-physical-pixel screen-space line shader.");
        }
        var routeVertices = routeMesh.vertices;
        if (routeVertices.Length < 4 || routeMesh.uv.Length != routeVertices.Length ||
            routeMesh.uv2.Length != routeVertices.Length ||
            (routeVertices[0] - routeVertices[1]).sqrMagnitude > 0.000001f)
        {
            throw new InvalidOperationException("Route mesh does not preserve centerline pairs for GPU screen-space expansion.");
        }
        var alignedStation = Resources.FindObjectsOfTypeAll<GameObject>()
            .FirstOrDefault(candidate => candidate.name == "station::smoke|b");
        if (alignedStation == null || Mathf.Abs(alignedStation.transform.position.z) > 0.0001f)
        {
            throw new InvalidOperationException("Station alignment metadata did not snap the marker to its same-line bundled vector.");
        }
        var entranceStation = Resources.FindObjectsOfTypeAll<GameObject>()
            .FirstOrDefault(candidate => candidate.name == "station::smoke|a");
        AssertStationEntranceLayering(entranceStation);
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":127.0,\"direction\":\"up\",\"status\":\"realTime\"}]}"
        );

        var train = GameObject.Find("train::smoke-train");
        if (train == null || train.transform.Find("car-1") == null || train.transform.Find("car-2") == null)
        {
            var routesField = typeof(RailWorldBridge).GetField("routeSegmentsByLine", BindingFlags.Instance | BindingFlags.NonPublic);
            var routes = routesField?.GetValue(bridge) as System.Collections.IDictionary;
            throw new InvalidOperationException("Two-car tactical vehicle smoke test did not create both cars; route line count=" + (routes?.Count ?? -1) + ".");
        }
        // One authored two-car dot sprite remains active at every zoom.  Keep
        // the renderer count deliberately small enough for a dense live feed.
        var renderers = train.GetComponentsInChildren<MeshRenderer>(true);
        var visibleRendererCount = train.GetComponentsInChildren<MeshRenderer>().Length;
        if (renderers.Length < 3 || visibleRendererCount < 3 || renderers.Length > 6)
        {
            throw new InvalidOperationException("Two-car dot train did not retain its compact sprite/stripe/status presentation.");
        }
        var decal = train.transform.Find("vehicle-art-decal");
        var decalRenderer = decal == null ? null : decal.GetComponent<MeshRenderer>();
        if (decalRenderer == null || decalRenderer.sharedMaterial == null ||
            decalRenderer.sharedMaterial.mainTexture == null ||
            decalRenderer.sharedMaterial.mainTexture.name != "DotTrain2Car-choice3-v2")
        {
            throw new InvalidOperationException("Train presentation is missing its selected 2D dot-art asset.");
        }
        var stripe = renderers.FirstOrDefault(renderer => renderer.gameObject.name == "vehicle-stripe");
        if (stripe == null || stripe.sharedMaterial.color.b < 0.4f)
        {
            throw new InvalidOperationException("Vehicle mesh smoke test did not inject the blue line color.");
        }
        var camera = UnityEngine.Object.FindFirstObjectByType<Camera>();
        var controller = camera.GetComponent<RailWorldCameraController>();
        if (controller == null)
        {
            throw new InvalidOperationException("Rail world camera controller is missing.");
        }
        typeof(RailWorldCameraController).GetMethod("Awake", BindingFlags.Instance | BindingFlags.NonPublic)?.Invoke(controller, null);
        controller.SetOrthographicSize(0.0625f);
        if (Mathf.Abs(camera.orthographicSize - 0.0625f) > 0.00001f)
        {
            throw new InvalidOperationException("Camera did not admit the 20x deep-zoom minimum orthographic size.");
        }
        controller.SetOrthographicSize(0.01f);
        if (Mathf.Abs(camera.orthographicSize - 0.0625f) > 0.00001f)
        {
            throw new InvalidOperationException("Camera minimum orthographic clamp is not fixed at the 20x deep-zoom boundary.");
        }
        // Restore the bridge's normal detail framing before testing visibility;
        // the boundary check above intentionally leaves the camera deeply zoomed.
        controller.SetOrthographicSize(5.5f);
        // Batchmode has no Game view, so give the orthographic camera a real
        // pixel surface before exercising screen-fixed label admission.
        camera.targetTexture = new RenderTexture(1024, 768, 16);
        // Unity 6000's macOS no-graphics renderer can crash inside
        // Camera.Render even though the target texture already supplies the
        // pixel dimensions needed by this geometry-only smoke test.
        if (!Application.isBatchMode)
        {
            camera.Render();
        }
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        if (Application.targetFrameRate != 120)
        {
            throw new InvalidOperationException("Rail world display target is not 120 fps.");
        }
        var stationLabel = FindStationLabel("smoke|a");
        AssertReadableLabel(stationLabel, "smoke|a");
        if (camera.transform.right.x < 0.9f || camera.transform.up.z < 0.9f)
        {
            throw new InvalidOperationException("Rail map camera is not east-right / north-up like the HTML reference.");
        }
        var planes = GeometryUtility.CalculateFrustumPlanes(camera);
        if (!renderers.Any(renderer => GeometryUtility.TestPlanesAABB(planes, renderer.bounds)))
        {
            throw new InvalidOperationException("Rail vehicle is outside the Unity world camera frame.");
        }

        var viewportChanges = 0;
        controller.ViewportChanged += () => viewportChanges++;
        typeof(RailWorldCameraController).GetField("queuedPanPixels", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.SetValue(controller, new Vector2(12f, 6f));
        typeof(RailWorldCameraController).GetField("queuedLogZoom", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.SetValue(controller, 0.04f);
        typeof(RailWorldCameraController).GetMethod("LateUpdate", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(controller, null);
        if (viewportChanges != 1)
        {
            throw new InvalidOperationException("Pan/pinch inputs were not coalesced into one viewport update.");
        }
        var expectedScale = RailVehicleMeshFactory.ScreenFixedScale(camera, ExpectedTrainScreenPoints(bridge, camera.orthographicSize));
        if (Mathf.Abs(train.transform.localScale.x - expectedScale) > 0.0001f)
        {
            throw new InvalidOperationException("Two-car vehicle is not fixed at detail scale.");
        }
        foreach (var orthographicSize in new[] { 2.5f, 14f, 48f })
        {
            camera.orthographicSize = orthographicSize;
            typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
                ?.Invoke(bridge, null);
            var targetPoints = ExpectedTrainScreenPoints(bridge, orthographicSize);
            expectedScale = RailVehicleMeshFactory.ScreenFixedScale(camera, targetPoints);
            if (Mathf.Abs(train.transform.localScale.x - expectedScale) > 0.0001f)
            {
                throw new InvalidOperationException("Two-car vehicle is not screen-fixed at orthographic size " + orthographicSize + ".");
            }
        }
        if (!train.transform.Find("vehicle-art-decal").gameObject.activeSelf ||
            !train.transform.Find("car-1").gameObject.activeSelf || !train.transform.Find("car-2").gameObject.activeSelf)
        {
            throw new InvalidOperationException("Zoom changed the authored two-car vehicle presentation.");
        }
        // x5 is the fixed-size boundary: zooming farther in must not enlarge
        // the token, while zooming out below x5 must reduce its screen size.
        var overviewReference = (float)typeof(RailWorldBridge)
            .GetField("overviewReferenceOrthographicSize", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.GetValue(bridge);
        camera.orthographicSize = overviewReference;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        var compactScale = train.transform.localScale.x / RailVehicleMeshFactory.WorldUnitsPerPoint(camera);
        camera.orthographicSize = overviewReference / 2f;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        var midScale = train.transform.localScale.x / RailVehicleMeshFactory.WorldUnitsPerPoint(camera);
        camera.orthographicSize = overviewReference / 5f;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        var thresholdScale = train.transform.localScale.x / RailVehicleMeshFactory.WorldUnitsPerPoint(camera);
        camera.orthographicSize = overviewReference / 10f;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        var closeScale = train.transform.localScale.x / RailVehicleMeshFactory.WorldUnitsPerPoint(camera);
        if (closeScale <= 0f || midScale <= compactScale || thresholdScale <= midScale ||
            Mathf.Abs(closeScale - thresholdScale) > 0.0001f)
        {
            throw new InvalidOperationException("x5 train scale boundary is not fixed/ordered (overview=" + compactScale + ", threshold=" + thresholdScale + ", close=" + closeScale + ").");
        }
        camera.orthographicSize = 48f;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        var priorityStation = GameObject.Find("station::smoke|a");
        if (priorityStation == null)
        {
            throw new InvalidOperationException("Major station marker is missing before station-scale smoke test.");
        }
        // Below RailWorldBridge's 0.85 city/detail boundary every visible
        // source-aligned station is eligible for its fixed-size label.
        camera.orthographicSize = 0.5f;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        var deepStationScale = alignedStation.transform.localScale.x;
        var deepPriorityStationScale = priorityStation.transform.localScale.x;
        var deepLabelRects = new System.Collections.Generic.Dictionary<string, Rect>();
        foreach (var id in new[] { "smoke|a", "smoke|b", "smoke|c" })
        {
            var label = FindStationLabel(id);
            AssertReadableLabel(label, id);
            if (!label.activeSelf)
            {
                throw new InvalidOperationException("Detail zoom did not admit ordered station label " + id + ".");
            }
            deepLabelRects[id] = ScreenRect(camera, label.GetComponent<Renderer>());
        }
        AssertNoLabelOverlap(deepLabelRects);
        camera.orthographicSize = 48f;
        typeof(RailWorldBridge).GetMethod("UpdateTrainScreenScales", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, null);
        if (deepStationScale <= 0f || alignedStation.activeSelf || !priorityStation.activeSelf)
        {
            throw new InvalidOperationException("Station LOD did not retain only the major marker at overview zoom.");
        }
        var wideLabel = FindStationLabel("smoke|a");
        var wideRect = ScreenRect(camera, wideLabel.GetComponent<Renderer>());
        if (!wideLabel.activeSelf || FindStationLabel("smoke|b").activeSelf || FindStationLabel("smoke|c").activeSelf)
        {
            throw new InvalidOperationException("Wide zoom did not retain only the priority station label candidates.");
        }
        var deepWidth = deepLabelRects["smoke|a"].width;
        var deepHeight = deepLabelRects["smoke|a"].height;
        if (Mathf.Abs(deepHeight - 33f) > 5f)
        {
            throw new InvalidOperationException("Station label screen height is not fixed at 33px (actual=" + deepHeight + ").");
        }
        if (deepWidth <= 0f || wideRect.width <= 0f || Mathf.Abs(deepWidth - wideRect.width) > Mathf.Max(3f, deepWidth * 0.2f))
        {
            throw new InvalidOperationException("Station labels are not screen-fixed across orthographic zoom (deep=" + deepWidth + ", wide=" + wideRect.width + ").");
        }
        if (priorityStation.transform.localScale.x <= deepPriorityStationScale)
        {
            throw new InvalidOperationException("Station token did not shrink as the player zoomed into the rail world.");
        }

        // The relation members above intentionally arrive out of travel order.
        // A timetable target must still create a graph path entirely on the
        // three connected vector pieces, rather than a free-space chord.
        var future = DateTimeOffset.UtcNow.ToUnixTimeSeconds() + 30;
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":126.991," +
            "\"previousStationID\":\"smoke|a\",\"nextStationID\":\"smoke|b\"," +
            "\"nextStationLat\":37.5,\"nextStationLon\":127.0,\"previousStationTime\":" + (future - 20) +
            ",\"nextStationTime\":" + future + ",\"observedAt\":100," +
            "\"direction\":\"up\",\"status\":\"scheduleEstimate\"}]}"
        );
        var motionField = typeof(RailWorldBridge).GetField("trainMotionByID", BindingFlags.Instance | BindingFlags.NonPublic);
        var motions = motionField?.GetValue(bridge) as System.Collections.IDictionary;
        var motion = motions?["smoke-train"];
        var pathField = motion?.GetType().GetField("path", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        if (pathField?.GetValue(motion) == null)
        {
            throw new InvalidOperationException("Connected out-of-order vectors did not produce an on-track timetable motion path.");
        }
        var startedAtField = motion?.GetType().GetField("startedAt", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        var firstStartedAt = (double)startedAtField?.GetValue(motion);
        if (Math.Abs(firstStartedAt - (future - 20)) > 0.1d)
        {
            throw new InvalidOperationException("Schedule estimate did not use the previous/next station time window.");
        }
        var firstMotion = motion;
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":126.992," +
            "\"previousStationID\":\"smoke|a\",\"nextStationID\":\"smoke|b\",\"previousStationTime\":" + (future - 20) +
            ",\"nextStationTime\":" + future + ",\"observedAt\":108,\"direction\":\"up\",\"status\":\"scheduleEstimate\"}]}"
        );
        motion = motions?["smoke-train"];
        if (!object.ReferenceEquals(firstMotion, motion) || Math.Abs((double)startedAtField.GetValue(motion) - firstStartedAt) > 0.1d)
        {
            throw new InvalidOperationException("Schedule refresh reset the stable motion plan.");
        }
        typeof(RailWorldBridge).GetMethod("AdvanceMotionToTime", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, new object[] { motion, (double)future + 1d });
        var targetStationField = motion?.GetType().GetField("targetStationID", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        var interpolateField = motion?.GetType().GetField("canInterpolate", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        var canInterpolate = interpolateField != null && (bool)interpolateField.GetValue(motion);
        if ((string)targetStationField?.GetValue(motion) != "smoke|c" || pathField?.GetValue(motion) == null ||
            !canInterpolate)
        {
            throw new InvalidOperationException("A timetable train froze at its first arrival instead of continuing on the next verified station hop.");
        }

        // A dwell row is different from an expired movement window: with no
        // path and previous==next the marker must stay pinned to the station.
        var dwellFuture = DateTimeOffset.UtcNow.ToUnixTimeSeconds() + 20;
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-dwell\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":127.0," +
            "\"previousStationID\":\"smoke|b\",\"nextStationID\":\"smoke|b\",\"previousStationTime\":" +
            (dwellFuture - 10) + ",\"nextStationTime\":" + dwellFuture +",\"direction\":\"up\",\"status\":\"scheduleEstimate\"}]}"
        );
        var dwellMotion = motions?["smoke-dwell"];
        var dwellPathField = dwellMotion?.GetType().GetField("path", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        var dwellTargetField = dwellMotion?.GetType().GetField("targetStationID", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        if (dwellPathField?.GetValue(dwellMotion) != null ||
            (string)dwellTargetField?.GetValue(dwellMotion) != "smoke|b")
        {
            throw new InvalidOperationException("A timetable dwell row incorrectly created a moving path.");
        }
        typeof(RailWorldBridge).GetMethod("AdvanceMotionToTime", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.Invoke(bridge, new object[] { dwellMotion, (double)dwellFuture + 1d });
        if (dwellPathField?.GetValue(dwellMotion) != null ||
            (string)dwellTargetField?.GetValue(dwellMotion) != "smoke|b")
        {
            throw new InvalidOperationException("A timetable dwell row moved past its station without a departure row.");
        }

        // A gap between independent vector segments must not become an
        // invented straight route. This midpoint is outside both segments.
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.52,\"lon\":127.025,\"direction\":\"up\",\"status\":\"realTime\"}]}"
        );
        var offRouteTrain = GameObject.Find("train::smoke-train");
        if (offRouteTrain != null && offRouteTrain.activeSelf)
        {
            throw new InvalidOperationException("Off-route train was rendered across a disconnected route gap.");
        }

        // A second update on the same vector must still produce a marker and
        // stay on the source segment; there is no free-space interpolation.
        var graceFuture = DateTimeOffset.UtcNow.ToUnixTimeSeconds() + 100;
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":127.005,\"direction\":\"up\",\"status\":\"realTime\"}]}"
        );
        train = GameObject.Find("train::smoke-train");
        if (train == null || Mathf.Abs(train.transform.position.z) > 0.0001f)
        {
            throw new InvalidOperationException("On-route update did not remain on the bundled vector segment.");
        }
        bridge.ReceiveRealtimeJson(
            "{\"trains\":[{\"stableID\":\"smoke-train\",\"lineID\":\"smoke\",\"lat\":37.5,\"lon\":127.005," +
            "\"previousStationID\":\"smoke|a\",\"nextStationID\":\"smoke|b\",\"previousStationTime\":" + (graceFuture - 20) +
            ",\"nextStationTime\":" + graceFuture + ",\"direction\":\"up\",\"status\":\"scheduleEstimate\"}]}"
        );

        // A temporarily absent estimate stays visible until its short grace
        // expires, then is removed without affecting invalid/off-route rules.
        bridge.ReceiveRealtimeJson("{\"trains\":[]}");
        train = GameObject.Find("train::smoke-train");
        if (train == null || !train.activeSelf)
        {
            throw new InvalidOperationException("A briefly missing schedule estimate was not retained during its grace period.");
        }
        motion = motions?["smoke-train"];
        var scheduleEndField = motion?.GetType().GetField("scheduleWindowEnd", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
        scheduleEndField?.SetValue(motion, DateTimeOffset.UtcNow.ToUnixTimeSeconds() - 13d);
        bridge.ReceiveRealtimeJson("{\"trains\":[]}");
        if (GameObject.Find("train::smoke-train") != null)
        {
            throw new InvalidOperationException("Expired schedule estimate was not removed after its grace period.");
        }

        Debug.Log("RAIL_VEHICLE_SMOKE_PASS: HTML paper background, 2px/0.82 route style, independent OSM member joins, 120fps target, coalesced input, LOD-controlled station shrink, stable generated-art two-car train, camera-visible, route-snapped, explicit timetable dwell, off-route gap rejected.");
    }

    private static void AssertSourceBackedMapContext(GameObject host)
    {
        var context = host.GetComponent<OsmMapContextLayer>();
        var waterFill = GameObject.Find("osm-water-fills")?.GetComponent<MeshFilter>()?.sharedMesh;
        var hanRiverFill = GameObject.Find("osm-han-river-fill")?.GetComponent<MeshFilter>()?.sharedMesh;
        var yeouidoLand = GameObject.Find("osm-yeouido-island-land")?.GetComponent<MeshFilter>()?.sharedMesh;
        var yeouidoShore = GameObject.Find("osm-yeouido-island-shoreline")?.GetComponent<MeshFilter>()?.sharedMesh;
        var primaryRoads = GameObject.Find("osm-road-primary")?.GetComponent<MeshFilter>()?.sharedMesh;
        var secondaryRoads = GameObject.Find("osm-road-secondary")?.GetComponent<MeshFilter>()?.sharedMesh;
        var tertiaryRoads = GameObject.Find("osm-road-tertiary")?.GetComponent<MeshFilter>()?.sharedMesh;
        if (context == null || waterFill == null || waterFill.triangles.Length == 0 ||
            hanRiverFill == null || hanRiverFill.triangles.Length == 0 ||
            yeouidoLand == null || yeouidoLand.triangles.Length == 0 ||
            yeouidoShore == null || yeouidoShore.vertexCount < 4 ||
            primaryRoads == null || secondaryRoads == null || tertiaryRoads == null ||
            primaryRoads.vertexCount == 0 || secondaryRoads.vertexCount == 0 || tertiaryRoads.vertexCount == 0)
        {
            throw new InvalidOperationException("The source-backed OSM water, Yeouido island, or road vector context is missing.");
        }

        var yeouidoCenter = new Vector3((float)((126.928 - 127.0) * 18.0), 0f, (float)((37.523 - 37.5) * 18.0));
        var islandBounds = yeouidoLand.bounds;
        if (!islandBounds.Contains(new Vector3(yeouidoCenter.x, islandBounds.center.y, yeouidoCenter.z)))
        {
            throw new InvalidOperationException("The source-backed Yeouido island mask does not cover its OSM center.");
        }
    }

    private static void AssertIndependentRouteMembersRemainSeparate()
    {
        var firstStart = new Vector3(0f, 0.03f, 0f);
        var firstCorner = new Vector3(1f, 0.03f, 0f);
        var firstEnd = new Vector3(1f, 0.03f, 1f);
        var secondStart = new Vector3(8f, 0.03f, 8f);
        var secondEnd = new Vector3(9f, 0.03f, 8f);
        var build = RailRouteMeshBuilder.Build(
            new System.Collections.Generic.List<System.Collections.Generic.IList<Vector3>>
            {
                new System.Collections.Generic.List<Vector3> { firstStart, firstCorner, firstEnd },
                new System.Collections.Generic.List<Vector3> { secondStart, secondEnd }
            },
            "independent-member-smoke"
        );
        if (!build.IsValid || build.sourceEdges.Count != 3 ||
            build.sourceEdges.Any(edge =>
                (edge.start - firstEnd).sqrMagnitude < 0.000001f &&
                (edge.end - secondStart).sqrMagnitude < 0.000001f))
        {
            throw new InvalidOperationException("Route builder invented a connection between independent OSM members.");
        }
    }

    private static void AssertReadableLabel(GameObject label, string stationID)
    {
        if (label == null || label.GetComponent<Renderer>() == null || label.transform.forward.y < 0.9f ||
            label.transform.up.z < 0.9f || label.transform.right.x > -0.9f || label.transform.localScale.x >= 0f)
        {
            var orientation = label == null
                ? "missing"
                : "forward=" + label.transform.forward + ", up=" + label.transform.up + ", right=" + label.transform.right;
            throw new InvalidOperationException("Station label " + stationID + " is missing or not camera-facing (" + orientation + ").");
        }
    }

    private static void AssertStationEntranceLayering(GameObject station)
    {
        if (station == null)
        {
            throw new InvalidOperationException("Station entrance layering cannot be checked without a station token.");
        }

        var lineAnchor = station.transform.Find("station-line-anchor");
        var entranceSign = station.transform.Find("station-entrance-sign");
        var label = FindStationLabel(station.name.Substring("station::".Length));
        var anchorRenderer = lineAnchor == null ? null : lineAnchor.GetComponent<Renderer>();
        var entranceRenderer = entranceSign == null ? null : entranceSign.GetComponent<Renderer>();
        var labelRenderer = label == null ? null : label.GetComponent<Renderer>();
        var entranceTextureName = entranceRenderer == null || entranceRenderer.sharedMaterial == null ||
            entranceRenderer.sharedMaterial.mainTexture == null
            ? string.Empty
            : entranceRenderer.sharedMaterial.mainTexture.name;
        if (anchorRenderer == null || entranceRenderer == null || entranceRenderer.sharedMaterial == null ||
            (entranceTextureName != "DotStationEntrance-choice3-v2" && entranceTextureName != "DotStationEntrance-v1") ||
            labelRenderer == null || labelRenderer.sortingOrder <= 1)
        {
            throw new InvalidOperationException("Selected 2D station entrance must render at the route-aligned token beneath its label.");
        }

        // A source-aligned entrance sign is a legible game-map landmark, not
        // a second station-sized disk. The selected visual target uses a
        // larger entrance token than the original compact prototype.
        var footprint = Mathf.Max(entranceSign.transform.localScale.x, entranceSign.transform.localScale.z);
        if (footprint <= 0f || footprint > 1.05f)
        {
            throw new InvalidOperationException("Station entrance badge footprint is outside the readable compact-token range: " + footprint + ".");
        }
    }

    private static float ExpectedTrainScreenPoints(RailWorldBridge bridge, float orthographicSize)
    {
        var reference = (float)typeof(RailWorldBridge)
            .GetField("overviewReferenceOrthographicSize", BindingFlags.Instance | BindingFlags.NonPublic)
            ?.GetValue(bridge);
        var ratio = Mathf.Max(1f, reference / Mathf.Max(0.0001f, orthographicSize));
        if (ratio >= 5f) return 38f;
        if (ratio >= 2f) return Mathf.Lerp(30f, 38f, Mathf.InverseLerp(2f, 5f, ratio));
        return Mathf.Lerp(22f, 30f, Mathf.InverseLerp(1f, 2f, ratio));
    }

    private static GameObject FindStationLabel(string stationID)
    {
        var name = "label::" + stationID;
        return Resources.FindObjectsOfTypeAll<GameObject>().FirstOrDefault(candidate => candidate.name == name);
    }

    private static Rect ScreenRect(Camera camera, Renderer renderer)
    {
        if (renderer == null)
        {
            throw new InvalidOperationException("Station label renderer is missing.");
        }
        var bounds = renderer.bounds;
        var min = new Vector2(float.PositiveInfinity, float.PositiveInfinity);
        var max = new Vector2(float.NegativeInfinity, float.NegativeInfinity);
        for (var x = 0; x < 2; x++) for (var y = 0; y < 2; y++) for (var z = 0; z < 2; z++)
        {
            var point = camera.WorldToScreenPoint(new Vector3(
                x == 0 ? bounds.min.x : bounds.max.x,
                y == 0 ? bounds.min.y : bounds.max.y,
                z == 0 ? bounds.min.z : bounds.max.z));
            min = Vector2.Min(min, point);
            max = Vector2.Max(max, point);
        }
        return Rect.MinMaxRect(min.x, min.y, max.x, max.y);
    }

    private static void AssertNoLabelOverlap(System.Collections.Generic.Dictionary<string, Rect> rects)
    {
        var entries = rects.ToArray();
        for (var i = 0; i < entries.Length; i++) for (var j = i + 1; j < entries.Length; j++)
        {
            var overlap = entries[i].Value;
            overlap.xMin += 1f;
            overlap.xMax -= 1f;
            overlap.yMin += 1f;
            overlap.yMax -= 1f;
            if (overlap.Overlaps(entries[j].Value))
            {
                throw new InvalidOperationException("Ordered station labels overlap at detail zoom: " + entries[i].Key + " / " + entries[j].Key + ".");
            }
        }
    }
}
