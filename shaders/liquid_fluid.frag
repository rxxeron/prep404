#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform float uProgress;
uniform float uTime;
uniform vec4 uLiquidColor;
uniform vec4 uFoamColor;

out vec4 fragColor;

void main() {
  vec2 point = FlutterFragCoord().xy;
  float wave = sin(point.x * 0.035 + uTime * 2.4) * 5.0;
  float waterline = uResolution.y * (1.0 - uProgress) + wave;
  float distanceToLine = waterline - point.y;
  float fill = smoothstep(-1.5, 1.5, distanceToLine);
  float foam = 1.0 - smoothstep(0.0, 2.0, abs(distanceToLine));
  vec4 liquid = mix(uFoamColor, uLiquidColor, step(foam, 0.5));
  fragColor = vec4(liquid.rgb, liquid.a * fill);
}
