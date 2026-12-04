shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

uniform vec3 concrete : source_color = vec3(0.80, 0.77, 0.72);
uniform vec3 concrete_dark : source_color = vec3(0.68, 0.64, 0.60);
uniform vec3 line_yellow : source_color = vec3(1.0, 0.78, 0.12);
uniform vec3 line_white : source_color = vec3(0.97, 0.95, 0.9);
uniform vec3 hazard_dark : source_color = vec3(0.16, 0.15, 0.18);
uniform vec2 lift_center = vec2(2.5, -1.3);
uniform vec2 lift_half = vec2(2.2, 2.3);
uniform vec2 bay_center = vec2(-3.25, -2.15);
uniform vec2 bay_half = vec2(1.55, 1.9);
uniform float door_z = -4.2;
uniform vec2 door_x = vec2(-4.9, -1.6);

varying vec3 wpos;

void vertex() {
	wpos = VERTEX;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * 0.9);
	float n2 = fbm(p * 4.0 + 7.0);
	vec3 col = mix(concrete_dark, concrete, 0.55 + 0.25 * (n - 0.5));
	col *= 0.96 + 0.06 * n2;
	// large slabs with a subtle alternating tone and soft seams
	vec2 cell = floor(p / 1.2 + 0.5);
	col *= 1.0 + 0.035 * (mod(cell.x + cell.y, 2.0) * 2.0 - 1.0) + 0.03 * (hash21(cell) - 0.5);
	vec2 g = abs(fract(p / 1.2 + 0.5) - 0.5) * 1.2;
	float seam = min(g.x, g.y);
	float aa = fwidth(seam);
	col *= mix(0.8, 1.0, smoothstep(0.0, 0.014 + aa, seam));
	// small grime blotches + tyre tracks towards the door
	float grime = smoothstep(0.62, 0.8, fbm(p * 1.3 + 3.0));
	col *= 1.0 - grime * 0.07;
	float track = 0.0;
	for (int i = -1; i <= 1; i += 2) {
		float x = bay_center.x + float(i) * 0.66;
		track += (1.0 - smoothstep(0.1, 0.18, abs(p.x - x))) * smoothstep(1.5, -4.5, p.y) * 0.5;
	}
	col *= 1.0 - track * 0.12 * (0.6 + 0.4 * n2);
	// lift bay: yellow outline with corner hazard blocks
	float ly = rect_line(p, lift_center, lift_half, 0.12);
	// arriving bay: white dashed outline
	float wy = rect_line(p, bay_center, bay_half, 0.1);
	float dash = step(0.35, fract((p.x + p.y) * 1.2));
	// walkway arrows / hazard at door threshold
	float thr = rect_fill(p, vec2((door_x.x + door_x.y) * 0.5, door_z + 0.2), vec2((door_x.y - door_x.x) * 0.5, 0.2));
	float haz = stripes(p.x + p.y, 0.4);
	vec3 paint = col;
	float wear = smoothstep(0.25, 0.6, fbm(p * 6.0));
	paint = mix(paint, line_yellow, ly * (0.75 + 0.25 * wear));
	paint = mix(paint, line_white, wy * dash * (0.7 + 0.3 * wear));
	paint = mix(paint, mix(hazard_dark, line_yellow, haz), thr);
	// interior edge darkening near walls (fake contact AO)
	float edge = min(min(p.x + 5.9, 5.9 - p.x), p.y + 4.2);
	paint *= mix(0.72, 1.0, smoothstep(0.0, 0.9, edge));
	ALBEDO = paint;
	ROUGHNESS = mix(0.85, 0.55, ly + wy * dash + thr) - 0.1 * grime;
	SPECULAR = 0.35;
}
