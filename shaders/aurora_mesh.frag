#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform float uTime;
uniform vec4 uColorPrimary;
uniform vec4 uColorSecondary;
uniform vec4 uColorBackground;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uResolution;
  float waveA = sin(uv.x * 5.2 + uTime * 0.45) * 0.5 + 0.5;
  float waveB = cos(uv.y * 4.1 - uTime * 0.32 + uv.x * 2.0) * 0.5 + 0.5;
  float glow = smoothstep(0.25, 0.9, waveA * 0.55 + waveB * 0.45);
  vec3 aurora = mix(uColorSecondary.rgb, uColorPrimary.rgb, waveA);
  vec3 color = mix(uColorBackground.rgb, aurora, glow * 0.24);
  fragColor = vec4(color, uColorBackground.a);
}
