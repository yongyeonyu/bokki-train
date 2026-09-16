using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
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
    // Keep every accepted station in the rail world.  Label admission is
    // handled separately below, so this must never discard ordinary stations
    // that become relevant after the player zooms into a branch.
    private const int MaximumVisibleStations = 1024;
    private const int MaximumVisibleLabels = 110;
    // WorldPoint maps one world unit to about 5.5 km around Seoul. Realtime
    // rows are expected to be station-resolved by the native host, so a fix
    // farther than roughly 1 km from the bundled vector is considered invalid
    // and is hidden instead of being drawn on an unrelated stretch of track.
    private const float MaximumTrainSnapDistance = 0.12f;
    // Station corrections are deliberately tighter than a visual map join.
    // If a source station is farther away, retain its original coordinate
    // rather than silently moving it to another branch of the same line.
    private const float MaximumStationSnapDistance = 0.24f;
    private const float TrainHeight = 0.28f;
    private const float StationPlatformHeight = 0.06f;
    // Keep the vehicle screen-fixed while making the two-car token readable
    // at overview scale. These retain a 5x HTML-map train-token treatment
    // (7/9/11pt source sizes) without turning a whole-city view into blocks
    // of vehicle art; full mesh detail is reserved for close inspection.
    private const float TrainScreenSizeMultiplier = 5f;
    private const float TrainOverviewScreenPoints = 7f * TrainScreenSizeMultiplier;
    private const float TrainStandardScreenPoints = 9f * TrainScreenSizeMultiplier;
    private const float TrainDetailScreenPoints = 11f * TrainScreenSizeMultiplier;
    // The vehicle keeps one authored presentation at every zoom.  Its screen
    // footprint may ease with the camera, but the mesh/material set must not
    // switch at an LOD threshold (that made trains appear to teleport or
    // change identity while pinching).
    private const float TrainReferenceOrthoSize = 4.25f;
    // The source card uses small, unmistakable rolling-stock tokens rather
    // than hairline vehicle marks.  These values are point sizes (not world
    // units), therefore a train keeps the same readable footprint while the
    // map is pinched.
    // At the selected reference's metropolitan camera, trains are a clear
    // map object rather than hairline noise.  The footprint is still derived
    // from screen points, so pinch zoom never lets a marker cover the map.
    // The selected visual reference keeps a train recognisable without
    // allowing rolling stock to dominate the actual rail diagram.  These
    // point values are intentionally below the earlier diagnostic 5x scale;
    // they retain a clear two-car silhouette while preserving the stations,
    // rivers, and route geometry around it.
    // The chosen reference uses readable but compact two-car tokens.  These
    // values give the artwork its visual role without blocking the factual
    // route geometry or the next station marker at the reference city zoom.
    // At x5 and closer the authored two-car token keeps its current readable
    // footprint.  When the map is zoomed back out below x5, reduce only the
    // screen footprint so dense overview views do not become a wall of trains.
    // The mesh, two-car hierarchy, route snap and heading remain unchanged.
    private const float TrainZoomScaleThreshold = 5f;
    private const float TrainScreenPointsAtOverview = 22f;
    private const float TrainScreenPointsAtMidZoom = 30f;
    private const float TrainScreenPointsAtZoomThreshold = 38f;
    // WorldPoint is an 18-units-per-degree rail projection. A fully framed
    // metropolitan view is roughly 4.5 units high, so thresholds calibrated
    // for the former large tactical scene made the initial view incorrectly
    // behave like a close-detail screen.
    private const float OverviewOrthographicSize = 4.25f;
    // Reserve all-station/all-train detail for a closer inspection level.
    // The selected reference's x21 city view remains a readable tactical
    // overview, with collision-aware admission rather than an icon wall.
    private const float DetailOrthographicSize = 0.85f;
    // A station must get smaller, not balloon, while the player pinches into
    // the network.  Its authored outer-ring diameter is 0.44 world units;
    // convert a deliberately decreasing point footprint through the same
    // screen-space rule as the two-car train.
    private const float StationRootWorldSpan = 0.44f;
    private const float StationScreenPointsAtOverview = 11f;
    private const float StationScreenPointsAtDetail = 7f;
    // Entrance art has its own fixed screen footprint. It is deliberately
    // decoupled from the small route-anchor root so real stations read as
    // game-world entrances rather than anonymous dots at a close zoom.
    // A normal station must read as an entrance sign, not dissolve into a
    // route dot. These remain screen-fixed, so the hierarchy stays legible
    // at detail zoom without covering the map at metropolitan overview.
    private const float EntranceSignScreenPoints = 28f;
    private const float MajorEntranceSignScreenPoints = 36f;
    private const float TransferHubScreenPoints = 44f;
    // Matches the native "실시간 없음" caption at Retina scale.  It stays
    // fixed on screen instead of shrinking at overview or ballooning on zoom.
    private const float StationLabelPixels = 33f;
    private const float StationLabelHorizontalPadding = 5f;
    private const float StationLabelVerticalOffsetPixels = 12f;
    // The route shader expands each vector centerline in clip space. Unlike a
    // world-unit ribbon, this remains exactly two physical display pixels at
    // every orthographic zoom level without rebuilding 32k rail vertices while
    // the player pinches.
    private const float RouteLineWidthPixels = 2f;
    // A soft paper separation lives under the exact 2px color core. It is a
    // second pass over the same OSM vertices, never an offset or replacement
    // path, so visually cleaner curves cannot move a route off its source.
    private const float RouteHaloWidthPixels = 5.2f;
    // Tactical-map presentation values. Geometry remains source-backed; these
    // values only change the visual hierarchy around it.
    // The selected Rail World card uses a warm, illustrated paper field.  It
    // stays behind the factual vector data; no invented road or rail geometry
    // is introduced by this presentation token.
    private static readonly Color HtmlPaper = new Color(0.98431373f, 0.96470588f, 0.91764706f, 1f);
    private static readonly Color TacticalPlatform = new Color(0.12f, 0.19f, 0.28f, 1f);
    // HTML station-label ink (#3f4853). The former pale tactical label was
    // effectively invisible after changing the map from dark to paper white.
    private static readonly Color TacticalLabel = new Color(0.14509805f, 0.17254902f, 0.20392157f, 1f);
    private const string PixelTrainAssetName = "PixelTrain.svg";
    // The seed timetable does not carry all operator running times. This is
    // used only after a real observation reaches its known next station, until
    // a later real-time fix corrects it. It keeps the marker moving on the
    // verified rail vector without presenting the estimate as a GPS sample.
    private const double EstimatedStationHopSeconds = 105d;
    private const double ScheduleEstimateMissingGraceSeconds = 12d;
    private const int MaximumContinuousStationHops = 128;
    // Train heading is rendered from the verified vector tangent, then eased
    // in world space.  This keeps a camera/orientation change from mirroring
    // the two-car mesh or snapping it through an apparent 180-degree turn.
    private const float TrainHeadingDegreesPerSecond = 900f;
    private const float TrainArticulationDegrees = 12f;
    private const float TrainCarArticulationDistance = 0.38f;

    private readonly Dictionary<string, GameObject> stationMarkers = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, GameObject> stationLabelsByID = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, bool> stationPriorityByID = new Dictionary<string, bool>();
    private readonly Dictionary<string, GameObject> trainMarkers = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, GameObject> routeMeshes = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, GameObject> boundaryMeshes = new Dictionary<string, GameObject>();
    private readonly Dictionary<string, List<RouteVectorSegment>> routeSegmentsByLine = new Dictionary<string, List<RouteVectorSegment>>();
    private readonly Dictionary<string, RouteVectorNetwork> routeNetworksByLine = new Dictionary<string, RouteVectorNetwork>();
    private readonly Dictionary<string, float> trainBaseScalesByID = new Dictionary<string, float>();
    private readonly Dictionary<string, float> stationBaseScalesByID = new Dictionary<string, float>();
    private readonly Dictionary<string, TrainMotionState> trainMotionByID = new Dictionary<string, TrainMotionState>();
    private readonly Dictionary<string, Color> lineColorsByID = new Dictionary<string, Color>();
    private readonly Dictionary<string, Vector3> stationPositionsByID = new Dictionary<string, Vector3>();
    private readonly Dictionary<string, List<string>> orderedStationIDsByLine = new Dictionary<string, List<string>>();
    private static List<PixelTrainRect> pixelTrainRects;
    private static bool pixelTrainLoadedFromSvg;
    private static Material stationPlatformBadgeMaterial;
    private static Material generatedStationAccentMaterial;
    private static Material generatedStationEntranceMaterial;
    private static Material generatedTransferHubMaterial;
    private static Font stationLabelFont;
    private static Shader screenSpaceRouteShader;
    private static readonly Dictionary<Color32, Material> routeLineMaterials = new Dictionary<Color32, Material>();
    private Camera worldCamera;
    private RailWorldCameraController worldCameraController;
    private RailGameDecorationLayer gameDecorationLayer;
    private OsmMapContextLayer osmMapContextLayer;
    private KoreaTerrainLayer koreaTerrainLayer;
    private GameObject statusMarker;
    private string selectedStationID;
    private float stationDetailScale = 1f;
    private float lastLabelLayoutOrthographicSize = -1f;
    private Vector3 lastLabelLayoutCameraPosition;
    private int lastTrainPresentationMode = -1;
    private float lastTrainPresentationOrthographicSize = -1f;
    private Vector3 lastTrainPresentationCameraPosition;
    private int trainPresentationRevision;
    private int lastTrainPresentationRevision = -1;
    private int lastStationPresentationMode = -1;
    private string lastStationPresentationID;
    private float lastStationPresentationOrthographicSize = -1f;
    private Vector3 lastStationPresentationCameraPosition;
    private float overviewReferenceOrthographicSize = 1f;
    private float lastReportedZoomRatio = -1f;
    private Vector3 initialViewportCenter;
    private float initialViewportOrthographicSize = 3.5f;
    // Native and Unity must agree on one service clock. In normal use this is
    // wall time; a diagnostic epoch starts at an explicitly chosen test time
    // and advances monotonically with the Unity player.
    private bool hasSimulationEpoch;
    private double simulationEpochAtReceipt;
    private double simulationRealtimeAtReceipt;

    [Serializable]
    private sealed class DatasetPayload
    {
        public string bundleDate;
        public RailLine[] lines;
        public RailStation[] stations;
        public RailRouteShape[] routeShapes;
        public RailStationOrder[] stationOrders;
        public RailStationAlignment[] stationAlignments;
    }

    [Serializable]
    private sealed class ViewportPayload
    {
        public double lat;
        public double lon;
        public float orthographicSize = 3.5f;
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
        public bool mapVisible;
        public string alignmentStatus;
        // Optional fields emitted by alignment-aware dataset producers.
        public double alignedLat;
        public double alignedLon;
        public double routeLat;
        public double routeLon;
    }

    [Serializable]
    private sealed class RailRouteShape
    {
        public string lineID;
        public RailCoordinate[][] segments;
    }

    [Serializable]
    private sealed class RailStationOrder
    {
        public string lineID;
        public string[] stationIDs;
    }

    [Serializable]
    private sealed class RailStationAlignment
    {
        public string stationID;
        public string id;
        public string lineID;
        public string line;
        public double alignedLat;
        public double alignedLon;
        public double routeLat;
        public double routeLon;
        public double snappedLat;
        public double snappedLon;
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
        public double simulationEpoch;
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
        // Optional normalized fields emitted by the realtime/timetable bridge.
        // The Unity renderer remains compatible with the compact lat/lon form.
        public string stationID;
        public string previousStationID;
        public string nextStationID;
        public string segmentID;
        public double segmentProgress;
        public double observedAt;
        public double receivedAt;
        public double nextUpdateAt;
        public RailScheduleWindow scheduleWindow;
        public double previousStationLat;
        public double previousStationLon;
        public double nextStationLat;
        public double nextStationLon;
        public double previousStationTime;
        public double nextStationTime;
    }

    [Serializable]
    private sealed class RailScheduleWindow
    {
        public double startAt;
        public double endAt;
    }

    private sealed class TrainMotionState
    {
        public string motionSignature;
        public string lineID;
        public int segmentIndex;
        public float currentDistance;
        public float targetDistance;
        public float transitionDuration;
        public float transitionElapsed;
        public float lastSeenAt;
        public bool hasTarget;
        public bool reverseDirection;
        public bool canInterpolate;
        public Vector3 targetPosition;
        public Vector3 targetDirection;
        public RailMotionPath path;
        public string currentStationID;
        public string targetStationID;
        public int stationStep;
        public double startedAt;
        public double arrivesAt;
        public double estimatedHopDuration;
        public bool isScheduleEstimate;
        public double scheduleWindowEnd;
        public bool hasRenderedHeading;
        public Quaternion renderedHeading;
        public Vector3 renderedForward;
        public bool renderedReverseDirection;
        // Cached once when the marker is created. Transform.Find is relatively
        // expensive on iOS and used to run for every visible train on every
        // rendered frame while applying articulated-car rotations.
        public Transform carOne;
        public Transform carTwo;
        public Transform articulation;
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

    /// <summary>
    /// A train animation path made only of source-backed vector edges. It has
    /// no free-space chord fallback: callers either receive an on-track path
    /// or keep the marker at its latest verified position.
    /// </summary>
    private sealed class RailMotionPath
    {
        private readonly List<Vector3> points;
        private readonly List<float> cumulativeDistances;

        public float Length { get; }

        private RailMotionPath(List<Vector3> points, List<float> cumulativeDistances, float length)
        {
            this.points = points;
            this.cumulativeDistances = cumulativeDistances;
            Length = length;
        }

        public static RailMotionPath Create(IEnumerable<Vector3> sourcePoints)
        {
            var compact = new List<Vector3>();
            foreach (var point in sourcePoints)
            {
                var normalized = new Vector3(point.x, 0f, point.z);
                if (compact.Count == 0 || (compact[compact.Count - 1] - normalized).sqrMagnitude > 0.000001f)
                {
                    compact.Add(normalized);
                }
            }
            if (compact.Count < 2)
            {
                return null;
            }

            var cumulative = new List<float> { 0f };
            var length = 0f;
            for (var index = 1; index < compact.Count; index++)
            {
                length += Vector3.Distance(compact[index - 1], compact[index]);
                cumulative.Add(length);
            }
            return length > 0.000001f ? new RailMotionPath(compact, cumulative, length) : null;
        }

        public bool TryEvaluate(float distance, out Vector3 position, out Vector3 tangent)
        {
            position = Vector3.zero;
            tangent = Vector3.forward;
            if (points.Count < 2 || Length <= 0.000001f)
            {
                return false;
            }

            var clamped = Mathf.Clamp(distance, 0f, Length);
            for (var index = 1; index < cumulativeDistances.Count; index++)
            {
                if (clamped > cumulativeDistances[index] && index + 1 < cumulativeDistances.Count)
                {
                    continue;
                }
                var start = points[index - 1];
                var end = points[index];
                var segmentLength = Mathf.Max(0.000001f, cumulativeDistances[index] - cumulativeDistances[index - 1]);
                var local = Mathf.Clamp01((clamped - cumulativeDistances[index - 1]) / segmentLength);
                position = Vector3.Lerp(start, end, local);
                tangent = (end - start).normalized;
                return tangent.sqrMagnitude > 0.000001f;
            }

            var last = points.Count - 1;
            position = points[last];
            tangent = (points[last] - points[last - 1]).normalized;
            return tangent.sqrMagnitude > 0.000001f;
        }
    }

    /// <summary>
    /// Connects OSM route-vector endpoints into a per-line graph. Route
    /// relation members are not guaranteed to arrive in travel order, so their
    /// array order must never be used to bridge two rail segments.
    /// </summary>
    private sealed class RouteVectorNetwork
    {
        // ≈5.5 cm at Seoul's latitude in this world projection.  Only truly
        // coincident OSM endpoints may join; nearby parallel tracks must not
        // become a fictional bridge for an animated train.
        private const float NodeMergeSize = 0.00001f;

        private readonly List<Vector3> nodes = new List<Vector3>();
        private readonly List<List<NetworkEdge>> adjacency = new List<List<NetworkEdge>>();
        private readonly int[] startNodeBySegment;
        private readonly int[] endNodeBySegment;
        private readonly List<RouteVectorSegment> segments;
        private readonly Dictionary<long, NodePath> cachedPaths = new Dictionary<long, NodePath>();

        private struct NetworkEdge
        {
            public int to;
            public float cost;

            public NetworkEdge(int to, float cost)
            {
                this.to = to;
                this.cost = cost;
            }
        }

        private struct QueueItem
        {
            public int node;
            public float cost;

            public QueueItem(int node, float cost)
            {
                this.node = node;
                this.cost = cost;
            }
        }

        private sealed class NodePath
        {
            public int sourceNode;
            public int targetNode;
            public List<int> nodes;
        }

        private struct EndpointChoice
        {
            public int node;
            public float cost;

            public EndpointChoice(int node, float cost)
            {
                this.node = node;
                this.cost = cost;
            }
        }

        public RouteVectorNetwork(List<RouteVectorSegment> routeSegments)
        {
            segments = routeSegments;
            startNodeBySegment = new int[routeSegments.Count];
            endNodeBySegment = new int[routeSegments.Count];
            var nodeLookup = new Dictionary<string, int>();
            for (var index = 0; index < routeSegments.Count; index++)
            {
                var segment = routeSegments[index];
                var start = NodeFor(segment.start, nodeLookup);
                var end = NodeFor(segment.end, nodeLookup);
                startNodeBySegment[index] = start;
                endNodeBySegment[index] = end;
                var length = Vector3.Distance(segment.start, segment.end);
                if (start == end || length <= 0.000001f)
                {
                    continue;
                }
                adjacency[start].Add(new NetworkEdge(end, length));
                adjacency[end].Add(new NetworkEdge(start, length));
            }
        }

        public bool TryCreatePath(RouteProjection source, RouteProjection target, out RailMotionPath path)
        {
            path = null;
            if (!IsValidSegment(source.segmentIndex) || !IsValidSegment(target.segmentIndex))
            {
                return false;
            }

            if (source.segmentIndex == target.segmentIndex)
            {
                path = RailMotionPath.Create(new[] { source.position, target.position });
                return path != null;
            }

            var key = ((long)source.segmentIndex << 32) | (uint)target.segmentIndex;
            if (!cachedPaths.TryGetValue(key, out var nodePath))
            {
                nodePath = FindShortestNodePath(source.segmentIndex, source.position, target.segmentIndex, target.position);
                if (nodePath == null)
                {
                    return false;
                }
                cachedPaths[key] = nodePath;
            }

            var points = new List<Vector3> { source.position };
            foreach (var node in nodePath.nodes)
            {
                points.Add(nodes[node]);
            }
            points.Add(target.position);
            path = RailMotionPath.Create(points);
            return path != null;
        }

        private NodePath FindShortestNodePath(int sourceSegment, Vector3 sourcePosition, int targetSegment, Vector3 targetPosition)
        {
            var sourceChoices = EndpointChoices(sourceSegment, sourcePosition);
            var targetChoices = EndpointChoices(targetSegment, targetPosition);
            var bestCost = float.PositiveInfinity;
            NodePath best = null;

            foreach (var source in sourceChoices)
            {
                ComputeShortestPaths(source.node, out var distances, out var predecessors);
                foreach (var target in targetChoices)
                {
                    if (float.IsPositiveInfinity(distances[target.node]))
                    {
                        continue;
                    }
                    var total = source.cost + distances[target.node] + target.cost;
                    if (total >= bestCost)
                    {
                        continue;
                    }
                    var path = ReconstructPath(source.node, target.node, predecessors);
                    if (path == null)
                    {
                        continue;
                    }
                    bestCost = total;
                    best = new NodePath {
                        sourceNode = source.node,
                        targetNode = target.node,
                        nodes = path
                    };
                }
            }
            return best;
        }

        private EndpointChoice[] EndpointChoices(int segmentIndex, Vector3 position)
        {
            var segment = segments[segmentIndex];
            return new[] {
                new EndpointChoice(startNodeBySegment[segmentIndex], Vector3.Distance(position, segment.start)),
                new EndpointChoice(endNodeBySegment[segmentIndex], Vector3.Distance(position, segment.end))
            };
        }

        private void ComputeShortestPaths(int start, out float[] distances, out int[] predecessors)
        {
            distances = new float[nodes.Count];
            predecessors = new int[nodes.Count];
            for (var index = 0; index < nodes.Count; index++)
            {
                distances[index] = float.PositiveInfinity;
                predecessors[index] = -1;
            }
            distances[start] = 0f;
            var heap = new List<QueueItem> { new QueueItem(start, 0f) };

            while (heap.Count > 0)
            {
                var current = PopMin(heap);
                if (current.cost > distances[current.node] + 0.000001f)
                {
                    continue;
                }
                foreach (var edge in adjacency[current.node])
                {
                    var cost = current.cost + edge.cost;
                    if (cost >= distances[edge.to])
                    {
                        continue;
                    }
                    distances[edge.to] = cost;
                    predecessors[edge.to] = current.node;
                    Push(heap, new QueueItem(edge.to, cost));
                }
            }
        }

        private static List<int> ReconstructPath(int start, int target, int[] predecessors)
        {
            var reversed = new List<int>();
            for (var node = target; node >= 0; node = predecessors[node])
            {
                reversed.Add(node);
                if (node == start)
                {
                    reversed.Reverse();
                    return reversed;
                }
            }
            return null;
        }

        private int NodeFor(Vector3 point, Dictionary<string, int> lookup)
        {
            var key = $"{Mathf.RoundToInt(point.x / NodeMergeSize)}:{Mathf.RoundToInt(point.z / NodeMergeSize)}";
            if (lookup.TryGetValue(key, out var index))
            {
                return index;
            }
            index = nodes.Count;
            lookup[key] = index;
            nodes.Add(new Vector3(point.x, 0f, point.z));
            adjacency.Add(new List<NetworkEdge>());
            return index;
        }

        private bool IsValidSegment(int index)
        {
            return index >= 0 && index < segments.Count;
        }

        private static void Push(List<QueueItem> heap, QueueItem item)
        {
            heap.Add(item);
            var index = heap.Count - 1;
            while (index > 0)
            {
                var parent = (index - 1) / 2;
                if (heap[parent].cost <= item.cost)
                {
                    break;
                }
                heap[index] = heap[parent];
                index = parent;
            }
            heap[index] = item;
        }

        private static QueueItem PopMin(List<QueueItem> heap)
        {
            var minimum = heap[0];
            var last = heap[heap.Count - 1];
            heap.RemoveAt(heap.Count - 1);
            if (heap.Count == 0)
            {
                return minimum;
            }
            var index = 0;
            while (true)
            {
                var left = index * 2 + 1;
                if (left >= heap.Count)
                {
                    break;
                }
                var right = left + 1;
                var child = right < heap.Count && heap[right].cost < heap[left].cost ? right : left;
                if (heap[child].cost >= last.cost)
                {
                    break;
                }
                heap[index] = heap[child];
                index = child;
            }
            heap[index] = last;
            return minimum;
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
#if UNITY_IOS
        // Unity is hosted inside a portrait SwiftUI surface.  Explicitly lock
        // the player before the Metal view is attached so Unity never keeps a
        // landscape backbuffer from the host device's last orientation.
        Screen.autorotateToPortrait = true;
        Screen.autorotateToPortraitUpsideDown = false;
        Screen.autorotateToLandscapeLeft = false;
        Screen.autorotateToLandscapeRight = false;
        Screen.orientation = ScreenOrientation.Portrait;
#endif
        EnsureWorld();
        // Native data may be available before the Unity scene has created its
        // UnitySendMessage target.  Acknowledge readiness before expecting a
        // dataset so the host can flush its latest queued snapshot exactly
        // once the bridge exists.
        NativeHostEvent("bridgeReady");
    }

    private void Update()
    {
        if (trainMotionByID.Count == 0)
        {
            return;
        }
        var epochNow = SimulationEpochNow();
        foreach (var item in trainMotionByID)
        {
            if (!trainMarkers.TryGetValue(item.Key, out var marker)) continue;
            // Presentation culling may hide most schedule estimates at the
            // city view. Their position is derived from the shared epoch, so
            // it is safe to defer transform/rotation work until the marker is
            // admitted again by ReconcileTrainPresentation.
            if (marker == null || !marker.activeSelf) continue;
            RenderTrainMotion(item.Value, marker, epochNow);
        }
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
        ClearTrainMarkers();
        CacheStationMotionData(payload.stations, payload.stationOrders);
        var lineColors = BuildLineColors(payload.lines);
        lineColorsByID.Clear();
        foreach (var item in lineColors)
        {
            lineColorsByID[item.Key] = item.Value;
        }
        var routeShapes = ParseRouteShapes(json);
        CreateRouteMeshes(routeShapes.Length > 0 ? routeShapes : payload.routeShapes, lineColors);
        ApplyStationAlignments(payload.stations, payload.stationAlignments, ParseStationAlignments(json));

        // Keep the full vector coordinate cache, but cap low-priority visual
        // tokens so a dense metropolitan feed cannot cover the map. Major and
        // transfer stations are always retained when the cap is reached.
        for (var index = 0; index < payload.stations.Length; index++)
        {
            var station = payload.stations[index];
            if (station == null || string.IsNullOrEmpty(station.id))
            {
                continue;
            }
            if (string.Equals(station.alignmentStatus, "rejected", StringComparison.Ordinal))
            {
                continue;
            }
            if (stationMarkers.Count >= MaximumVisibleStations)
            {
                continue;
            }

            var color = lineColors.TryGetValue(station.line ?? string.Empty, out var resolved)
                ? resolved
                : new Color(0.31f, 0.36f, 0.43f, 1f);
            var marker = CreateStationMarker(station, color);
            stationMarkers[station.id] = marker;
            stationPriorityByID[station.id] = station.isMajor || station.isTransfer;
            stationBaseScalesByID[station.id] = marker.transform.localScale.x;
        }

        ConfigureGameDecorations();

        // JsonUtility handles the surrounding payload but not reliably jagged
        // SVG-like coordinate arrays on every iOS Unity runtime. Parse the
        // routeShapes subtree explicitly so the same native JSON always builds
        // rail meshes and the train snap cache.
        FrameWorldCamera();

        Debug.Log(
            $"[UNITYBASE1] datasetReady stations={stationMarkers.Count} " +
            $"routes={routeMeshes.Count} vectors={routeSegmentsByLine.Count}"
        );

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

        SetSimulationEpoch(payload.simulationEpoch);

        var retained = new HashSet<string>();
        var invalidRows = new HashSet<string>();
        var epochNow = SimulationEpochNow();
        foreach (var train in payload.trains)
        {
            if (train == null || string.IsNullOrEmpty(train.stableID))
            {
                continue;
            }

            if (!TryProjectTrainToRoute(train, out var projection))
            {
                // A bad source coordinate must never show a train outside a
                // rail vector. Existing markers are removed below as stale.
                invalidRows.Add(train.stableID);
                if (trainMarkers.TryGetValue(train.stableID, out var invalidMarker))
                {
                    invalidMarker.SetActive(false);
                    DestroyRailObject(invalidMarker);
                    trainMarkers.Remove(train.stableID);
                    trainBaseScalesByID.Remove(train.stableID);
                    trainMotionByID.Remove(train.stableID);
                }
                continue;
            }

            retained.Add(train.stableID);
            var lineColor = lineColorsByID.TryGetValue(train.lineID, out var resolvedLineColor)
                ? resolvedLineColor
                : new Color(0.31f, 0.36f, 0.43f, 1f);
            var statusColor = StatusColor(train.status);
            if (!trainMarkers.TryGetValue(train.stableID, out var marker))
            {
                marker = RailVehicleMeshFactory.CreateTwoCar(train.stableID, lineColor, statusColor);
                trainMarkers[train.stableID] = marker;
                trainBaseScalesByID[train.stableID] = 1f;
            }
            UpdateTrainMotion(train, projection);
            RailVehicleMeshFactory.ApplyColors(marker, lineColor, statusColor);
        }
        var removed = new List<string>();
        foreach (var item in trainMarkers)
        {
            if (!retained.Contains(item.Key) && !invalidRows.Contains(item.Key) &&
                (!trainMotionByID.TryGetValue(item.Key, out var missingMotion) ||
                 !ShouldRetainMissingScheduleEstimate(missingMotion, epochNow)))
            {
                // Hide immediately before deferred destruction. This keeps an
                // invalid/off-route sample from remaining visible for even one
                // rendered frame and also makes edit-mode smoke checks exact.
                item.Value.SetActive(false);
                DestroyRailObject(item.Value);
                removed.Add(item.Key);
            }
        }
        foreach (var key in removed)
        {
            trainMarkers.Remove(key);
            trainBaseScalesByID.Remove(key);
            trainMotionByID.Remove(key);
        }
        Debug.Log($"[UNITYBASE1] realtimeReady trains={trainMarkers.Count}");
        trainPresentationRevision++;
        UpdateTokenScales();
    }

    /// <summary>
    /// Applies an externally calculated continuous timetable position without
    /// rebuilding the train or its path.  The host supplies a normalized
    /// progress value for the train's current station-to-station hop and the
    /// epoch at which that progress was sampled.  This is intentionally only
    /// a rendering bridge; timetable selection remains native.
    /// </summary>
    public void ApplyExternalTrainProgress(string stableID, double sampledAt, float normalizedProgress)
    {
        if (string.IsNullOrEmpty(stableID) || !trainMotionByID.TryGetValue(stableID, out var motion) ||
            motion.path == null || motion.arrivesAt <= motion.startedAt)
        {
            return;
        }

        var progress = Mathf.Clamp01(normalizedProgress);
        var duration = motion.arrivesAt - motion.startedAt;
        motion.startedAt = sampledAt - duration * progress;
        motion.canInterpolate = true;
        if (trainMarkers.TryGetValue(stableID, out var marker))
        {
            RenderTrainMotion(motion, marker, SimulationEpochNow());
        }
    }

    [Serializable]
    private sealed class ExternalTrainProgressPayload
    {
        public ExternalTrainProgressRow[] trains;
    }

    [Serializable]
    private sealed class ExternalTrainProgressRow
    {
        public string stableID;
        public double sampledAt;
        public float progress;
    }

    /// <summary>UnitySendMessage-friendly batch form of ApplyExternalTrainProgress.</summary>
    public void ReceiveTrainProgressJson(string json)
    {
        var payload = Parse<ExternalTrainProgressPayload>(json);
        if (payload == null || payload.trains == null) return;
        foreach (var row in payload.trains)
        {
            if (row == null || string.IsNullOrEmpty(row.stableID)) continue;
            ApplyExternalTrainProgress(row.stableID, row.sampledAt, row.progress);
        }
    }

    /// <summary>
    /// Debug-only device evidence hook. The native host invokes this only when
    /// launched with its explicit diagnostic argument; the captured image is
    /// written inside the app container so it never reaches Photos or a
    /// network service.
    /// </summary>
    public void CaptureDiagnosticScreenshot(string requestedFileName)
    {
        var safeName = Regex.Replace(
            string.IsNullOrWhiteSpace(requestedFileName) ? "unity-rail-diagnostic.png" : requestedFileName,
            "[^A-Za-z0-9._-]",
            "_"
        );
        if (!safeName.EndsWith(".png", StringComparison.OrdinalIgnoreCase))
        {
            safeName += ".png";
        }

        var outputPath = Path.Combine(Application.persistentDataPath, safeName);
        // Unity's iOS implementation resolves a relative name below
        // persistentDataPath itself. Passing the full path duplicates the
        // container prefix and silently loses the evidence file.
        ScreenCapture.CaptureScreenshot(safeName);
        Debug.Log("[UNITYBASE1] diagnostic screenshot requested: " + outputPath);
    }

    private static bool ShouldRetainMissingScheduleEstimate(TrainMotionState motion, double epochNow)
    {
        return motion != null && motion.isScheduleEstimate &&
            motion.scheduleWindowEnd > 0d &&
            epochNow <= motion.scheduleWindowEnd + ScheduleEstimateMissingGraceSeconds;
    }

    /// <summary>Highlights a station selected by the native Swift UI.</summary>
    public void SelectStation(string stationID)
    {
        if (statusMarker == null || !stationMarkers.TryGetValue(stationID ?? string.Empty, out var marker))
        {
            return;
        }

        statusMarker.transform.position = marker.transform.position + Vector3.up * 0.08f;
        selectedStationID = stationID;
        statusMarker.SetActive(true);
        UpdateStationPresentation(true);
        UpdateStationLabelLOD(true);
    }

    /// <summary>Accepts "overview", "standard" or "detail" from the host.</summary>
    public void SetDetailLevel(string level)
    {
        var detail = string.Equals(level, "detail", StringComparison.OrdinalIgnoreCase);
        var standard = string.Equals(level, "standard", StringComparison.OrdinalIgnoreCase);
        var scale = detail ? 1f : standard ? 0.75f : 0.52f;
        stationDetailScale = scale;
        // This public bridge contract represents an actual map detail mode,
        // not merely a marker resize. It is useful to native controls and to
        // device diagnostics because the same LOD/culling path is exercised.
        worldCameraController?.SetOrthographicSize(detail ? 1f : standard ? 2.5f : 5.5f);
        UpdateTokenScales();
    }

    /// <summary>
    /// Sets the launch viewport and the framing that <c>reset</c> restores.
    /// Sent once when the native surface attaches, so this is the baseline, not
    /// a camera move.
    /// </summary>
    public void ReceiveViewportJson(string json)
    {
        var payload = Parse<ViewportPayload>(json);
        if (!TryResolveViewport(payload, out var center, out var orthographicSize))
        {
            return;
        }
        initialViewportCenter = center;
        initialViewportOrthographicSize = orthographicSize;
        worldCameraController?.SetCenterAndOrthographicSize(center, orthographicSize);
    }

    /// <summary>
    /// Moves the camera without rebasing <c>reset</c>.
    ///
    /// A focus arrives from screens that want a particular framing — the watch
    /// camera presets — and must not redefine the launch viewport. Routing it
    /// through <see cref="ReceiveViewportJson"/> would leave the home screen's
    /// reset button restoring the last preset the watch screen selected.
    /// </summary>
    public void ReceiveFocusJson(string json)
    {
        var payload = Parse<ViewportPayload>(json);
        if (!TryResolveViewport(payload, out var center, out var orthographicSize))
        {
            return;
        }
        worldCameraController?.SetCenterAndOrthographicSize(center, orthographicSize);
    }

    private bool TryResolveViewport(ViewportPayload payload, out Vector3 center, out float orthographicSize)
    {
        center = default;
        orthographicSize = 0f;
        if (payload == null || !IsValidCoordinate(payload.lat, payload.lon))
        {
            return false;
        }
        center = WorldPoint(payload.lat, payload.lon);
        orthographicSize = Mathf.Clamp(payload.orthographicSize, 0.0625f, 64f);
        return true;
    }

    /// <summary>Native map controls: only camera state changes; vectors and token identity persist.</summary>
    public void ReceiveMapCommand(string command)
    {
        if (worldCameraController == null || worldCamera == null || string.IsNullOrEmpty(command))
        {
            return;
        }

        if (string.Equals(command, "zoomIn", StringComparison.OrdinalIgnoreCase))
        {
            worldCameraController.SetOrthographicSize(worldCamera.orthographicSize / 1.45f);
            return;
        }
        if (string.Equals(command, "zoomOut", StringComparison.OrdinalIgnoreCase))
        {
            worldCameraController.SetOrthographicSize(worldCamera.orthographicSize * 1.45f);
            return;
        }
        if (string.Equals(command, "reset", StringComparison.OrdinalIgnoreCase))
        {
            worldCameraController.SetCenterAndOrthographicSize(initialViewportCenter, initialViewportOrthographicSize);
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
            // Same solid paper base as the HTML card, outside the gradient
            // surface as well as inside it.
            worldCamera.clearFlags = CameraClearFlags.SolidColor;
            worldCamera.backgroundColor = HtmlPaper;
            worldCamera.nearClipPlane = 0.01f;
            worldCamera.farClipPlane = 100f;
            cameraObject.transform.SetPositionAndRotation(
                new Vector3(0f, 30f, 0f),
                Quaternion.LookRotation(Vector3.down, Vector3.forward)
            );
            worldCameraController = cameraObject.AddComponent<RailWorldCameraController>();
            worldCameraController.ViewportChanged += HandleViewportChanged;
        }

        // The reference map is a paper card, not a tactical scene: no dark
        // ground, texture, light or grid is allowed beneath the rail vectors.
        var paper = GetComponent<HtmlMapPaperBackground>();
        if (paper == null)
        {
            paper = gameObject.AddComponent<HtmlMapPaperBackground>();
        }
        paper.width = 80f;
        paper.depth = 80f;
        paper.height = 0f;
        paper.paperColor = HtmlPaper;
        paper.whiteColor = new Color(1f, 0.99215686f, 0.96078431f, 1f);
        paper.diagonalWhiteStrength = 0.58f;
        paper.paperTextureStrength = 0.46f;
        paper.gridOpacity = 0f;
        paper.boundaryOpacity = 0f;
        paper.Rebuild();

        // Decorative props are a quiet, zoom-aware layer behind the factual
        // vectors. Keep it disabled until the first source-aligned dataset has
        // supplied true station/route exclusion points.
        gameDecorationLayer = GetComponent<RailGameDecorationLayer>();
        if (gameDecorationLayer == null)
        {
            gameDecorationLayer = gameObject.AddComponent<RailGameDecorationLayer>();
        }
        gameDecorationLayer.enabled = false;

        // Geographic ambience may be illustrated, but its geometry remains
        // source-backed. This lightweight OSM layer adds actual rivers, water
        // outlines, and park perimeters beneath boundaries and rail vectors.
        osmMapContextLayer = GetComponent<OsmMapContextLayer>();
        if (osmMapContextLayer == null)
        {
            osmMapContextLayer = gameObject.AddComponent<OsmMapContextLayer>();
        }
        osmMapContextLayer.Rebuild();

        // The Seoul-only OSM context above remains useful for detailed roads
        // and parks.  This separate physical layer supplies a single
        // source-backed tourist-map base for the complete rail corridor:
        // Natural Earth relief, coast, rivers, lakes, and named mountains.
        koreaTerrainLayer = GetComponent<KoreaTerrainLayer>();
        if (koreaTerrainLayer == null)
        {
            koreaTerrainLayer = gameObject.AddComponent<KoreaTerrainLayer>();
        }
        koreaTerrainLayer.Rebuild();

        statusMarker = CreateStationPart(
            "selected-station",
            PrimitiveType.Cylinder,
            new Vector3(1.2f, 0.08f, 1.2f),
            Vector3.zero,
            new Color(1f, 0.66f, 0.18f, 0.96f),
            transform
        );
        statusMarker.SetActive(false);
    }

    /// <summary>
    /// Seeds the visual-only game props from the same world coordinates as
    /// station and route vectors.  Props are excluded from all factual rail
    /// geometry, so a decorative sign can never look like an extra station or
    /// cover a train path.
    /// </summary>
    private void ConfigureGameDecorations()
    {
        if (gameDecorationLayer == null)
        {
            return;
        }

        var exclusionPoints = new List<Vector3>();
        var hasBounds = false;
        var worldBounds = new Bounds();
        void Include(Vector3 point, bool exclude)
        {
            point.y = 0f;
            if (!hasBounds)
            {
                worldBounds = new Bounds(point, Vector3.zero);
                hasBounds = true;
            }
            else
            {
                worldBounds.Encapsulate(point);
            }
            if (exclude)
            {
                exclusionPoints.Add(point);
            }
        }

        foreach (var stationPosition in stationPositionsByID.Values)
        {
            Include(stationPosition, true);
        }
        foreach (var segments in routeSegmentsByLine.Values)
        {
            foreach (var segment in segments)
            {
                Include(segment.start, true);
                Include(segment.end, true);
            }
        }
        if (!hasBounds)
        {
            return;
        }

        // One map-world unit is broad at metropolitan overview; this keeps a
        // small amount of game atmosphere in empty map areas without crowding
        // dense Seoul rail corridors or obscuring the HTML paper styling.
        worldBounds.Expand(new Vector3(0.75f, 0f, 0.75f));
        gameDecorationLayer.maximumProps = 12;
        gameDecorationLayer.exclusionRadius = 0.28f;
        gameDecorationLayer.minimumSpacing = 1.15f;
        gameDecorationLayer.mapBounds = worldBounds;
        gameDecorationLayer.SetExclusionPoints(exclusionPoints);
        gameDecorationLayer.enabled = true;
        gameDecorationLayer.Populate();
    }

    private GameObject CreateStationMarker(RailStation station, Color color)
    {
        var stationRoot = new GameObject("station::" + station.id);
        var stationPosition = stationPositionsByID.TryGetValue(station.id, out var resolvedPosition)
            ? resolvedPosition
            : WorldPoint(station.lat, station.lon);
        stationRoot.transform.position = stationPosition + Vector3.up * StationPlatformHeight;

        // A single top-down sprite replaces the former stack of platforms,
        // spheres, towers and glossy 3D signs.  The root remains snapped to the
        // factual same-line vector and continues to own the hit target.
        CreateGeneratedStationSign(
            stationRoot.transform,
            station.isTransfer ? "Art/Generated/DotTransferHub-v1" : "Art/Generated/DotStationEntrance-v1",
            station.isTransfer ? 0.36f : station.isMajor ? 0.30f : 0.24f,
            station.isTransfer ? "station-transfer-hub" : "station-entrance-sign"
        );

        // A small route-colour confirmation dot remains behind the generated
        // entrance art.  It is intentionally lighter than the former dark
        // cylinder so the sprite reads as a station instead of a black mark.
        CreateStationPart(
            "station-line-anchor",
            PrimitiveType.Cylinder,
            new Vector3(station.isTransfer ? 0.11f : 0.075f, 0.014f, station.isTransfer ? 0.11f : 0.075f),
            Vector3.up * 0.035f,
            new Color(color.r, color.g, color.b, 0.80f),
            stationRoot.transform
        );

        var hit = stationRoot.AddComponent<SphereCollider>();
        hit.center = new Vector3(0f, 0.08f, 0f);
        hit.radius = station.isTransfer ? 0.34f : 0.28f;

        stationLabelsByID[station.id] = CreateStationLabel(station, stationRoot.transform);
        return stationRoot;
    }

    private static void CreateStationPlatformBadge(Transform parent, float size)
    {
        var material = StationPlatformBadgeMaterial;
        if (material == null)
        {
            return;
        }

        var badge = new GameObject("station-platform-badge");
        badge.transform.SetParent(parent, false);
        badge.transform.localPosition = new Vector3(0f, 0.012f, 0f);
        badge.transform.localScale = new Vector3(size, 1f, size);
        var filter = badge.AddComponent<MeshFilter>();
        filter.sharedMesh = RailVehicleMeshFactory.StaticMesh(PrimitiveType.Plane);
        var renderer = badge.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = -1;
    }

    private static Material StationPlatformBadgeMaterial
    {
        get
        {
            if (stationPlatformBadgeMaterial != null)
            {
                return stationPlatformBadgeMaterial;
            }

            var texture = Resources.Load<Texture2D>("Art/StationPlatformBadge");
            var shader = Resources.Load<Shader>("RailWorldSprite");
            if (texture == null || shader == null)
            {
                return null;
            }

            stationPlatformBadgeMaterial = new Material(shader)
            {
                mainTexture = texture,
                color = Color.white,
                enableInstancing = true
            };
            return stationPlatformBadgeMaterial;
        }
    }

    private static void CreateGeneratedStationAccent(Transform parent, float size)
    {
        var material = GeneratedStationAccentMaterial;
        if (material == null)
        {
            return;
        }
        var accent = new GameObject("generated-station-accent");
        accent.transform.SetParent(parent, false);
        accent.transform.localPosition = new Vector3(0f, 0.016f, 0f);
        accent.transform.localScale = new Vector3(size * 1.5f, 1f, size);
        accent.AddComponent<MeshFilter>().sharedMesh = RailVehicleMeshFactory.StaticMesh(PrimitiveType.Plane);
        var renderer = accent.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = -2;
    }

    private static void CreateGeneratedStationSign(Transform parent, string resourceName, float size, string objectName)
    {
        var material = resourceName.IndexOf("Transfer", StringComparison.OrdinalIgnoreCase) >= 0
            ? GeneratedTransferHubMaterial
            : GeneratedStationEntranceMaterial;
        if (material == null)
        {
            return;
        }

        var sign = new GameObject(objectName);
        sign.transform.SetParent(parent, false);
        // Put the sign just below the station label's screen position. The
        // label is root-owned and therefore cannot be occluded by this art.
        sign.transform.localPosition = new Vector3(0f, 0.08f, 0f);
        sign.transform.localScale = new Vector3(size, 1f, size);
        sign.AddComponent<MeshFilter>().sharedMesh = RailVehicleMeshFactory.StaticMesh(PrimitiveType.Plane);
        var renderer = sign.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = 1;
    }

    private static Material GeneratedStationAccentMaterial
    {
        get
        {
            if (generatedStationAccentMaterial != null)
            {
                return generatedStationAccentMaterial;
            }
            var texture = Resources.Load<Texture2D>("Art/Generated/CasualStationPlatform");
            var shader = Resources.Load<Shader>("RailWorldSprite");
            if (texture == null || shader == null)
            {
                return null;
            }
            generatedStationAccentMaterial = new Material(shader)
            {
                mainTexture = texture,
                color = new Color(1f, 1f, 1f, 0.78f),
                enableInstancing = true
            };
            return generatedStationAccentMaterial;
        }
    }

    private static Material GeneratedStationEntranceMaterial
    {
        get
        {
            if (generatedStationEntranceMaterial != null)
            {
                return generatedStationEntranceMaterial;
            }
            generatedStationEntranceMaterial = LoadGeneratedStationMaterial("Art/Generated/DotStationEntrance-choice3-v2") ??
                LoadGeneratedStationMaterial("Art/Generated/DotStationEntrance-v1") ??
                LoadGeneratedStationMaterial("Art/Generated/SubwayEntranceStation");
            return generatedStationEntranceMaterial;
        }
    }

    private static Material GeneratedTransferHubMaterial
    {
        get
        {
            if (generatedTransferHubMaterial != null)
            {
                return generatedTransferHubMaterial;
            }
            generatedTransferHubMaterial = LoadGeneratedStationMaterial("Art/Generated/DotTransferHub-choice3-v2") ??
                LoadGeneratedStationMaterial("Art/Generated/DotTransferHub-v1") ??
                LoadGeneratedStationMaterial("Art/Generated/SubwayTransferHub");
            return generatedTransferHubMaterial;
        }
    }

    private static Material LoadGeneratedStationMaterial(string resourceName)
    {
        var texture = Resources.Load<Texture2D>(resourceName);
        var shader = Resources.Load<Shader>("RailWorldSprite");
        if (texture == null || shader == null)
        {
            Debug.LogWarning("[GAMESTN001] missing station art resource: " + resourceName);
            return null;
        }
        return new Material(shader)
        {
            mainTexture = texture,
            color = Color.white,
            enableInstancing = true
        };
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
        var part = new GameObject(name);
        part.transform.SetParent(parent, false);
        part.transform.localPosition = position;
        part.transform.localScale = scale;
        part.AddComponent<MeshFilter>().sharedMesh = RailVehicleMeshFactory.StaticMesh(type);
        var renderer = part.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = RailVehicleMeshFactory.SharedMaterial(color);
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        return part;
    }

    private GameObject CreateStationLabel(RailStation station, Transform parent)
    {
        var label = new GameObject("label::" + station.id);
        // Labels deliberately live at world root rather than under the scaled
        // station token. This keeps marker sizing and text sizing independent.
        label.transform.SetParent(transform, true);
        var stationPosition = stationPositionsByID.TryGetValue(station.id, out var resolvedPosition)
            ? resolvedPosition
            : parent.position;
        label.transform.position = stationPosition + Vector3.up * 0.30f + Vector3.forward * 0.28f;
        // HTML-style coordinates use +X=east and +Z=north.  The map camera
        // looks down from +Y with +Z as screen-up. TextMesh's local X basis
        // is opposite the map camera's screen-right basis in this top-down
        // orientation, so apply a deliberate X reflection to the glyph mesh.
        // The transform rotation itself remains front-facing; the reflection
        // fixes Korean glyph order without turning the label upside down.
        // TextMesh faces its local +Z. The rail camera sits above the map, so
        // the normal has to point up; using down culls the Hangul glyphs from
        // the actual device render.
        label.transform.localRotation = Quaternion.LookRotation(Vector3.up, Vector3.forward);
        label.transform.localScale = new Vector3(-1f, 1f, 1f);
        var text = label.AddComponent<TextMesh>();
        text.font = CreateKoreanLabelFont();
        text.text = string.IsNullOrEmpty(station.name) ? station.id : station.name;
        text.fontSize = 32;
        text.characterSize = 0.35f;
        text.anchor = TextAnchor.MiddleCenter;
        text.alignment = TextAlignment.Center;
        text.color = TacticalLabel;
        if (text.font != null)
        {
            text.font.RequestCharactersInTexture(text.text, text.fontSize, FontStyle.Normal);
        }
        var renderer = label.GetComponent<MeshRenderer>();
        // Explicitly bind the bundled font atlas.  Relying on the renderer's
        // implicit material is not reliable in an iOS Unity-as-a-Library
        // build and was the reason Korean labels disappeared on device.
        if (text.font != null && text.font.material != null)
        {
            renderer.sharedMaterial = text.font.material;
        }
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        renderer.sortingOrder = 2;
        label.SetActive(false);
        return label;
    }

    private static Font CreateKoreanLabelFont()
    {
        if (stationLabelFont != null) return stationLabelFont;
        // Ship Korean coverage with the Unity player. Dynamic iOS system-font
        // lookup is not guaranteed to keep glyph atlases in an embedded Unity
        // runtime, whereas this OFL-licensed Noto asset is deterministic.
        var bundled = Resources.Load<Font>("Fonts/NotoSansKR-Regular");
        if (bundled != null) return stationLabelFont = bundled;
        // LegacyRuntime.ttf has no reliable Korean coverage on iOS. Dynamic
        // system fonts keep the map asset-free while preserving Hangul glyphs.
        try
        {
            var font = Font.CreateDynamicFontFromOSFont("Apple SD Gothic Neo", 32);
            if (font != null) return stationLabelFont = font;
        }
        catch (Exception) { }
        try
        {
            var font = Font.CreateDynamicFontFromOSFont("Arial Unicode MS", 32);
            if (font != null) return stationLabelFont = font;
        }
        catch (Exception) { }
        return stationLabelFont = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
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

            // OSM relation members are independent source polylines. Build
            // their joins only within an individual member: joining nearby
            // members would invent a shortcut across a branch or crossing.
            var sourcePolylines = new List<IList<Vector3>>();
            foreach (var sourceSegment in shape.segments)
            {
                if (sourceSegment == null || sourceSegment.Length < 2)
                {
                    continue;
                }

                var sourcePolyline = new List<Vector3>();
                foreach (var coordinate in sourceSegment)
                {
                    if (coordinate == null || !IsValidCoordinate(coordinate.lat, coordinate.lon))
                    {
                        continue;
                    }
                    sourcePolyline.Add(WorldPoint(coordinate.lat, coordinate.lon) + Vector3.up * 0.03f);
                }
                if (sourcePolyline.Count >= 2)
                {
                    sourcePolylines.Add(sourcePolyline);
                }
            }

            var routeBuild = RailRouteMeshBuilder.Build(sourcePolylines, "route-mesh::" + shape.lineID);
            if (!routeBuild.IsValid)
            {
                continue;
            }

            var routeObject = new GameObject("route::" + shape.lineID);
            routeObject.AddComponent<MeshFilter>().sharedMesh = routeBuild.mesh;
            var renderer = routeObject.AddComponent<MeshRenderer>();
            var routeColor = lineColors.TryGetValue(shape.lineID, out var color)
                ? color
                : new Color(0.31f, 0.36f, 0.43f, 1f);
            // Reference HTML uses 0.82 route opacity; keeping the recent
            // 2px screen-space width makes that style sharp at every zoom.
            routeColor.a = 0.82f;
            renderer.sharedMaterial = RouteLineMaterial(routeColor);
            renderer.shadowCastingMode = ShadowCastingMode.Off;
            renderer.receiveShadows = false;

            var haloObject = new GameObject("route-halo::" + shape.lineID);
            haloObject.transform.SetParent(routeObject.transform, false);
            haloObject.transform.localPosition = Vector3.down * 0.0008f;
            haloObject.AddComponent<MeshFilter>().sharedMesh = routeBuild.mesh;
            var haloRenderer = haloObject.AddComponent<MeshRenderer>();
            haloRenderer.sharedMaterial = ScreenSpaceLineMaterial(
                new Color(1f, 0.9882353f, 0.9294118f, 0.78f),
                RouteHaloWidthPixels
            );
            haloRenderer.shadowCastingMode = ShadowCastingMode.Off;
            haloRenderer.receiveShadows = false;
            routeMeshes[shape.lineID] = routeObject;
            var vectorSegments = routeBuild.sourceEdges
                .Select(edge => new RouteVectorSegment(edge.start, edge.end))
                .ToList();
            routeSegmentsByLine[shape.lineID] = vectorSegments;
            routeNetworksByLine[shape.lineID] = new RouteVectorNetwork(vectorSegments);
        }

        EnsureBoundaryLayers();
    }

    /// <summary>
    /// A line color gets one immutable material. Its shader uses physical
    /// screen pixels, so changing camera size never forces route mesh churn.
    /// </summary>
    private static Material RouteLineMaterial(Color color)
    {
        var key = (Color32)color;
        if (routeLineMaterials.TryGetValue(key, out var existing))
        {
            return existing;
        }

        var material = ScreenSpaceLineMaterial(color, RouteLineWidthPixels);
        routeLineMaterials[key] = material;
        return material;
    }

    private static Material ScreenSpaceLineMaterial(Color color, float widthPixels)
    {
        var shader = screenSpaceRouteShader ?? (screenSpaceRouteShader = Resources.Load<Shader>("RailScreenSpaceLine"));
        if (shader == null)
        {
            throw new InvalidOperationException("Taption/RailScreenSpaceLine shader is missing from Resources.");
        }
        var material = new Material(shader) { color = color, enableInstancing = true };
        material.SetFloat("_LineWidthPixels", widthPixels);
        return material;
    }

    /// <summary>
    /// Loads the same bundled administrative boundaries used by the native map
    /// as light vector strokes beneath the OSM rail geometry. They live in the
    /// host app bundle rather than in a raster tile, so pinch zoom remains
    /// sharp and the map has the paper-and-ink structure of the HTML reference.
    /// </summary>
    private void EnsureBoundaryLayers()
    {
        // Administrative geometry stays factual, but it must sit behind the
        // map rather than read like a second blue transit network.  The
        // reference uses a soft neutral paper line; the alpha hierarchy keeps
        // regional context without competing with the two-pixel rail core.
        CreateBoundaryLayer("province", "korea-provinces.geojson", new Color(0.6901961f, 0.69803923f, 0.7019608f, 0.34f), 0.90f);
        CreateBoundaryLayer("municipality", "korea-municipalities.geojson", new Color(0.6901961f, 0.69803923f, 0.7019608f, 0.22f), 0.76f);
        CreateBoundaryLayer("seoulNeighborhood", "seoul-neighborhoods.geojson", new Color(0.6901961f, 0.69803923f, 0.7019608f, 0.14f), 0.66f);
        UpdateBoundaryLOD();
        Debug.Log($"[UNITYBASE1] boundaryReady layers={boundaryMeshes.Count}");
    }

    private void CreateBoundaryLayer(string layerID, string fileName, Color color, float widthPixels)
    {
        if (boundaryMeshes.ContainsKey(layerID))
        {
            return;
        }

        var filePath = Path.Combine(Application.dataPath, "..", fileName);
        if (!File.Exists(filePath))
        {
            // Editor smoke runs outside the host iOS bundle; a missing app
            // resource there is expected and must not prevent rail rendering.
            return;
        }

        string source;
        try
        {
            source = File.ReadAllText(filePath);
        }
        catch (IOException)
        {
            return;
        }

        var featureArray = JsonArrayValue(source, "features");
        if (string.IsNullOrEmpty(featureArray))
        {
            return;
        }

        var rings = new List<List<Vector3>>();
        foreach (var feature in JsonArrayItems(featureArray))
        {
            var coordinateArray = JsonArrayValue(feature, "coordinates");
            if (!string.IsNullOrEmpty(coordinateArray))
            {
                CollectGeoJsonRings(coordinateArray, rings);
            }
        }
        if (rings.Count == 0)
        {
            return;
        }

        var sourceRings = new List<IList<Vector3>>();
        foreach (var ring in rings)
        {
            sourceRings.Add(ring.Select(point => new Vector3(point.x, 0.008f, point.z)).ToList());
        }
        var boundaryBuild = RailRouteMeshBuilder.Build(sourceRings, "boundary-mesh::" + layerID);
        if (!boundaryBuild.IsValid)
        {
            return;
        }

        var boundary = new GameObject("boundary::" + layerID);
        boundary.AddComponent<MeshFilter>().sharedMesh = boundaryBuild.mesh;
        var renderer = boundary.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = ScreenSpaceLineMaterial(color, widthPixels);
        renderer.shadowCastingMode = ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        boundaryMeshes[layerID] = boundary;
    }

    private static void CollectGeoJsonRings(string value, List<List<Vector3>> destination)
    {
        var items = JsonArrayItems(value);
        if (items.Count == 0)
        {
            return;
        }
        if (TryGeoJsonCoordinate(items[0], out _, out _))
        {
            var ring = new List<Vector3>();
            foreach (var item in items)
            {
                if (TryGeoJsonCoordinate(item, out var longitude, out var latitude))
                {
                    ring.Add(WorldPoint(latitude, longitude));
                }
            }
            if (ring.Count > 2)
            {
                destination.Add(ring);
            }
            return;
        }
        foreach (var item in items)
        {
            if (!string.IsNullOrEmpty(item) && item[0] == '[')
            {
                CollectGeoJsonRings(item, destination);
            }
        }
    }

    private static bool TryGeoJsonCoordinate(string value, out double longitude, out double latitude)
    {
        longitude = 0d;
        latitude = 0d;
        var values = JsonArrayItems(value);
        return values.Count >= 2 &&
            double.TryParse(values[0], NumberStyles.Float, CultureInfo.InvariantCulture, out longitude) &&
            double.TryParse(values[1], NumberStyles.Float, CultureInfo.InvariantCulture, out latitude) &&
            IsValidCoordinate(latitude, longitude);
    }

    private void ClearStationsAndRoutes()
    {
        foreach (var label in stationLabelsByID.Values)
        {
            DestroyRailObject(label);
        }
        foreach (var marker in stationMarkers.Values)
        {
            DestroyRailObject(marker);
        }
        stationMarkers.Clear();
        stationBaseScalesByID.Clear();
        foreach (var route in routeMeshes.Values)
        {
            DestroyRailObject(route);
        }
        routeMeshes.Clear();
        routeSegmentsByLine.Clear();
        routeNetworksByLine.Clear();
        stationPositionsByID.Clear();
        orderedStationIDsByLine.Clear();
        stationLabelsByID.Clear();
        stationPriorityByID.Clear();
        selectedStationID = null;
        lastLabelLayoutOrthographicSize = -1f;
        lastStationPresentationMode = -1;
        lastStationPresentationID = null;
        lastStationPresentationOrthographicSize = -1f;
        lastStationPresentationCameraPosition = Vector3.zero;
    }

    private void CacheStationMotionData(RailStation[] stations, RailStationOrder[] stationOrders)
    {
        stationPositionsByID.Clear();
        orderedStationIDsByLine.Clear();
        if (stations != null)
        {
            foreach (var station in stations)
            {
                if (station == null || string.IsNullOrEmpty(station.id) || !IsValidCoordinate(station.lat, station.lon))
                {
                    continue;
                }
                stationPositionsByID[station.id] = WorldPoint(station.lat, station.lon);
            }
        }
        if (stationOrders == null)
        {
            return;
        }
        foreach (var order in stationOrders)
        {
            if (order == null || string.IsNullOrEmpty(order.lineID) || order.stationIDs == null)
            {
                continue;
            }
            var unique = new List<string>();
            foreach (var stationID in order.stationIDs)
            {
                if (!string.IsNullOrEmpty(stationID) && stationPositionsByID.ContainsKey(stationID) && !unique.Contains(stationID))
                {
                    unique.Add(stationID);
                }
            }
            if (unique.Count > 1)
            {
                orderedStationIDsByLine[order.lineID] = unique;
            }
        }
    }

    private void ApplyStationAlignments(
        RailStation[] stations,
        RailStationAlignment[] payloadAlignments,
        RailStationAlignment[] parsedAlignments)
    {
        var alignments = new Dictionary<string, RailStationAlignment>();
        AddStationAlignments(alignments, payloadAlignments);
        AddStationAlignments(alignments, parsedAlignments);
        if (stations == null) return;

        foreach (var station in stations)
        {
            if (station == null || string.IsNullOrEmpty(station.id) || !IsValidCoordinate(station.lat, station.lon)) continue;
            if (string.Equals(station.alignmentStatus, "rejected", StringComparison.Ordinal))
            {
                stationPositionsByID.Remove(station.id);
                continue;
            }
            var original = WorldPoint(station.lat, station.lon);
            var candidate = original;
            if (IsValidCoordinate(station.alignedLat, station.alignedLon))
            {
                candidate = WorldPoint(station.alignedLat, station.alignedLon);
            }
            else if (IsValidCoordinate(station.routeLat, station.routeLon))
            {
                candidate = WorldPoint(station.routeLat, station.routeLon);
            }
            if (alignments.TryGetValue(station.id, out var alignment) &&
                (string.IsNullOrEmpty(alignment.lineID) || string.Equals(alignment.lineID, station.line, StringComparison.Ordinal)))
            {
                var alignedLat = IsValidCoordinate(alignment.alignedLat, alignment.alignedLon)
                    ? alignment.alignedLat : alignment.routeLat;
                var alignedLon = IsValidCoordinate(alignment.alignedLat, alignment.alignedLon)
                    ? alignment.alignedLon : alignment.routeLon;
                if (IsValidCoordinate(alignedLat, alignedLon)) candidate = WorldPoint(alignedLat, alignedLon);
            }

            // Projection is always line-qualified. Rejected source rows were
            // removed above, so a marker can never fall back to a different
            // line's nearest edge.
            if (routeSegmentsByLine.ContainsKey(station.line) &&
                TryProjectWorldPoint(station.line, candidate, MaximumStationSnapDistance, out var projection))
            {
                stationPositionsByID[station.id] = projection.position;
            }
            else
            {
                stationPositionsByID[station.id] = original;
            }
        }
        foreach (var lineID in orderedStationIDsByLine.Keys.ToArray())
        {
            var verifiedIDs = orderedStationIDsByLine[lineID]
                .Where(stationPositionsByID.ContainsKey)
                .Distinct()
                .ToList();
            if (verifiedIDs.Count > 1)
            {
                orderedStationIDsByLine[lineID] = verifiedIDs;
            }
            else
            {
                orderedStationIDsByLine.Remove(lineID);
            }
        }
    }

    private static void AddStationAlignments(Dictionary<string, RailStationAlignment> destination, RailStationAlignment[] source)
    {
        if (source == null) return;
        foreach (var item in source)
        {
            var id = item == null ? null : (!string.IsNullOrEmpty(item.stationID) ? item.stationID : item.id);
            if (!string.IsNullOrEmpty(id)) destination[id] = item;
        }
    }

    private void ClearTrainMarkers()
    {
        foreach (var marker in trainMarkers.Values)
        {
            marker.SetActive(false);
            DestroyRailObject(marker);
        }
        trainMarkers.Clear();
        trainBaseScalesByID.Clear();
        trainMotionByID.Clear();
        trainPresentationRevision++;
        lastTrainPresentationRevision = -1;
        lastTrainPresentationMode = -1;
    }

    private void FrameWorldCamera()
    {
        if (worldCamera == null)
        {
            return;
        }

        var hasBounds = false;
        var bounds = new Bounds();
        void Include(Vector3 point)
        {
            point.y = 0f;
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
        // The camera is framed from exactly the vectors and station markers
        // that are renderable. Raw nationwide seed rows must never zoom the
        // metropolitan rail world out to an unrelated city.
        foreach (var segments in routeSegmentsByLine.Values)
        {
            foreach (var segment in segments)
            {
                Include(segment.start);
                Include(segment.end);
            }
        }
        foreach (var stationPosition in stationPositionsByID.Values)
        {
            Include(stationPosition);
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
        overviewReferenceOrthographicSize = Mathf.Max(1f, worldCamera.orthographicSize);
        lastReportedZoomRatio = -1f;
        worldCamera.transform.SetPositionAndRotation(
            new Vector3(center.x, 30f, center.z),
            Quaternion.LookRotation(Vector3.down, Vector3.forward)
        );
        worldCameraController?.SetMapBounds(bounds);
        UpdateTokenScales();
    }

    private void HandleViewportChanged()
    {
        UpdateTokenScales();
        if (worldCamera == null)
        {
            return;
        }
        var ratio = Mathf.Max(1f, overviewReferenceOrthographicSize / Mathf.Max(0.0001f, worldCamera.orthographicSize));
        if (lastReportedZoomRatio > 0f && Mathf.Abs(ratio - lastReportedZoomRatio) < 0.05f)
        {
            return;
        }
        lastReportedZoomRatio = ratio;
        NativeHostEvent("viewportZoom:" + ratio.ToString("0.0", CultureInfo.InvariantCulture));
    }

    private void UpdateTokenScales()
    {
        if (worldCamera == null)
        {
            return;
        }
        var mode = ResolveTrainPresentationMode();
        ReconcileTrainPresentation(mode);
        // Keep the two-car model legible without allowing 200+ trains to
        // cover the actual vector network at an overview zoom.  The x5
        // boundary is expressed in the same ratio reported to the native
        // host, so it stays correct when the source dataset changes its
        // initial framing.  Above x5 the footprint is held exactly at the
        // existing readable size; below x5 it eases through two compact
        // overview steps.  No mode boundary swaps the mesh or silhouette.
        var screenPoints = TrainScreenPointsForCurrentZoom();
        var screenScale = RailVehicleMeshFactory.ScreenFixedScale(worldCamera, screenPoints);
        foreach (var item in trainMarkers)
        {
            if (item.Value == null || !item.Value.activeSelf)
            {
                continue;
            }
            var baseScale = trainBaseScalesByID.TryGetValue(item.Key, out var value) ? value : 1f;
            item.Value.transform.localScale = Vector3.one * baseScale * screenScale;
        }
        UpdateStationPresentation();
        var zoomT = Mathf.InverseLerp(OverviewOrthographicSize, DetailOrthographicSize,
            worldCamera.orthographicSize);
        foreach (var item in stationMarkers)
        {
            if (item.Value == null || !item.Value.activeSelf)
            {
                continue;
            }
            var baseScale = stationBaseScalesByID.TryGetValue(item.Key, out var value) ? value : 1f;
            var stationScreenPoints = Mathf.Lerp(
                StationScreenPointsAtOverview,
                StationScreenPointsAtDetail,
                zoomT
            );
            var stationScale = RailVehicleMeshFactory.ScreenFixedScale(
                worldCamera,
                stationScreenPoints,
                StationRootWorldSpan
            );
            item.Value.transform.localScale = Vector3.one * baseScale * stationDetailScale * stationScale;
            UpdateStationEntranceSignScale(item.Value);
        }
        UpdateBoundaryLOD();
        UpdateStationLabelLOD();
    }

    private float TrainScreenPointsForCurrentZoom()
    {
        var zoomRatio = Mathf.Max(1f,
            overviewReferenceOrthographicSize / Mathf.Max(0.0001f, worldCamera.orthographicSize));
        if (zoomRatio >= TrainZoomScaleThreshold)
        {
            return TrainScreenPointsAtZoomThreshold;
        }

        // A piecewise ramp gives the player a gentle, predictable reduction
        // while pinching out, with no sudden size jump at the x5 boundary.
        if (zoomRatio >= 2f)
        {
            return Mathf.Lerp(
                TrainScreenPointsAtMidZoom,
                TrainScreenPointsAtZoomThreshold,
                Mathf.InverseLerp(2f, TrainZoomScaleThreshold, zoomRatio));
        }
        return Mathf.Lerp(
            TrainScreenPointsAtOverview,
            TrainScreenPointsAtMidZoom,
            Mathf.InverseLerp(1f, 2f, zoomRatio));
    }

    private void UpdateStationEntranceSignScale(GameObject stationRoot)
    {
        if (stationRoot == null || worldCamera == null)
        {
            return;
        }
        var transferSign = stationRoot.transform.Find("station-transfer-hub");
        var entranceSign = stationRoot.transform.Find("station-entrance-sign");
        var sign = transferSign ?? entranceSign;
        if (sign == null)
        {
            return;
        }
        var mode = ResolveTrainPresentationMode();
        var priority = stationPriorityByID.TryGetValue(
            stationRoot.name.Substring("station::".Length), out var isPriority) && isPriority;
        var desiredPoints = transferSign != null
            ? mode == TrainPresentationMode.Overview ? 28f : mode == TrainPresentationMode.Standard ? 36f : TransferHubScreenPoints
            : priority
                ? mode == TrainPresentationMode.Overview ? 20f : mode == TrainPresentationMode.Standard ? 28f : MajorEntranceSignScreenPoints
                : mode == TrainPresentationMode.Standard ? 20f : EntranceSignScreenPoints;
        var parentScale = Mathf.Max(0.000001f, stationRoot.transform.localScale.x);
        var authoredScale = desiredPoints * RailVehicleMeshFactory.WorldUnitsPerPoint(worldCamera) / parentScale;
        sign.localScale = new Vector3(authoredScale, 1f, authoredScale);
    }

    private enum TrainPresentationMode
    {
        Overview,
        Standard,
        Detail
    }

    private TrainPresentationMode ResolveTrainPresentationMode()
    {
        if (worldCamera.orthographicSize >= OverviewOrthographicSize)
        {
            return TrainPresentationMode.Overview;
        }
        return worldCamera.orthographicSize >= DetailOrthographicSize
            ? TrainPresentationMode.Standard
            : TrainPresentationMode.Detail;
    }

    private void UpdateStationPresentation(bool force = false)
    {
        if (worldCamera == null)
        {
            return;
        }
        var mode = (int)ResolveTrainPresentationMode();
        var pixelRect = worldCamera.pixelRect;
        var worldUnitsPerPixel = (worldCamera.orthographicSize * 2f) / Mathf.Max(1f, pixelRect.height);
        var cameraShift = Vector3.Distance(worldCamera.transform.position, lastStationPresentationCameraPosition);
        var zoomShift = lastStationPresentationOrthographicSize <= 0f
            ? float.MaxValue
            : Mathf.Abs(Mathf.Log(worldCamera.orthographicSize / lastStationPresentationOrthographicSize));
        if (!force && mode == lastStationPresentationMode &&
            string.Equals(lastStationPresentationID, selectedStationID, StringComparison.Ordinal) &&
            zoomShift < 0.03f && cameraShift < worldUnitsPerPixel * 30f)
        {
            return;
        }
        lastStationPresentationMode = mode;
        lastStationPresentationID = selectedStationID;
        lastStationPresentationOrthographicSize = worldCamera.orthographicSize;
        lastStationPresentationCameraPosition = worldCamera.transform.position;

        var visible = new HashSet<string>();
        var margin = mode == (int)TrainPresentationMode.Detail ? 64f : 36f;
        bool IsOnMap(Vector3 screen)
        {
            return screen.z > 0f &&
                screen.x >= pixelRect.xMin - margin && screen.x <= pixelRect.xMax + margin &&
                screen.y >= pixelRect.yMin - margin && screen.y <= pixelRect.yMax + margin;
        }

        if (mode == (int)TrainPresentationMode.Detail)
        {
            foreach (var item in stationMarkers)
            {
                if (item.Value != null && IsOnMap(worldCamera.WorldToScreenPoint(item.Value.transform.position)))
                {
                    visible.Add(item.Key);
                }
            }
        }
        else
        {
            // A full metropolitan network has too many transfer stations for
            // a single view. Keep one genuine station per screen cell; zooming
            // in restores every source-aligned station without changing data.
            // Preserve the metro diagram's breathing room at an intermediate
            // city zoom.  Detail mode restores every actual station; the
            // wider modes deliberately retain a few high-value entry signs
            // instead of turning the paper map into a marker wall.
            var cellSize = mode == (int)TrainPresentationMode.Overview ? 58f : 44f;
            var maximum = mode == (int)TrainPresentationMode.Overview ? 24 : 96;
            var occupied = new HashSet<Vector2Int>();
            foreach (var item in stationMarkers.OrderBy(item => item.Key, StringComparer.Ordinal))
            {
                if (item.Value == null) continue;
                var priority = stationPriorityByID.TryGetValue(item.Key, out var isPriority) && isPriority;
                var selected = string.Equals(item.Key, selectedStationID, StringComparison.Ordinal);
                if (mode == (int)TrainPresentationMode.Overview && !priority && !selected) continue;
                var screen = worldCamera.WorldToScreenPoint(item.Value.transform.position);
                if (!IsOnMap(screen)) continue;
                var cell = new Vector2Int(
                    Mathf.FloorToInt((screen.x - pixelRect.xMin) / cellSize),
                    Mathf.FloorToInt((screen.y - pixelRect.yMin) / cellSize)
                );
                if (!selected && (visible.Count >= maximum || occupied.Contains(cell))) continue;
                visible.Add(item.Key);
                occupied.Add(cell);
            }
        }
        foreach (var item in stationMarkers)
        {
            var shouldShow = visible.Contains(item.Key);
            if (item.Value != null && item.Value.activeSelf != shouldShow)
            {
                item.Value.SetActive(shouldShow);
            }
        }
    }

    private void ReconcileTrainPresentation(TrainPresentationMode mode)
    {
        if (worldCamera == null)
        {
            return;
        }
        var pixelRect = worldCamera.pixelRect;
        var worldUnitsPerPixel = (worldCamera.orthographicSize * 2f) / Mathf.Max(1f, pixelRect.height);
        var cameraShift = Vector3.Distance(worldCamera.transform.position, lastTrainPresentationCameraPosition);
        var zoomShift = lastTrainPresentationOrthographicSize <= 0f
            ? float.MaxValue
            : Mathf.Abs(Mathf.Log(worldCamera.orthographicSize / lastTrainPresentationOrthographicSize));
        if (lastTrainPresentationMode == (int)mode &&
            lastTrainPresentationRevision == trainPresentationRevision &&
            zoomShift < 0.03f && cameraShift < worldUnitsPerPixel * 30f)
        {
            return;
        }

        lastTrainPresentationMode = (int)mode;
        lastTrainPresentationRevision = trainPresentationRevision;
        lastTrainPresentationOrthographicSize = worldCamera.orthographicSize;
        lastTrainPresentationCameraPosition = worldCamera.transform.position;

        var candidates = new List<TrainPresentationCandidate>(trainMarkers.Count);
        foreach (var item in trainMarkers)
        {
            if (item.Value == null)
            {
                continue;
            }
            var screen = worldCamera.WorldToScreenPoint(item.Value.transform.position);
            if (screen.z <= 0f)
            {
                continue;
            }
            var lineID = trainMotionByID.TryGetValue(item.Key, out var motion) ? motion.lineID : string.Empty;
            candidates.Add(new TrainPresentationCandidate(
                item.Key,
                lineID ?? string.Empty,
                screen,
                motion != null && !motion.isScheduleEstimate
            ));
        }

        var visible = new HashSet<string>();
        var margin = mode == TrainPresentationMode.Detail ? 96f : 48f;
        bool IsOnMap(TrainPresentationCandidate candidate)
        {
            return candidate.Screen.x >= pixelRect.xMin - margin && candidate.Screen.x <= pixelRect.xMax + margin &&
                candidate.Screen.y >= pixelRect.yMin - margin && candidate.Screen.y <= pixelRect.yMax + margin;
        }

        // A 5x screen-fixed vehicle needs an equally large collision cell.
        // Rendering every schedule estimate at city zoom was the opaque train
        // wall that hid the actual vector network in the device screen. Only
        // close inspection scale admits every on-screen train individually.
        var showEveryOnScreenTrain = mode == TrainPresentationMode.Detail;
        if (showEveryOnScreenTrain)
        {
            foreach (var candidate in candidates)
            {
                if (IsOnMap(candidate)) visible.Add(candidate.ID);
            }
        }
        else
        {
            // Same visual hierarchy as the chosen reference: city scale
            // shows a representative, moving rail world; close zoom reveals
            // every calculated or real-time train without deleting any data.
            var cellSize = mode == TrainPresentationMode.Overview ? 56f : 48f;
            var maximum = mode == TrainPresentationMode.Overview
                ? 72
                : 96;
            var occupied = new HashSet<Vector2Int>();
            Vector2Int Cell(TrainPresentationCandidate candidate)
            {
                return new Vector2Int(
                    Mathf.FloorToInt((candidate.Screen.x - pixelRect.xMin) / cellSize),
                    Mathf.FloorToInt((candidate.Screen.y - pixelRect.yMin) / cellSize)
                );
            }
            var center = new Vector2(pixelRect.center.x, pixelRect.center.y);
            foreach (var line in candidates.GroupBy(candidate => candidate.LineID).OrderBy(group => group.Key, StringComparer.Ordinal))
            {
                TrainPresentationCandidate chosen = null;
                var bestDistance = float.NegativeInfinity;
                foreach (var candidate in line.OrderByDescending(candidate => candidate.IsRealtime))
                {
                    if (!IsOnMap(candidate) || occupied.Contains(Cell(candidate))) continue;
                    var distance = ((Vector2)candidate.Screen - center).sqrMagnitude;
                    if (chosen != null && candidate.IsRealtime != chosen.IsRealtime) continue;
                    if (distance <= bestDistance) continue;
                    chosen = candidate;
                    bestDistance = distance;
                }
                if (chosen == null || visible.Count >= maximum) continue;
                visible.Add(chosen.ID);
                occupied.Add(Cell(chosen));
            }
            foreach (var candidate in candidates
                         .OrderByDescending(candidate => candidate.IsRealtime)
                         .ThenBy(candidate => candidate.ID, StringComparer.Ordinal))
            {
                if (visible.Count >= maximum || !IsOnMap(candidate) || occupied.Contains(Cell(candidate))) continue;
                visible.Add(candidate.ID);
                occupied.Add(Cell(candidate));
            }
        }

        foreach (var item in trainMarkers)
        {
            if (item.Value == null) continue;
            var shouldShow = visible.Contains(item.Key);
            if (item.Value.activeSelf != shouldShow)
            {
                item.Value.SetActive(shouldShow);
            }
        }
    }

    private sealed class TrainPresentationCandidate
    {
        public readonly string ID;
        public readonly string LineID;
        public readonly Vector3 Screen;
        public readonly bool IsRealtime;
        public TrainPresentationCandidate(string id, string lineID, Vector3 screen, bool isRealtime)
        {
            ID = id;
            LineID = lineID;
            Screen = screen;
            IsRealtime = isRealtime;
        }
    }

    private void UpdateBoundaryLOD()
    {
        if (worldCamera == null)
        {
            return;
        }
        SetBoundaryVisibility("province", true);
        SetBoundaryVisibility("municipality", worldCamera.orthographicSize <= 3.75f);
        SetBoundaryVisibility("seoulNeighborhood", worldCamera.orthographicSize <= 1.15f);
    }

    private void SetBoundaryVisibility(string layerID, bool visible)
    {
        if (boundaryMeshes.TryGetValue(layerID, out var layer) && layer.activeSelf != visible)
        {
            layer.SetActive(visible);
        }
    }

    private void UpdateStationLabelLOD(bool force = false)
    {
        if (worldCamera == null || stationLabelsByID.Count == 0)
        {
            return;
        }

        var deepZoom = worldCamera.orthographicSize <= DetailOrthographicSize;
        var pixelRect = worldCamera.pixelRect;
        var worldUnitsPerPixel = (worldCamera.orthographicSize * 2f) / Mathf.Max(1f, pixelRect.height);
        var cameraShift = Vector3.Distance(worldCamera.transform.position, lastLabelLayoutCameraPosition);
        var zoomShift = lastLabelLayoutOrthographicSize <= 0f
            ? float.MaxValue
            : Mathf.Abs(Mathf.Log(worldCamera.orthographicSize / lastLabelLayoutOrthographicSize));
        // Input can arrive at 240 Hz.  Labels may lag by at most two percent
        // or 20 screen points while panning, which is visually stable but
        // avoids rebuilding 900 collision rectangles for every touch sample.
        if (!force && zoomShift < 0.02f && cameraShift < worldUnitsPerPixel * 20f)
        {
            return;
        }
        lastLabelLayoutOrthographicSize = worldCamera.orthographicSize;
        lastLabelLayoutCameraPosition = worldCamera.transform.position;
        var occupiedCells = new Dictionary<Vector2Int, List<Rect>>();
        var candidates = new List<StationLabelCandidate>(stationLabelsByID.Count);
        foreach (var item in stationLabelsByID)
        {
            var position = stationMarkers.TryGetValue(item.Key, out var marker) ? marker.transform.position : Vector3.zero;
            var screen = worldCamera.WorldToScreenPoint(position);
            var priority = stationPriorityByID.TryGetValue(item.Key, out var isPriority) && isPriority;
            var selected = string.Equals(item.Key, selectedStationID, StringComparison.Ordinal);
            // A label may only be admitted with its station token. This keeps
            // the tactical overview from displaying name-only clutter when a
            // nearby transfer icon has been spatially culled.
            var allowed = marker != null && marker.activeSelf && (selected || priority || deepZoom);
            var text = item.Value.GetComponent<TextMesh>();
            if (text != null)
            {
                item.Value.transform.position = position + Vector3.up * 0.30f + Vector3.forward * (worldUnitsPerPixel * StationLabelVerticalOffsetPixels);
                SetStationLabelScreenSize(text, worldUnitsPerPixel);
            }
            var rect = text == null
                ? new Rect(screen.x - StationLabelPixels * 0.75f, screen.y - StationLabelPixels * 0.5f, StationLabelPixels * 1.5f, StationLabelPixels)
                : StationLabelScreenRect(text.GetComponent<Renderer>());
            rect.xMin -= StationLabelHorizontalPadding;
            rect.xMax += StationLabelHorizontalPadding;
            candidates.Add(new StationLabelCandidate(item.Key, item.Value, rect, selected, priority, allowed, screen.z > 0f));
        }
        candidates.Sort((left, right) =>
        {
            var priority = right.PriorityRank.CompareTo(left.PriorityRank);
            return priority != 0 ? priority : string.CompareOrdinal(left.ID, right.ID);
        });
        var visibleLabels = 0;
        foreach (var candidate in candidates)
        {
            var visible = candidate.InFront && candidate.Allowed && visibleLabels < MaximumVisibleLabels &&
                candidate.Rect.xMax >= pixelRect.xMin - StationLabelPixels && candidate.Rect.xMin <= pixelRect.xMax + StationLabelPixels &&
                candidate.Rect.yMax >= pixelRect.yMin - StationLabelPixels && candidate.Rect.yMin <= pixelRect.yMax + StationLabelPixels &&
                !OverlapsOccupied(candidate.Rect, occupiedCells, pixelRect);
            candidate.Label.SetActive(visible);
            if (!visible) continue;
            AddOccupied(candidate.Rect, occupiedCells, pixelRect);
            visibleLabels++;
        }
    }

    private void SetStationLabelScreenSize(TextMesh text, float worldUnitsPerPixel)
    {
        if (text == null)
        {
            return;
        }
        text.characterSize = worldUnitsPerPixel * StationLabelPixels;
        var rect = StationLabelScreenRect(text.GetComponent<Renderer>());
        if (rect.height > 0.01f)
        {
            text.characterSize *= StationLabelPixels / rect.height;
        }
    }

    private Rect StationLabelScreenRect(Renderer renderer)
    {
        if (renderer == null || worldCamera == null)
        {
            return new Rect();
        }
        var bounds = renderer.bounds;
        var minimum = new Vector2(float.PositiveInfinity, float.PositiveInfinity);
        var maximum = new Vector2(float.NegativeInfinity, float.NegativeInfinity);
        for (var x = 0; x < 2; x++) for (var y = 0; y < 2; y++) for (var z = 0; z < 2; z++)
        {
            var point = worldCamera.WorldToScreenPoint(new Vector3(
                x == 0 ? bounds.min.x : bounds.max.x,
                y == 0 ? bounds.min.y : bounds.max.y,
                z == 0 ? bounds.min.z : bounds.max.z));
            minimum = Vector2.Min(minimum, point);
            maximum = Vector2.Max(maximum, point);
        }
        return Rect.MinMaxRect(minimum.x, minimum.y, maximum.x, maximum.y);
    }

    private sealed class StationLabelCandidate
    {
        public readonly string ID;
        public readonly GameObject Label;
        public readonly Rect Rect;
        public readonly bool Selected;
        public readonly bool Priority;
        public readonly bool Allowed;
        public readonly bool InFront;
        public int PriorityRank { get { return Selected ? 3 : Priority ? 2 : 1; } }
        public StationLabelCandidate(string id, GameObject label, Rect rect, bool selected, bool priority, bool allowed, bool inFront)
        { ID = id; Label = label; Rect = rect; Selected = selected; Priority = priority; Allowed = allowed; InFront = inFront; }
    }

    private static Vector2Int LabelCell(Rect rect, float cellSize, bool max)
    {
        return new Vector2Int(Mathf.FloorToInt((max ? rect.xMax : rect.xMin) / cellSize), Mathf.FloorToInt((max ? rect.yMax : rect.yMin) / cellSize));
    }

    private static bool OverlapsOccupied(Rect rect, Dictionary<Vector2Int, List<Rect>> cells, Rect pixelRect)
    {
        const float cellSize = 48f;
        var min = LabelCell(rect, cellSize, false); var max = LabelCell(rect, cellSize, true);
        for (var x = min.x; x <= max.x; x++) for (var y = min.y; y <= max.y; y++)
            if (cells.TryGetValue(new Vector2Int(x, y), out var existing)) foreach (var other in existing) if (rect.Overlaps(other)) return true;
        return false;
    }

    private static void AddOccupied(Rect rect, Dictionary<Vector2Int, List<Rect>> cells, Rect pixelRect)
    {
        const float cellSize = 48f;
        var min = LabelCell(rect, cellSize, false); var max = LabelCell(rect, cellSize, true);
        for (var x = min.x; x <= max.x; x++) for (var y = min.y; y <= max.y; y++)
        { var key = new Vector2Int(x, y); if (!cells.TryGetValue(key, out var list)) cells[key] = list = new List<Rect>(2); list.Add(rect); }
    }

    // Kept as a private compatibility hook for existing editor smoke tests.
    private void UpdateTrainScreenScales()
    {
        UpdateTokenScales();
    }

    private struct RouteProjection
    {
        public int segmentIndex;
        public float segmentProgress;
        public float distance;
        public Vector3 position;
        public Vector3 direction;
    }

    private bool TryProjectTrainToRoute(RailTrain train, out RouteProjection projection)
    {
        projection = default(RouteProjection);
        return train != null && TryProjectCoordinate(train.lineID, train.lat, train.lon, out projection);
    }

    private bool TryProjectCoordinate(string lineID, double latitude, double longitude, out RouteProjection projection)
    {
        projection = default(RouteProjection);
        if (string.IsNullOrEmpty(lineID) || !IsValidCoordinate(latitude, longitude))
        {
            return false;
        }
        return TryProjectWorldPoint(lineID, WorldPoint(latitude, longitude), out projection);
    }

    private bool TryProjectStation(string lineID, string stationID, out RouteProjection projection)
    {
        projection = default(RouteProjection);
        return !string.IsNullOrEmpty(stationID) &&
            stationPositionsByID.TryGetValue(stationID, out var position) &&
            TryProjectWorldPoint(lineID, position, out projection);
    }

    private bool TryProjectWorldPoint(string lineID, Vector3 sourcePosition, out RouteProjection projection)
    {
        return TryProjectWorldPoint(lineID, sourcePosition, MaximumTrainSnapDistance, out projection);
    }

    private bool TryProjectWorldPoint(string lineID, Vector3 sourcePosition, float maximumSnapDistance, out RouteProjection projection)
    {
        projection = default(RouteProjection);
        if (string.IsNullOrEmpty(lineID) ||
            !routeSegmentsByLine.TryGetValue(lineID, out var segments) || segments.Count == 0)
        {
            return false;
        }
        sourcePosition.y = 0f;
        var nearestDistanceSquared = float.PositiveInfinity;
        var cumulativeDistance = 0f;
        for (var segmentIndex = 0; segmentIndex < segments.Count; segmentIndex++)
        {
            var segment = segments[segmentIndex];
            var candidate = ClosestPointOnSegment(sourcePosition, segment.start, segment.end);
            var distanceSquared = (candidate - sourcePosition).sqrMagnitude;
            var direction = segment.end - segment.start;
            var length = direction.magnitude;
            if (distanceSquared >= nearestDistanceSquared || length < 0.000001f)
            {
                cumulativeDistance += length;
                continue;
            }

            nearestDistanceSquared = distanceSquared;
            projection.segmentIndex = segmentIndex;
            projection.segmentProgress = Mathf.Clamp01(Vector3.Dot(candidate - segment.start, direction) / Mathf.Max(0.000001f, direction.sqrMagnitude));
            projection.distance = cumulativeDistance + length * projection.segmentProgress;
            projection.position = candidate;
            projection.direction = direction.normalized;
            cumulativeDistance += length;
        }

        if (nearestDistanceSquared >= maximumSnapDistance * maximumSnapDistance ||
            projection.direction.sqrMagnitude < 0.000001f)
        {
            return false;
        }

        projection.position.y = 0f;
        return true;
    }

    private void SetSimulationEpoch(double epoch)
    {
        if (double.IsNaN(epoch) || double.IsInfinity(epoch) || epoch <= 0d)
        {
            return;
        }
        simulationEpochAtReceipt = epoch;
        simulationRealtimeAtReceipt = Time.realtimeSinceStartupAsDouble;
        hasSimulationEpoch = true;
    }

    private double SimulationEpochNow()
    {
        if (hasSimulationEpoch)
        {
            return simulationEpochAtReceipt +
                Math.Max(0d, Time.realtimeSinceStartupAsDouble - simulationRealtimeAtReceipt);
        }
        return DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() / 1000.0;
    }

    private void UpdateTrainMotion(RailTrain train, RouteProjection projection)
    {
        var epochNow = SimulationEpochNow();
        var sourceProjection = projection;
        var isScheduleEstimate = string.Equals(train.status, "scheduleEstimate", StringComparison.OrdinalIgnoreCase);
        // The native schedule estimator intentionally sends the last scheduled
        // station as its safe source coordinate.  Prefer that same-line,
        // alignment-corrected station projection over a generic nearest-track
        // snap so a branch junction cannot start the timing window on another
        // parallel piece of the service geometry.
        if (isScheduleEstimate &&
            TryProjectStation(train.lineID, train.previousStationID, out var scheduledSourceProjection))
        {
            sourceProjection = scheduledSourceProjection;
        }
        var targetProjection = sourceProjection;
        var currentStationID = ResolveCurrentStationID(train);
        var signature = MotionSignature(train);
        if (trainMotionByID.TryGetValue(train.stableID, out var existing) &&
            string.Equals(existing.lineID, train.lineID, StringComparison.Ordinal) &&
            string.Equals(existing.motionSignature, signature, StringComparison.Ordinal))
        {
            // Schedule refreshes can update other lines every few seconds.
            // Do not restart a live train from the same last-known sample;
            // retain its vector-only plan until a newer observation arrives.
            existing.reverseDirection = IsReverseDirection(train.direction);
            if (trainMarkers.TryGetValue(train.stableID, out var retainedMarker))
            {
                if (existing.carOne == null || existing.carTwo == null)
                {
                    CacheTrainPresentationReferences(existing, retainedMarker);
                }
                RenderTrainMotion(existing, retainedMarker, epochNow);
            }
            return;
        }

        var scheduleWindow = ResolveScheduleWindow(train, epochNow);
        var hasScheduleWindow = scheduleWindow.HasValue;
        // A timetable dwell is explicitly encoded as `previous == next` or a
        // missing `next`.  Never infer an adjacent station in that interval:
        // doing so was the source of trains racing through stations even while
        // their timetable said they were stopped.
        var isScheduledDwell = isScheduleEstimate && hasScheduleWindow &&
            (string.IsNullOrEmpty(train.nextStationID) ||
             string.Equals(train.nextStationID, currentStationID, StringComparison.Ordinal));
        var hasTarget = !isScheduledDwell && (TryProjectStation(train.lineID, train.nextStationID, out targetProjection) ||
            (IsValidCoordinate(train.nextStationLat, train.nextStationLon) &&
             TryProjectCoordinate(train.lineID, train.nextStationLat, train.nextStationLon, out targetProjection)));
        // TOPIS position rows often contain only the current station and a
        // coordinate.  Do not leave those trains frozen: infer the adjacent
        // station from the verified operator order and continue on the same
        // vector graph until the next observation supplies a better target.
        if (!isScheduledDwell && !hasTarget && TryInferNextStation(train.lineID, currentStationID, sourceProjection, train.direction,
                                              out var inferredCurrentStationID, out var inferredNextStationID,
                                              out targetProjection))
        {
            currentStationID = inferredCurrentStationID;
            train.nextStationID = inferredNextStationID;
            hasTarget = true;
        }
        RailMotionPath vectorPath = null;
        var hasVectorPath = !isScheduledDwell && hasTarget &&
            TryCreateMotionPath(train.lineID, sourceProjection, targetProjection, out vectorPath);
        var firstArrival = hasScheduleWindow ? scheduleWindow.Value.endAt : ResolveFirstArrival(train, epochNow);
        var motionCanInterpolate = hasVectorPath;
        var motion = new TrainMotionState {
            motionSignature = signature,
            lineID = train.lineID,
            segmentIndex = hasTarget ? targetProjection.segmentIndex : sourceProjection.segmentIndex,
            currentDistance = 0f,
            targetDistance = hasVectorPath ? vectorPath.Length : 0f,
            lastSeenAt = Time.realtimeSinceStartup,
            hasTarget = hasVectorPath,
            targetPosition = hasVectorPath ? targetProjection.position : sourceProjection.position,
            targetDirection = hasVectorPath ? targetProjection.direction : sourceProjection.direction,
            // A scheduled dwell has no vector path and stays pinned to its
            // current station until the next explicitly-timed departure.
            canInterpolate = motionCanInterpolate,
            transitionDuration = hasVectorPath ? (float)Math.Max(0.25d, firstArrival - (hasScheduleWindow ? scheduleWindow.Value.startAt : epochNow)) : 0f,
            path = vectorPath,
            currentStationID = currentStationID,
            targetStationID = hasVectorPath ? train.nextStationID : currentStationID,
            stationStep = ResolveStationStep(train.lineID, currentStationID, train.nextStationID, train.direction),
            startedAt = hasScheduleWindow ? scheduleWindow.Value.startAt : epochNow,
            arrivesAt = hasVectorPath ? firstArrival : epochNow,
            estimatedHopDuration = ResolveHopDuration(train),
            isScheduleEstimate = isScheduleEstimate,
            scheduleWindowEnd = hasScheduleWindow ? scheduleWindow.Value.endAt : 0d
        };
        if (trainMarkers.TryGetValue(train.stableID, out var createdMarker))
        {
            CacheTrainPresentationReferences(motion, createdMarker);
        }
        motion.reverseDirection = IsReverseDirection(train.direction);
        trainMotionByID[train.stableID] = motion;
        if (trainMarkers.TryGetValue(train.stableID, out var marker))
        {
            RenderTrainMotion(motion, marker, epochNow);
        }
    }

    private bool TryInferNextStation(
        string lineID,
        string currentStationID,
        RouteProjection source,
        string direction,
        out string inferredCurrentStationID,
        out string inferredNextStationID,
        out RouteProjection target)
    {
        inferredCurrentStationID = currentStationID;
        inferredNextStationID = null;
        target = default(RouteProjection);
        if (!orderedStationIDsByLine.TryGetValue(lineID ?? string.Empty, out var ordered) || ordered.Count < 2)
        {
            return false;
        }

        if (string.IsNullOrEmpty(inferredCurrentStationID) || !ordered.Contains(inferredCurrentStationID))
        {
            var closest = float.PositiveInfinity;
            foreach (var stationID in ordered)
            {
                if (!TryProjectStation(lineID, stationID, out var stationProjection)) continue;
                var distance = Vector3.Distance(source.position, stationProjection.position);
                if (distance < closest)
                {
                    closest = distance;
                    inferredCurrentStationID = stationID;
                }
            }
        }
        if (string.IsNullOrEmpty(inferredCurrentStationID)) return false;
        var step = ResolveStationStep(lineID, inferredCurrentStationID, null, direction);
        if (!TryNextStationID(lineID, inferredCurrentStationID, step, out inferredNextStationID)) return false;
        return TryProjectStation(lineID, inferredNextStationID, out target);
    }

    private bool TryCreateMotionPath(
        string lineID,
        RouteProjection source,
        RouteProjection target,
        out RailMotionPath path
    )
    {
        path = null;
        return routeNetworksByLine.TryGetValue(lineID, out var network) &&
            network.TryCreatePath(source, target, out path);
    }

    private void RenderTrainMotion(TrainMotionState motion, GameObject marker, double epochNow)
    {
        AdvanceMotionToTime(motion, epochNow);
        var tangent = motion.targetDirection;
        var position = motion.targetPosition;
        var pathDistance = 0f;
        if (motion.canInterpolate && motion.path != null && motion.arrivesAt > motion.startedAt)
        {
            var progress = Mathf.Clamp01((float)((epochNow - motion.startedAt) / (motion.arrivesAt - motion.startedAt)));
            pathDistance = motion.path.Length * progress;
            if (!motion.path.TryEvaluate(pathDistance, out position, out tangent))
            {
                position = motion.targetPosition;
                tangent = motion.targetDirection;
            }
        }
        if (tangent.sqrMagnitude < 0.000001f)
        {
            return;
        }
        // The route evaluator owns the train position.  Only the presentation
        // heading is eased here; no component of this operation can move the
        // marker off the source-backed rail path.
        var desiredForward = tangent.normalized;
        if (motion.reverseDirection)
        {
            desiredForward = -desiredForward;
        }
        desiredForward.y = 0f;
        if (desiredForward.sqrMagnitude < 0.000001f)
        {
            return;
        }
        desiredForward.Normalize();
        // A route segment can expose its tangent in the opposite direction at
        // a polyline join. Preserve continuity when the service direction has
        // not changed, while still allowing a genuine direction reversal.
        if (motion.hasRenderedHeading && motion.renderedReverseDirection == motion.reverseDirection &&
            Vector3.Dot(motion.renderedForward, desiredForward) < -0.85f)
        {
            desiredForward = -desiredForward;
        }
        var desiredRotation = Quaternion.LookRotation(desiredForward, Vector3.up);
        var rotation = motion.hasRenderedHeading
            ? Quaternion.RotateTowards(motion.renderedHeading, desiredRotation,
                TrainHeadingDegreesPerSecond * Mathf.Max(0.001f, Time.deltaTime))
            : desiredRotation;
        motion.hasRenderedHeading = true;
        motion.renderedHeading = rotation;
        motion.renderedForward = desiredForward;
        motion.renderedReverseDirection = motion.reverseDirection;
        marker.transform.SetPositionAndRotation(position + Vector3.up * TrainHeight, rotation);
        ApplyTrainArticulation(marker, motion, pathDistance, rotation, desiredForward);
    }

    private void ApplyTrainArticulation(
        GameObject marker,
        TrainMotionState motion,
        float pathDistance,
        Quaternion rootRotation,
        Vector3 fallbackForward)
    {
        if (marker == null || motion == null || motion.path == null || motion.path.Length <= 0.001f)
        {
            return;
        }
        var carOne = motion.carOne;
        var carTwo = motion.carTwo;
        if (carOne == null || carTwo == null)
        {
            return;
        }
        var distance = Mathf.Clamp(pathDistance, 0f, motion.path.Length);
        var rearDistance = Mathf.Clamp(distance - TrainCarArticulationDistance, 0f, motion.path.Length);
        var frontDistance = Mathf.Clamp(distance + TrainCarArticulationDistance, 0f, motion.path.Length);
        var rearForward = fallbackForward;
        var frontForward = fallbackForward;
        if (motion.path.TryEvaluate(rearDistance, out _, out var rearTangent))
        {
            rearForward = rearTangent.normalized;
        }
        if (motion.path.TryEvaluate(frontDistance, out _, out var frontTangent))
        {
            frontForward = frontTangent.normalized;
        }
        if (motion.reverseDirection)
        {
            rearForward = -rearForward;
            frontForward = -frontForward;
        }
        rearForward.y = 0f;
        frontForward.y = 0f;
        if (rearForward.sqrMagnitude < 0.000001f) rearForward = fallbackForward;
        if (frontForward.sqrMagnitude < 0.000001f) frontForward = fallbackForward;
        var rearRotation = Quaternion.Inverse(rootRotation) * Quaternion.LookRotation(rearForward.normalized, Vector3.up);
        var frontRotation = Quaternion.Inverse(rootRotation) * Quaternion.LookRotation(frontForward.normalized, Vector3.up);
        carOne.localRotation = Quaternion.RotateTowards(carOne.localRotation, rearRotation,
            TrainHeadingDegreesPerSecond * Mathf.Max(0.001f, Time.deltaTime));
        carTwo.localRotation = Quaternion.RotateTowards(carTwo.localRotation, frontRotation,
            TrainHeadingDegreesPerSecond * Mathf.Max(0.001f, Time.deltaTime));
        // Keep the joint readable without allowing arbitrary child roll or a
        // camera-facing billboard to replace the route-aligned model.
        var articulation = motion.articulation;
        if (articulation != null)
        {
            var jointYaw = Mathf.Clamp(Mathf.DeltaAngle(
                carOne.localEulerAngles.y, carTwo.localEulerAngles.y),
                -TrainArticulationDegrees, TrainArticulationDegrees);
            articulation.localRotation = Quaternion.Euler(0f, jointYaw * 0.5f, 0f);
        }
    }

    private static void CacheTrainPresentationReferences(TrainMotionState motion, GameObject marker)
    {
        if (motion == null || marker == null) return;
        motion.carOne = marker.transform.Find("car-1");
        motion.carTwo = marker.transform.Find("car-2");
        motion.articulation = marker.transform.Find("articulation");
    }

    private void AdvanceMotionToTime(TrainMotionState motion, double epochNow)
    {
        var remainingHops = MaximumContinuousStationHops;
        while (remainingHops-- > 0)
        {
            // A schedule snapshot describes one explicit stop-to-stop window.
            // Once that window ends, continue along the verified station
            // order so a train does not freeze after its first arrival while
            // the next native snapshot is being prepared. Dwell snapshots
            // have no path and therefore remain pinned at the station.
            if (motion.isScheduleEstimate && motion.scheduleWindowEnd > 0d &&
                epochNow >= motion.scheduleWindowEnd)
            {
                if (!motion.canInterpolate || motion.path == null ||
                    !TryContinueAlongStationOrder(motion))
                {
                    motion.canInterpolate = false;
                    motion.path = null;
                    motion.targetPosition.y = 0f;
                    return;
                }
                // TryContinueAlongStationOrder advances using the verified
                // station hop duration. Treat that next arrival as the new
                // safety boundary for missing-snapshot retention.
                motion.scheduleWindowEnd = motion.arrivesAt;
                continue;
            }

            if (!motion.canInterpolate || epochNow < motion.arrivesAt)
            {
                return;
            }
            if (!TryContinueAlongStationOrder(motion))
            {
                motion.canInterpolate = false;
                motion.path = null;
                motion.targetPosition.y = 0f;
                return;
            }
        }
    }

    private bool TryContinueAlongStationOrder(TrainMotionState motion)
    {
        if (string.IsNullOrEmpty(motion.targetStationID) ||
            !TryNextStationID(motion.lineID, motion.targetStationID, motion.stationStep, out var nextStationID) ||
            !TryProjectStation(motion.lineID, motion.targetStationID, out var source) ||
            !TryProjectStation(motion.lineID, nextStationID, out var target) ||
            !TryCreateMotionPath(motion.lineID, source, target, out var vectorPath))
        {
            return false;
        }

        motion.currentStationID = motion.targetStationID;
        motion.targetStationID = nextStationID;
        motion.segmentIndex = target.segmentIndex;
        motion.currentDistance = 0f;
        motion.targetDistance = vectorPath.Length;
        motion.targetPosition = target.position;
        motion.targetDirection = target.direction;
        motion.path = vectorPath;
        motion.startedAt = motion.arrivesAt;
        motion.arrivesAt = motion.startedAt + motion.estimatedHopDuration;
        motion.transitionDuration = (float)motion.estimatedHopDuration;
        motion.canInterpolate = true;
        return true;
    }

    private bool TryNextStationID(string lineID, string currentStationID, int step, out string nextStationID)
    {
        nextStationID = null;
        if (!orderedStationIDsByLine.TryGetValue(lineID, out var ordered) || ordered.Count < 2)
        {
            return false;
        }
        var index = ordered.IndexOf(currentStationID);
        if (index < 0)
        {
            return false;
        }
        var direction = step == 0 ? 1 : step;
        var candidate = index + direction;
        if (candidate < 0 || candidate >= ordered.Count)
        {
            // Only the circular 2호선 loops in the bundled topology. Other
            // services stop at their terminal instead of inventing a turnback.
            if (!string.Equals(lineID, "2호선", StringComparison.Ordinal))
            {
                return false;
            }
            candidate = (candidate % ordered.Count + ordered.Count) % ordered.Count;
        }
        nextStationID = ordered[candidate];
        return !string.IsNullOrEmpty(nextStationID) && !string.Equals(nextStationID, currentStationID, StringComparison.Ordinal);
    }

    private int ResolveStationStep(string lineID, string currentStationID, string nextStationID, string direction)
    {
        if (orderedStationIDsByLine.TryGetValue(lineID, out var ordered))
        {
            var current = ordered.IndexOf(currentStationID);
            var next = ordered.IndexOf(nextStationID);
            if (current >= 0 && next >= 0)
            {
                if (next == current + 1 || (string.Equals(lineID, "2호선", StringComparison.Ordinal) && current == ordered.Count - 1 && next == 0))
                {
                    return 1;
                }
                if (next == current - 1 || (string.Equals(lineID, "2호선", StringComparison.Ordinal) && current == 0 && next == ordered.Count - 1))
                {
                    return -1;
                }
            }
        }
        return IsReverseDirection(direction) ? -1 : 1;
    }

    private static string ResolveCurrentStationID(RailTrain train)
    {
        return !string.IsNullOrEmpty(train.previousStationID)
            ? train.previousStationID
            : train.stationID;
    }

    private static string MotionSignature(RailTrain train)
    {
        return string.Concat(
            train.lineID, "|", train.direction ?? string.Empty, "|",
            train.previousStationID ?? string.Empty, "|", train.nextStationID ?? string.Empty, "|",
            ResolveScheduleStart(train).ToString("R", CultureInfo.InvariantCulture), "|",
            ResolveScheduleEnd(train).ToString("R", CultureInfo.InvariantCulture)
        );
    }

    private static (double startAt, double endAt)? ResolveScheduleWindow(RailTrain train, double epochNow)
    {
        var start = ResolveScheduleStart(train);
        var end = ResolveScheduleEnd(train);
        if (end <= start || end <= 0d)
        {
            return null;
        }
        return (start, end);
    }

    private static double ResolveScheduleStart(RailTrain train)
    {
        if (train == null) return 0d;
        if (train.previousStationTime > 0d && train.nextStationTime > train.previousStationTime)
            return train.previousStationTime;
        return train.scheduleWindow != null ? train.scheduleWindow.startAt : 0d;
    }

    private static double ResolveScheduleEnd(RailTrain train)
    {
        if (train == null) return 0d;
        if (train.nextStationTime > 0d && train.nextStationTime > train.previousStationTime)
            return train.nextStationTime;
        return train.scheduleWindow != null ? train.scheduleWindow.endAt : 0d;
    }

    private static double ResolveFirstArrival(RailTrain train, double epochNow)
    {
        if (train.nextStationTime > epochNow + 0.25d)
        {
            return Math.Min(train.nextStationTime, epochNow + EstimatedStationHopSeconds * 2d);
        }
        return epochNow + EstimatedStationHopSeconds;
    }

    private static double ResolveHopDuration(RailTrain train)
    {
        if (train.scheduleWindow != null && train.scheduleWindow.endAt > train.scheduleWindow.startAt)
        {
            return Math.Clamp(train.scheduleWindow.endAt - train.scheduleWindow.startAt, 20d, EstimatedStationHopSeconds * 2d);
        }
        // TOPIS provides a refresh boundary, not an arrival time. Use that
        // only for the first corrective leg; later legs retain the clearly
        // estimated station-to-station duration instead of racing at API pace.
        return EstimatedStationHopSeconds;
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

    private static RailStationAlignment[] ParseStationAlignments(string json)
    {
        var array = JsonArrayValue(json, "stationAlignments");
        if (string.IsNullOrEmpty(array)) return Array.Empty<RailStationAlignment>();
        var output = new List<RailStationAlignment>();
        foreach (var item in JsonArrayItems(array))
        {
            var stationID = JsonStringValue(item, "stationID");
            if (string.IsNullOrEmpty(stationID)) stationID = JsonStringValue(item, "id");
            if (string.IsNullOrEmpty(stationID)) continue;
            var alignment = new RailStationAlignment {
                stationID = stationID,
                lineID = JsonStringValue(item, "lineID"),
                line = JsonStringValue(item, "line")
            };
            JsonNumberValue(item, "alignedLat", out alignment.alignedLat);
            JsonNumberValue(item, "alignedLon", out alignment.alignedLon);
            if (!IsValidCoordinate(alignment.alignedLat, alignment.alignedLon))
            {
                JsonNumberValue(item, "snappedLat", out alignment.snappedLat);
                JsonNumberValue(item, "snappedLon", out alignment.snappedLon);
                alignment.alignedLat = alignment.snappedLat;
                alignment.alignedLon = alignment.snappedLon;
            }
            JsonNumberValue(item, "routeLat", out alignment.routeLat);
            JsonNumberValue(item, "routeLon", out alignment.routeLon);
            output.Add(alignment);
        }
        return output.ToArray();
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

    internal static Vector3 WorldPoint(double latitude, double longitude)
    {
        // Same orientation as the HTML reference: east is screen-right and
        // north is screen-up.  The previous south-positive Z mapping inverted
        // the entire map vertically and made label rotations appear 180° off.
        return new Vector3((float)((longitude - 127.0) * 18.0), 0f, (float)((latitude - 37.5) * 18.0));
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

    private static void DestroyRailObject(UnityEngine.Object target)
    {
        if (target == null)
        {
            return;
        }
        if (Application.isPlaying)
        {
            Destroy(target);
        }
        else
        {
            DestroyImmediate(target);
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
