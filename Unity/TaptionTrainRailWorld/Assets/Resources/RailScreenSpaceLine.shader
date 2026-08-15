Shader "Taption/RailScreenSpaceLine"
{
    Properties
    {
        _Color ("Color", Color) = (1, 1, 1, 1)
        _LineWidthPixels ("Line Width Pixels", Float) = 2
    }
    SubShader
    {
        Tags { "Queue"="Geometry+5" "RenderType"="Opaque" }
        LOD 50
        Pass
        {
            Cull Off
            ZWrite On
            ZTest LEqual
            Blend SrcAlpha OneMinusSrcAlpha

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 side : TEXCOORD0;
                float2 tangentXZ : TEXCOORD1;
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
            };

            fixed4 _Color;
            float _LineWidthPixels;

            v2f vert(appdata input)
            {
                v2f output;
                float4 centerClip = UnityObjectToClipPos(input.vertex);
                float3 tangent = normalize(float3(input.tangentXZ.x, 0, input.tangentXZ.y));
                float4 forwardClip = UnityObjectToClipPos(input.vertex + float4(tangent * 0.1, 0));
                float centerW = max(abs(centerClip.w), 0.00001);
                float forwardW = max(abs(forwardClip.w), 0.00001);
                float2 directionNdc = forwardClip.xy / forwardW - centerClip.xy / centerW;
                float directionLength = max(length(directionNdc), 0.00001);
                float2 normalNdc = float2(-directionNdc.y, directionNdc.x) / directionLength;
                float2 pixelsToNdc = 2.0 / _ScreenParams.xy;
                float2 offsetNdc = normalNdc * input.side.x * (_LineWidthPixels * 0.5) * pixelsToNdc;
                centerClip.xy += offsetNdc * centerClip.w;
                output.vertex = centerClip;
                return output;
            }

            fixed4 frag(v2f input) : SV_Target
            {
                return _Color;
            }
            ENDCG
        }
    }
}
