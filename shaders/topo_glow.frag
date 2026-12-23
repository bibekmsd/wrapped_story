#version 460 core

// Topographic glow for wrapped_story: soft contour bands of heat climb in
// from the edges of the frame and stay clear of the slide's content. A port
// of the WebGL background in the original design, for Impeller and Skia.
//
// Flutter's fragment coordinates run top-down, so unlike WebGL the y axis is
// not flipped. The aspect ratio comes from uRes instead of being fixed at
// 9:16, so the glow also fits full-screen and landscape frames.

#include <flutter/runtime_effect.glsl>

uniform vec2 uRes;    // painted area in logical pixels
uniform float uT;     // time in seconds; frozen while the story is paused
uniform float uP;     // phase 0..1, runs faster while kicked
uniform float uK;     // kick: a pulse that swells the bands, decays to 0
uniform float uX;     // smoothed slide index, drifts the field between slides
uniform float uH;     // content height / frame height, keeps text clear
uniform vec3 uBase;   // colour ramp, from the clear middle outwards
uniform vec3 uBand1;
uniform vec3 uBand2;
uniform vec3 uBand3;
uniform vec3 uBand4;
uniform vec3 uBand5;
uniform vec3 uBand6;
uniform vec3 uBand7;

out vec4 fragColor;

float field(vec2 p) {
  return 0.5 * sin(p.x * 2.1 + 1.3 * sin(p.y * 1.2 + uT * 0.16) + uT * 0.11)
      + 0.32 * sin(p.y * 2.7 - 1.1 * sin(p.x * 1.9 - uT * 0.13) - uT * 0.09)
      + 0.18 * sin((p.x + p.y) * 4.3 + uT * 0.19);
}

vec3 ramp(float h) {
  vec3 c = uBase;
  c = mix(c, uBand1, smoothstep(0.02, 0.2, h));
  c = mix(c, uBand2, smoothstep(0.18, 0.34, h));
  c = mix(c, uBand3, smoothstep(0.33, 0.46, h));
  c = mix(c, uBand4, smoothstep(0.46, 0.54, h));
  c = mix(c, uBand5, smoothstep(0.55, 0.64, h));
  c = mix(c, uBand6, smoothstep(0.66, 0.80, h));
  c = mix(c, uBand7, smoothstep(0.84, 1.05, h));
  return c;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  float aspect = uRes.x / max(uRes.y, 1.0);
  vec2 p = (frag / max(uRes, vec2(1.0)) * 2.0 - 1.0) * vec2(aspect, 1.0);

  vec2 q = p * 1.25 + vec2(uX * 1.7, uX * 0.9);
  float a = field(q);
  float b = field(q * 1.35 + vec2(a * 0.9, -a * 0.7) + 4.0);

  float side = p.x / max(aspect, 0.001);
  float s = sin(uX * 2.3);
  float y = p.y + 0.053;
  float lean = (y < 0.0 ? 1.0 : -1.0) * s * 0.13 * side;

  float lo = uH + 0.05;
  float room = clamp((1.12 - lo) / 0.62, 0.22, 1.0);
  float t = abs(y) + room * (0.19 * b + 0.08 * a + lean + 0.10 * side * side)
      - 0.02;
  float span = max(0.40, 1.12 - lo);
  float h = (t - lo) / span;
  h = max(h, (abs(side) - 1.0 + 0.20 * b * smoothstep(-0.2, 0.6, a)) * 0.9);
  h += uK * 0.10 * smoothstep(-0.25, 0.4, h);
  h += 0.018 * sin(h * 26.0 - uT * 0.9 - uP * 6.2831853)
      * smoothstep(0.1, 0.4, h);

  vec3 c = ramp(h);
  // Interleaved gradient noise, so the soft bands do not show steps.
  c += (fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))))
      - 0.5) / 255.0;
  fragColor = vec4(c, 1.0);
}
