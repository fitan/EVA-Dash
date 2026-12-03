//
//  EVACockpitShaderSource — Metal shader embedded as a Swift literal so the
//  GPU EVA cockpit can compile it at runtime with makeLibrary(source:) on both
//  iOS and macOS without shipping a .metal build rule.
//

import Foundation

enum EVACockpitShaderSource {
    static let source = #"""
//
//  NinebotCyberShaders.metal (Theatrical Final Form — EVA-01 / EVA-02 / MK-IV)
//  Ninebot 5-Inch Landscape Dashboard (Metal Shading Language)
//
//  Includes:
//  - Procedural NERV Hexagonal Honeycomb Mesh
//  - Volumetric 3D Twisting Hexagonal Tunnel + 84 Plasma Streaks
//  - Real Screen-Space Optical Refraction along Octagonal A.T. Field Shockwaves
//  - 4-Tap Radial Zoom Motion Blur + Peripheral FOV Stretch at Hyper Speed
//  - Horizontal Anamorphic Lens Flare + >=100 km/h Emergency Crimson Strobe + ACES Filmic Tone Map
//

#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

struct CockpitUniforms {
    float  time;
    float  speedKmh;
    float  warpIntensity;
    float  tunnelPhase;
    float  atFieldPhase;
    float  flareIntensity;
    float  criticalLevel;   // 0.0 below 100 km/h, 1.0 at >= 100 km/h
    float  shakeAngle;
    float  zoomPulse;
    float2 shakeOffset;
    float2 resolution;
    float3 bgColor;
    float3 primaryColor;
    float3 secondaryColor;
    float3 warpColor;
    float3 warpSecColor;
    float3 atFieldColor;
};

vertex VertexOut cyberFullscreenVertex(uint vid [[vertex_id]]) {
    float2 pos[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };
    VertexOut out;
    out.position = float4(pos[vid], 0.0, 1.0);
    out.uv = pos[vid] * 0.5 + 0.5;
    return out;
}

static inline float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

static inline float hash21(float2 p) {
    float3 p3 = fract(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

static inline float hexHoneycombEdge(float2 uv, float aspect, float scale) {
    float2 p = float2(uv.x * aspect, uv.y) * scale;
    const float r3 = 1.7320508;
    float2 s1 = float2(fmod(p.x, 1.0) - 0.5, fmod(p.y, r3) - r3 * 0.5);
    float2 s2 = float2(fmod(p.x + 0.5, 1.0) - 0.5, fmod(p.y + r3 * 0.5, r3) - r3 * 0.5);
    float2 h = (dot(s1, s1) < dot(s2, s2)) ? abs(s1) : abs(s2);
    float hexD = max(h.x, h.x * 0.5 + h.y * (r3 * 0.5));
    return exp(-abs(0.5 - hexD) * 34.0);
}

static float3 sampleVolumetricAtUV(float2 uv, constant CockpitUniforms &u) {
    float aspect = u.resolution.x / max(u.resolution.y, 1.0);
    float2 p = (uv - 0.5) * float2(aspect, 1.0) * 2.0;
    float r = length(p);
    float angle = atan2(p.y, p.x);
    float warp = clamp(u.warpIntensity, 0.0, 1.0);
    float3 hot = float3(1.0, 0.97, 0.96);

    // Optical Lens Refraction along expanding Octagonal A.T. Field crest!
    if (u.atFieldPhase > 0.02 && u.atFieldPhase < 0.96) {
        float octSec = cos(fmod(angle + M_PI_F, M_PI_F / 4.0) - M_PI_F / 8.0);
        float octR = r * octSec;
        float waveR = u.atFieldPhase * 1.65;
        float fade = sin(u.atFieldPhase * M_PI_F);
        float band = exp(-pow((octR - waveR) * 14.0, 2.0)) * fade;
        p -= normalize(p + float2(1e-5)) * (band * 0.085);
        r = length(p);
        angle = atan2(p.y, p.x);
    }

    // 1. Ambient Nebula + NERV Hexagonal Honeycomb
    float3 col = u.bgColor + u.primaryColor * (exp(-r * 1.15) * 0.16);
    float hexEdge = hexHoneycombEdge(uv, aspect, 14.0);
    float hexPulse = 0.11 + 0.05 * sin(u.time * 3.5) + warp * 0.12;
    col += mix(u.primaryColor, u.secondaryColor, 0.22) * hexEdge * (0.45 + 0.55 * smoothstep(0.25, 1.1, r)) * hexPulse;

    // 2. Smooth Anti-Aliased Synth-Horizon Floor
    float floorMask = smoothstep(-0.06, -0.42, p.y);
    if (floorMask > 0.001) {
        float gy = 0.25 / max(-p.y + 0.06, 0.06);
        float gx = p.x * gy * 1.45;
        float grid = max(exp(-abs(fract(gx) - 0.5) * 28.0),
                         exp(-abs(fract(gy - u.tunnelPhase * 0.85) - 0.5) * 24.0)) * floorMask * exp(-gy * 0.16);
        col += u.primaryColor * grid * (0.44 + 0.18 * (1.0 - warp));
    }

    // 3. Volumetric 3D Twisting Hexagonal Tunnel + 84 Plasma Streaks
    if (warp > 0.005) {
        float safeR = max(r, 0.05);
        float baseDepth = 1.0 / safeR;
        float twist = 0.32 * warp * sin(u.time * 1.6) * min(baseDepth * 0.30, 1.9);
        float twAng = angle + twist;

        float hexSec = cos(fmod(twAng + M_PI_F, M_PI_F / 3.0) - M_PI_F / 6.0);
        float depth = 1.0 / max(r * hexSec, 0.05);

        float zGate = fract(depth * 0.92 - u.tunnelPhase * 3.0);
        float gateDist = abs(zGate - 0.5) * 2.0;
        float gateGlow = exp(-gateDist * 6.5);
        float gateCore = exp(-gateDist * 24.0);

        float railPhase = fract((twAng + M_PI_F) / (M_PI_F / 3.0));
        float railBeam = exp(-abs(railPhase - 0.5) * 28.0);

        float centerHole = smoothstep(0.18, 0.48, r);
        float edgeBoost = smoothstep(0.18, 1.08, r);

        col += u.warpColor * gateGlow * 1.12 * centerHole * warp * (0.65 + 0.85 * edgeBoost);
        col += u.warpSecColor * railBeam * 0.88 * centerHole * warp * (0.65 + 0.85 * edgeBoost);
        col += hot * (gateCore * 0.55 + railBeam * gateGlow * 0.72) * centerHole * warp;

        float sn = (angle + M_PI_F) / (2.0 * M_PI_F) * 84.0;
        float sid = floor(sn);
        float sloc = fract(sn) - 0.5;
        float seed = hash11(sid * 23.17);
        float sz = fract(baseDepth * 0.45 - u.tunnelPhase * (3.6 + seed * 4.4) + seed * 12.0);
        float streak = exp(-abs(sloc) * 24.0) * smoothstep(0.12, 0.92, sz) * (1.0 - smoothstep(0.92, 1.0, sz));
        streak *= centerHole * edgeBoost * warp * 1.72;
        float3 sCol = (seed > 0.78) ? hot : ((seed > 0.52) ? u.warpSecColor : u.warpColor);
        col += sCol * streak;
    }

    // 4. Nested Concentric Octagonal A.T. Field Rings
    if (u.atFieldPhase > 0.001 && u.atFieldPhase < 1.0) {
        float octSec = cos(fmod(angle + M_PI_F, M_PI_F / 4.0) - M_PI_F / 8.0);
        float octR = r * octSec;
        float fade = sin(u.atFieldPhase * M_PI_F);
        for (int k = 0; k < 3; k++) {
            float targetR = u.atFieldPhase * 1.65 - float(k) * 0.22;
            if (targetR > 0.05) {
                float ring = exp(-pow((octR - targetR) * 18.0, 2.0)) * fade * (1.35 - float(k) * 0.25);
                col += mix(u.atFieldColor, hot, 0.25) * ring;
            }
        }
    }

    // 5. Horizontal Sci-Fi Anamorphic Lens Flare
    if (u.flareIntensity > 0.01) {
        float flV = exp(-pow((p.y + 0.02) * 32.0, 2.0)) * exp(-abs(p.x) * 1.1) * u.flareIntensity * 0.88;
        float flC = exp(-pow((p.y + 0.02) * 90.0, 2.0)) * exp(-abs(p.x) * 1.8) * u.flareIntensity * 1.05;
        col += u.warpColor * flV + hot * flC;
    }

    return col;
}

fragment float4 cyberTunnelFragment(
    VertexOut in [[stage_in]],
    constant CockpitUniforms &u [[buffer(0)]]
) {
    float2 uv = in.uv;
    float warp = clamp(u.warpIntensity, 0.0, 1.0);

    // Layer 1 Vibration: XY + Rotational Roll + Micro-Zoom
    float2 d = (uv - 0.5) / max(u.zoomPulse, 1.0);
    float c = cos(u.shakeAngle);
    float s = sin(u.shakeAngle);
    float2 baseUV = float2(d.x * c - d.y * s, d.x * s + d.y * c) + 0.5 + u.shakeOffset;

    if (warp > 0.30) {
        float sliceY = floor(baseUV.y * 40.0);
        float tick = floor(u.time * 20.0);
        if (hash21(float2(sliceY, tick)) > 0.94) {
            baseUV.x += (hash21(float2(sliceY + 4.1, tick)) - 0.5) * 0.032 * warp;
        }
    }

    // 4-Tap Radial Motion Blur + Peripheral FOV Stretch at High Speed!
    float3 color = float3(0.0);
    if (warp > 0.08) {
        float strength = warp * mix(0.065, 0.095, u.criticalLevel);
        float2 delta = baseUV - 0.5;
        float r2 = dot(delta * 2.0, delta * 2.0);
        const float weights[4] = { 0.40, 0.26, 0.20, 0.14 };
        const float taps[4]    = { 0.00, 0.45, 0.90, 1.35 };
        for (int i = 0; i < 4; i++) {
            float sc = 1.0 - strength * taps[i] - r2 * (strength * 0.045);
            color += sampleVolumetricAtUV(0.5 + delta * sc, u) * weights[i];
        }
    } else {
        color = sampleVolumetricAtUV(baseUV, u);
    }

    // >= 100 km/h Crimson Emergency Strobe
    if (u.criticalLevel > 0.5 && fmod(floor(u.time * 12.0), 2.0) < 0.5) {
        color.r = color.r * 1.32 + 0.16;
        color.gb *= 0.68;
    }

    // ACES Filmic Tone Mapping + Contrast Vignette
    color = (color / (color + 0.65)) * 1.52;
    float vig = 1.0 - smoothstep(0.65, 1.50, length((uv - 0.5) * 2.0));
    color *= mix(0.68, 1.0, vig);

    return float4(clamp(color, 0.0, 1.0), 1.0);
}

"""#
}
