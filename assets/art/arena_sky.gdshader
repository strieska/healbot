shader_type canvas_item;

float hill(vec2 uv, float height, float phase) {
 float contour = height + sin(uv.x * 10.1 + phase) * 0.045
  + sin(uv.x * 18.2 + phase) * 0.024;
 return smoothstep(contour, contour + 0.008, uv.y);
}

float puff(vec2 uv, vec2 at, vec2 size) {
 return 1.0 - smoothstep(0.78, 1.0, length((uv - at) / size));
}

void fragment() {
 vec3 sky = mix(vec3(0.32, 0.69, 0.74), vec3(0.77, 0.91, 0.77), UV.y);
 float glow = (1.0 - smoothstep(0.0, 0.45, length((UV - vec2(0.21, 0.28)) * vec2(1.0, 0.66)))) * 0.36;
 sky = mix(sky, vec3(1.0, 0.90, 0.65), glow);
 float clouds = max(puff(UV, vec2(0.19, 0.21), vec2(0.13, 0.055)),
  max(puff(UV, vec2(0.29, 0.29), vec2(0.12, 0.048)),
  puff(UV, vec2(0.84, 0.25), vec2(0.18, 0.054))));
 sky = mix(sky, vec3(0.94, 0.98, 0.85), clouds * 0.56);
 sky = mix(sky, vec3(0.44, 0.72, 0.66), hill(UV, 0.55, 1.0) * 0.66);
 sky = mix(sky, vec3(0.29, 0.56, 0.57), hill(UV, 0.69, 2.4) * 0.56);
 COLOR = vec4(sky, 1.0);
}
