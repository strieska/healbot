shader_type canvas_item;

uniform float fade_width = 100.0;
varying float local_x;

void vertex() {
 local_x = VERTEX.x;
}

void fragment() {
 COLOR.a *= smoothstep(0.0, fade_width, local_x);
}
