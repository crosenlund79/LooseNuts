shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

// Outside the gameplay garage: grass, the customer queue lane on the left,
// the exit lane with a chequered finish line on the right, pavements.
uniform vec3 grass_a : source_color = vec3(0.42, 0.72, 0.30);
uniform vec3 grass_b : source_color = vec3(0.30, 0.58, 0.24);
uniform vec3 asphalt : source_color = vec3(0.32, 0.32, 0.36);
uniform vec3 pave : source_color = vec3(0.82, 0.79, 0.74);
uniform vec3 line_white : source_color = vec3(0.97, 0.95, 0.9);
uniform vec3 line_yellow : source_color = vec3(1.0, 0.82, 0.2);
uniform float lane_z = -2.3;
uniform float lane_half = 2.0;
uniform vec4 garage = vec4(-8.4, -5.9, 8.4, 4.2);   // x0, z0, x1, z1
uniform vec2 finish_x = vec2(9.6, 10.4);
uniform vec3 queue_slots = vec3(-12.4, -16.8, -21.2);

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
	// pavement ring around the garage
	vec2 gp = vec2(clamp(p.x, garage.x, garage.z), clamp(p.y, garage.y, garage.w));
	float pv_mask = 1.0 - step(1.3, length(p - gp));
	vec3 pv = pave * (0.93 + 0.1 * fbm(p * 3.0));
	vec2 slab = abs(fract(p / 1.2) - 0.5);
	pv *= mix(0.85, 1.0, smoothstep(0.47, 0.44, max(slab.x, slab.y)));
	col = mix(col, pv, pv_mask);
	// lanes
	float lane = step(abs(p.y - lane_z), lane_half) * (1.0 - step(garage.x, p.x) * step(p.x, garage.z));
	vec3 rd = asphalt * (0.9 + 0.2 * fbm(p * 2.5));
	float edge = 1.0 - smoothstep(0.06, 0.08 + fwidth(p.y), abs(abs(p.y - lane_z) - lane_half + 0.18));
	rd = mix(rd, line_white, edge * 0.9);
	// queue bays: white "T" marks between waiting cars
	for (int i = 0; i < 3; i++) {
		float x = queue_slots[i] - 2.05;
		float t = 1.0 - smoothstep(0.05, 0.07 + fwidth(p.x), abs(p.x - x));
		t *= step(abs(p.y - lane_z), lane_half - 0.4);
		rd = mix(rd, line_yellow, t * 0.85);
	}
	// chequered finish line after the exit gate
	if (p.x > finish_x.x && p.x < finish_x.y) {
		vec2 c = floor((p - vec2(finish_x.x, lane_z)) / 0.4);
		float chk = mod(c.x + c.y, 2.0);
		rd = mix(vec3(0.08, 0.08, 0.1), line_white, chk);
	}
	col = mix(col, rd, lane);
	rough = mix(rough, 0.75, max(lane, pv_mask));
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
