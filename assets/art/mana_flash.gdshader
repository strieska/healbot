shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 edge_distance = min(UV, vec2(1.0) - UV);
	float edge = min(edge_distance.x, edge_distance.y);
	float vignette = 1.0 - smoothstep(0.0, 0.15, edge);
	COLOR = vec4(0.88, 0.04, 0.07, COLOR.a * vignette * 0.8);
}
