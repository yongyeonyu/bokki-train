using System;
using UnityEngine;

/// <summary>
/// iOS rail-world camera input. Touch samples may arrive faster than display
/// refresh; Update only accumulates them and LateUpdate applies a single pan /
/// pinch transform per displayed frame.
/// </summary>
[RequireComponent(typeof(Camera))]
public sealed class RailWorldCameraController : MonoBehaviour
{
    public event Action ViewportChanged;

    private const int TargetFrameRate = 120;
    // The smaller lower bound supports station/transfer detail without
    // allowing tokens to grow: bridge markers are screen-size converted.
    // Keep the previous 1.25 world-unit minimum as the reference and expose
    // exactly 20x more detail for deep station/vehicle inspection.
    private const float MinimumOrthographicSize = 0.0625f;
    private const float MaximumOrthographicSize = 64f;
    private const float PanResponse = 1.35f;
    private const float PinchResponse = 1.18f;
    private Camera worldCamera;
    private Vector2 queuedPanPixels;
    private float queuedLogZoom;
    private bool hasBounds;
    private Bounds mapBounds;

    private void Awake()
    {
        worldCamera = GetComponent<Camera>();
        ConfigureDisplayRate();
        Input.multiTouchEnabled = true;
    }

    public static void ConfigureDisplayRate()
    {
        Application.targetFrameRate = TargetFrameRate;
        QualitySettings.vSyncCount = 0;
    }

    /// <summary>Restricts gestures to the loaded rail-world bounds.</summary>
    public void SetMapBounds(Bounds bounds)
    {
        mapBounds = bounds;
        hasBounds = true;
        ClampCameraToBounds();
    }

    /// <summary>Applies an explicit tactical zoom level without bypassing bounds or LOD updates.</summary>
    public void SetOrthographicSize(float requestedSize)
    {
        if (worldCamera == null)
        {
            return;
        }
        var clamped = Mathf.Clamp(requestedSize, MinimumOrthographicSize, MaximumOrthographicSize);
        if (Mathf.Approximately(worldCamera.orthographicSize, clamped))
        {
            return;
        }
        worldCamera.orthographicSize = clamped;
        ClampCameraToBounds();
        ViewportChanged?.Invoke();
    }

    /// <summary>
    /// Applies the native app's last-known/current coordinate as the initial
    /// map focus.  The coordinate is already projected by RailWorldBridge;
    /// gestures remain bounded to the loaded source-backed rail network.
    /// </summary>
    public void SetCenterAndOrthographicSize(Vector3 worldCenter, float requestedSize)
    {
        if (worldCamera == null)
        {
            return;
        }
        var position = worldCamera.transform.position;
        position.x = worldCenter.x;
        position.z = worldCenter.z;
        worldCamera.transform.position = position;
        worldCamera.orthographicSize = Mathf.Clamp(
            requestedSize,
            MinimumOrthographicSize,
            MaximumOrthographicSize
        );
        ClampCameraToBounds();
        ViewportChanged?.Invoke();
    }

    private void Update()
    {
        if (Input.touchCount >= 2)
        {
            var first = Input.GetTouch(0);
            var second = Input.GetTouch(1);
            var currentFirst = first.position;
            var currentSecond = second.position;
            var previousFirst = currentFirst - first.deltaPosition;
            var previousSecond = currentSecond - second.deltaPosition;
            var previousDistance = Vector2.Distance(previousFirst, previousSecond);
            var currentDistance = Vector2.Distance(currentFirst, currentSecond);
            if (previousDistance > 0 && currentDistance > 0)
            {
                queuedLogZoom += Mathf.Log(previousDistance / currentDistance) * PinchResponse;
            }
            queuedPanPixels += ((first.deltaPosition + second.deltaPosition) * 0.5f) * PanResponse;
            return;
        }

        if (Input.touchCount == 1)
        {
            queuedPanPixels += Input.GetTouch(0).deltaPosition * PanResponse;
        }

#if UNITY_EDITOR || UNITY_STANDALONE
        if (Input.GetMouseButton(0))
        {
            queuedPanPixels += new Vector2(Input.GetAxisRaw("Mouse X"), Input.GetAxisRaw("Mouse Y")) * 12f;
        }
        var wheel = Input.mouseScrollDelta.y;
        if (Mathf.Abs(wheel) > 0.001f)
        {
            queuedLogZoom += -wheel * 0.12f;
        }
#endif
    }

    private void LateUpdate()
    {
        if (worldCamera == null)
        {
            return;
        }

        var didChange = false;
        if (Mathf.Abs(queuedLogZoom) > 0.0001f)
        {
            worldCamera.orthographicSize = Mathf.Clamp(
                worldCamera.orthographicSize * Mathf.Exp(queuedLogZoom),
                MinimumOrthographicSize,
                MaximumOrthographicSize
            );
            didChange = true;
        }
        if (queuedPanPixels.sqrMagnitude > 0.0001f)
        {
            var worldPerPixel = (worldCamera.orthographicSize * 2f) / Mathf.Max(1f, worldCamera.pixelHeight);
            var worldPan = (worldCamera.transform.right * -queuedPanPixels.x
                + worldCamera.transform.up * -queuedPanPixels.y) * worldPerPixel;
            worldCamera.transform.position += worldPan;
            didChange = true;
        }
        queuedPanPixels = Vector2.zero;
        queuedLogZoom = 0f;

        if (!didChange)
        {
            return;
        }
        ClampCameraToBounds();
        ViewportChanged?.Invoke();
    }

    private void ClampCameraToBounds()
    {
        if (!hasBounds || worldCamera == null)
        {
            return;
        }
        var halfHeight = worldCamera.orthographicSize;
        var halfWidth = halfHeight * worldCamera.aspect;
        var minimumX = mapBounds.min.x + halfWidth;
        var maximumX = mapBounds.max.x - halfWidth;
        var minimumZ = mapBounds.min.z + halfHeight;
        var maximumZ = mapBounds.max.z - halfHeight;
        var position = worldCamera.transform.position;
        position.x = minimumX > maximumX
            ? mapBounds.center.x
            : Mathf.Clamp(position.x, minimumX, maximumX);
        position.z = minimumZ > maximumZ
            ? mapBounds.center.z
            : Mathf.Clamp(position.z, minimumZ, maximumZ);
        worldCamera.transform.position = position;
    }
}
