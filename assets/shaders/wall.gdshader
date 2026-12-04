shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

uniform vec3 upper : source_color = vec3(0.98, 0.91, 0.76);
uniform vec3 lower : source_color = vec3(0.30, 0.66, 0.66);
uniform vec3 trim : source_color = vec3(0.90, 0.26, 0.24);
uniform vec3 grout : source_color = vec3(0.22, 0.48, 0.5);
uniform vec3 cap : source_color = vec3(0.36, 0.25, 0.24);
uniform float band = 1.25;
uniform float top_y = 3.4;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = VERTEX;
	wnrm = NORMAL;
}

void fragment() {
	vec3 nn = normalize(wnrm);
	float u = abs(nn.z) > 0.5 ? wpos.x : wpos.z;
	float y = wpos.y;
	vec3 col;
	vec3 bump = vec3(0.0);
	float rough = 0.85;
	if (y < band) {
		// subway tiles
		vec2 t = vec2(u / 0.36, y / 0.18);
		t.x += 0.5 * mod(floor(t.y), 2.0);
		vec2 f = abs(fract(t) - 0.5);
		float gx = (0.5 - f.x) * 0.36, gy = (0.5 - f.y) * 0.18;
		float g = min(gx, gy);
		float m = smoothstep(0.004, 0.012 + fwidth(g), g);
		float tile_var = hash21(floor(t)) * 0.06;
		col = mix(grout, lower * (0.97 + tile_var), m);
		rough = mix(0.9, 0.35, m);
	} else {
		col = upper * (0.95 + 0.06 * fbm(vec2(u, y) * 3.0));
	}
	// red trim band + skirting
	float tb = 1.0 - smoothstep(0.045, 0.05 + fwidth(y), abs(y - band - 0.03));
	col = mix(col, trim, tb);
	float sk = 1.0 - smoothstep(0.11, 0.115 + fwidth(y), y);
	col = mix(col, trim * 0.55, sk);
	// grime near the floor
	col *= mix(0.78, 1.0, smoothstep(0.0, 0.6, y) * 0.8 + 0.2 * fbm(vec2(u * 2.0, y)));
	// wall top cut-away colour
	if (nn.y > 0.6 || y > top_y - 0.01) {
		col = cap;
		rough = 0.8;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
