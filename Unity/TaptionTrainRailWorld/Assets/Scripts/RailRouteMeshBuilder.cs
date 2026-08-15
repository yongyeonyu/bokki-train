using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Builds a screen-space rail ribbon from source OSM polylines.
///
/// Each item in <paramref name="sourceSegments"/> is an independent source
/// segment. Items are deliberately never joined, even when they happen to be
/// close to one another. Within one item, duplicate vertices are compacted
/// and the source centerline is retained exactly; the averaged tangent only
/// controls the width direction at a corner.
/// </summary>
public static class RailRouteMeshBuilder
{
    public struct BuildResult
    {
        public Mesh mesh;
        public List<SourceEdge> sourceEdges;

        public bool IsValid
        {
            get { return mesh != null && sourceEdges != null && sourceEdges.Count > 0; }
        }
    }

    /// <summary>A source-backed edge retained for train snapping/path graphs.</summary>
    public struct SourceEdge
    {
        public Vector3 start;
        public Vector3 end;

        public SourceEdge(Vector3 start, Vector3 end)
        {
            this.start = start;
            this.end = end;
        }
    }

    private const float DuplicatePointEpsilonSquared = 0.000001f;
    private const float MinimumMiterLength = 0.0001f;
    private const float MaximumMiterLength = 4f;

    /// <summary>
    /// Creates one mesh containing independent ribbon strips. No bridge edge
    /// is emitted between entries in <paramref name="sourceSegments"/>.
    /// </summary>
    public static BuildResult Build(IList<IList<Vector3>> sourceSegments, string meshName)
    {
        var vertices = new List<Vector3>();
        var sides = new List<Vector2>();
        var tangents = new List<Vector2>();
        var triangles = new List<int>();
        var edges = new List<SourceEdge>();

        if (sourceSegments == null)
        {
            return new BuildResult { mesh = null, sourceEdges = edges };
        }

        for (var segmentIndex = 0; segmentIndex < sourceSegments.Count; segmentIndex++)
        {
            var source = sourceSegments[segmentIndex];
            var points = Compact(source);
            if (points.Count < 2)
            {
                continue;
            }

            var baseIndex = vertices.Count;
            for (var pointIndex = 0; pointIndex < points.Count; pointIndex++)
            {
                var tangent = JoinTangent(points, pointIndex);
                var tangentXZ = new Vector2(tangent.x, tangent.z).normalized;
                if (tangentXZ.sqrMagnitude < MinimumMiterLength)
                {
                    tangentXZ = Vector2.right;
                }

                // The shader expands each vertex in clip space using this
                // tangent and side. Averaging only the tangent leaves the
                // OSM centerline untouched while removing sharp seam kinks.
                var miter = MiterScale(points, pointIndex, tangentXZ);
                vertices.Add(points[pointIndex]);
                sides.Add(new Vector2(miter, 1f));
                tangents.Add(tangentXZ);
                vertices.Add(points[pointIndex]);
                sides.Add(new Vector2(-miter, 0f));
                tangents.Add(tangentXZ);
            }

            for (var pointIndex = 1; pointIndex < points.Count; pointIndex++)
            {
                var quad = baseIndex + (pointIndex - 1) * 2;
                triangles.Add(quad);
                triangles.Add(quad + 1);
                triangles.Add(quad + 2);
                triangles.Add(quad + 2);
                triangles.Add(quad + 1);
                triangles.Add(quad + 3);
                edges.Add(new SourceEdge(points[pointIndex - 1], points[pointIndex]));
            }
        }

        if (vertices.Count == 0)
        {
            return new BuildResult { mesh = null, sourceEdges = edges };
        }

        var mesh = new Mesh
        {
            name = string.IsNullOrEmpty(meshName) ? "rail-route-mesh" : meshName,
            indexFormat = IndexFormat.UInt32
        };
        mesh.SetVertices(vertices);
        mesh.SetUVs(0, sides);
        mesh.SetUVs(1, tangents);
        mesh.SetTriangles(triangles, 0, true);
        mesh.RecalculateBounds();
        return new BuildResult { mesh = mesh, sourceEdges = edges };
    }

    private static List<Vector3> Compact(IList<Vector3> source)
    {
        var result = new List<Vector3>();
        if (source == null)
        {
            return result;
        }

        for (var index = 0; index < source.Count; index++)
        {
            var point = new Vector3(source[index].x, source[index].y, source[index].z);
            if (result.Count == 0 || (result[result.Count - 1] - point).sqrMagnitude > DuplicatePointEpsilonSquared)
            {
                result.Add(point);
            }
        }
        return result;
    }

    private static Vector3 JoinTangent(List<Vector3> points, int index)
    {
        var incoming = index > 0 ? (points[index] - points[index - 1]).normalized : Vector3.zero;
        var outgoing = index + 1 < points.Count ? (points[index + 1] - points[index]).normalized : Vector3.zero;
        var tangent = incoming + outgoing;
        if (tangent.sqrMagnitude < MinimumMiterLength)
        {
            tangent = incoming.sqrMagnitude > MinimumMiterLength ? incoming : outgoing;
        }
        return tangent.normalized;
    }

    private static float MiterScale(List<Vector3> points, int index, Vector2 tangent)
    {
        if (index == 0 || index + 1 == points.Count)
        {
            return 1f;
        }

        var incoming = new Vector2(points[index].x - points[index - 1].x, points[index].z - points[index - 1].z).normalized;
        var outgoing = new Vector2(points[index + 1].x - points[index].x, points[index + 1].z - points[index].z).normalized;
        var normal = new Vector2(-tangent.y, tangent.x);
        var denominator = Vector2.Dot(normal, new Vector2(-incoming.y, incoming.x));
        if (Mathf.Abs(denominator) < 0.1f)
        {
            return MaximumMiterLength;
        }
        return Mathf.Clamp(1f / Mathf.Abs(denominator), 1f, MaximumMiterLength);
    }
}
