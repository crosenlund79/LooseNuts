shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

uniform vec3 grass_a : source_color = vec3(0.42, 0.72, 0.30);
uniform vec3 grass_b : source_color = vec3(0.30, 0.58, 0.24);
uniform vec3 asphalt : source_color = vec3(0.30, 0.30, 0.34);
uniform vec3 pave : source_color = vec3(0.82, 0.79, 0.74);
uniform vec3 line_yellow : source_color = vec3(1.0, 0.82, 0.2);
uniform float road_z0 = -13.0;
uniform float road_z1 = -9.4;
uniform float walk_z0 = -9.4;
uniform float walk_z1 = -8.2;
uniform vec2 drive_x = vec2(-5.0, -1.5);
uniform float garage_back = -4.5;

varying vec3 wpos;

void vertex() {
	wpos = VERTEX;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * 0.5);
	vec3 col = mix(grass_b, grass_a, smoothstep(0.3, 0.7, n));
	col *= 0.9 + 0.15 * fbm(p * 5.0);
	float rough = 0.95;
	// driveway behind the garage
	float drive = step(drive_x.x, p.x) * step(p.x, drive_x.y) * step(walk_z1 - 0.01, p.y) * step(p.y, garage_back + 0.1);
	// front apron in front of the open garage
	float apron = step(-6.6, p.x) * step(p.x, 6.6) * step(3.3, p.y) * step(p.y, 5.6);
	float walk = step(walk_z0, p.y) * step(p.y, walk_z1);
	float road = step(road_z0, p.y) * step(p.y, road_z1);
	vec3 pv = pave * (0.93 + 0.1 * fbm(p * 3.0));
	vec2 slab = abs(fract(p / 1.2) - 0.5);
	pv *= mix(0.85, 1.0, smoothstep(0.47, 0.44, max(slab.x, slab.y)));
	col = mix(col, pv, max(drive, max(apron, walk)));
	vec3 rd = asphalt * (0.9 + 0.2 * fbm(p * 2.5));
	float mid = (road_z0 + road_z1) * 0.5;
	float dash = step(0.5, fract(p.x / 2.0)) * (1.0 - smoothstep(0.06, 0.08, abs(p.y - mid)));
	rd = mix(rd, line_yellow, dash);
	// kerb
	float kerb = 1.0 - smoothstep(0.08, 0.1, abs(p.y - road_z1));
	rd = mix(rd, vec3(0.9, 0.88, 0.85), kerb);
	col = mix(col, rd, road);
	rough = mix(rough, 0.8, max(road, walk));
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
