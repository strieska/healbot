shader_type canvas_item;

uniform bool selected = false;

void fragment() {
 if (!selected) {
  float luminance = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
  COLOR.rgb = vec3(luminance * 0.72);
 }
}
