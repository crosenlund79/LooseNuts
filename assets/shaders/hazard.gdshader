shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

uniform vec3 a : source_color = vec3(1.0, 0.78, 0.1);
uniform vec3 b : source_color = vec3(0.16, 0.15, 0.18);
varying vec3 wpos;

void vertex() { wpos = VERTEX; }

void fragment() {
	float s = stripes(wpos.x + wpos.y + wpos.z, 0.36);
	ALBEDO = mix(b, a, s);
	ROUGHNESS = 0.5;
}
