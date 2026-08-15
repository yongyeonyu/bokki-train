Shader "Taption/HtmlMapPaperBackground"
{
    Properties
    {
        _PaperColor ("Paper (#fbf6ea)", Color) = (0.98431373, 0.96470588, 0.91764706, 1)
        _WhiteColor ("Diagonal white", Color) = (1, 0.99215686, 0.96078431, 1)
        _PaperTexture ("Paper texture", 2D) = "white" {}
        _PaperTextureStrength ("Paper texture strength", Range(0, 1)) = 0
        _DiagonalStrength ("Diagonal white strength", Range(0, 1)) = 1
        _GridColor ("Grid / boundary color", Color) = (0.894, 0.91, 0.929, 1)
        _GridOpacity ("Grid opacity", Range(0, 1)) = 0
        _GridSpacing ("Grid spacing", Float) = 2
        _GridWidth ("Grid line width", Range(0.001, 0.25)) = 0.018
        _BoundaryWidth ("Boundary inset", Range(0, 0.2)) = 0.04
        _BoundaryOpacity ("Boundary opacity", Range(0, 1)) = 0
    }
    SubShader
    {
        Tags { "Queue"="Geometry-1" "RenderType"="Opaque" }
        LOD 100
        Pass
        {
            Cull Off
            ZWrite On
            ZTest LEqual
            Lighting Off

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; };
            struct v2f { float4 vertex : SV_POSITION; float2 uv : TEXCOORD0; };
            fixed4 _PaperColor, _WhiteColor, _GridColor;
            sampler2D _PaperTexture;
            float _PaperTextureStrength;
            float _DiagonalStrength, _GridOpacity, _GridSpacing, _GridWidth;
            float _BoundaryWidth, _BoundaryOpacity;

            v2f vert(appdata input)
            {
                v2f output;
                output.vertex = UnityObjectToClipPos(input.vertex);
                output.uv = input.uv;
                return output;
            }

            fixed4 frag(v2f input) : SV_Target
            {
                // Matches the HTML map card's linear-gradient(145deg, #fff, #f7f8fa).
                float diagonal = saturate((input.uv.x + input.uv.y) * 0.5);
                float whiteMix = saturate((1.0 - diagonal) * _DiagonalStrength);
                fixed3 color = lerp(_PaperColor.rgb, _WhiteColor.rgb, whiteMix);
                fixed3 paperTexture = tex2D(_PaperTexture, input.uv * 5.0).rgb;
                color = lerp(color, paperTexture, _PaperTextureStrength);

                float2 gridPosition = input.uv * max(_GridSpacing, 0.001);
                float2 distanceToGrid = min(frac(gridPosition), 1.0 - frac(gridPosition));
                float gridLine = 1.0 - smoothstep(0.0, max(_GridWidth, 0.001), min(distanceToGrid.x, distanceToGrid.y));
                color = lerp(color, _GridColor.rgb, gridLine * _GridOpacity);

                float edge = min(min(input.uv.x, 1.0 - input.uv.x), min(input.uv.y, 1.0 - input.uv.y));
                float boundary = 1.0 - smoothstep(0.0, max(_BoundaryWidth, 0.001), edge);
                color = lerp(color, _GridColor.rgb, boundary * _BoundaryOpacity);
                return fixed4(color, 1.0);
            }
            ENDCG
        }
    }
}
