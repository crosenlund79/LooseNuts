shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

// Gameplay garage floor: painted concrete with the station markings.
uniform vec3 concrete : source_color = vec3(0.80, 0.77, 0.72);
uniform vec3 concrete_dark : source_color = vec3(0.68, 0.64, 0.60);
uniform vec3 line_yellow : source_color = vec3(1.0, 0.78, 0.12);
uniform vec3 line_white : source_color = vec3(0.97, 0.95, 0.9);
uniform vec3 line_blue : source_color = vec3(0.2, 0.55, 0.95);
uniform vec3 line_green : source_color = vec3(0.25, 0.78, 0.38);
uniform vec3 hazard_dark : source_color = vec3(0.16, 0.15, 0.18);
uniform vec2 intake_center = vec2(-6.7, -2.3);
uniform vec2 intake_half = vec2(1.3, 1.3);
uniform vec2 analysis_center = vec2(-2.3, -2.3);
uniform vec2 analysis_half = vec2(1.95, 1.4);
uniform vec2 lift_center = vec2(3.5, -2.3);
uniform vec2 lift_half = vec2(2.05, 1.35);
uniform vec2 door_z = vec2(-4.4, -0.2);
uniform vec2 walls_x = vec2(-8.0, 8.0);
uniform vec2 walls_z = vec2(-5.5, 4.0);

varying vec3 wpos;

void vertex() {
	wpos = VERTEX;
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float line_mask(float sd, float w) {
	float aa = fwidth(sd) * 1.2;
	return 1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, sd);
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * 0.9);
	float n2 = fbm(p * 4.0 + 7.0);
	vec3 col = mix(concrete_dark, concrete, 0.55 + 0.25 * (n - 0.5));
	col *= 0.96 + 0.06 * n2;
	vec2 cell = floor(p / 1.2 + 0.5);
	col *= 1.0 + 0.035 * (mod(cell.x + cell.y, 2.0) * 2.0 - 1.0) + 0.03 * (hash21(cell) - 0.5);
	vec2 g = abs(fract(p / 1.2 + 0.5) - 0.5) * 1.2;
	float seam = min(g.x, g.y);
	col *= mix(0.8, 1.0, smoothstep(0.0, 0.014 + fwidth(seam), seam));
	float grime = smoothstep(0.62, 0.8, fbm(p * 1.3 + 3.0));
	col *= 1.0 - grime * 0.07;
	// tyre tracks along the service lane
	float track = 0.0;
	for (int i = -1; i <= 1; i += 2) {
		float z = lift_center.y + float(i) * 0.7;
		track += (1.0 - smoothstep(0.1, 0.2, abs(p.y - z))) * 0.5;
	}
	col *= 1.0 - track * 0.1 * (0.5 + 0.5 * n2);

	float wear = 0.75 + 0.25 * smoothstep(0.25, 0.6, fbm(p * 6.0));
	vec3 paint = col;
	float painted = 0.0;
	// intake: white dashed box
	float wi = rect_line(p, intake_center, intake_half, 0.1) * step(0.4, fract((p.x + p.y) * 1.2));
	paint = mix(paint, line_white, wi * wear);
	// analysis bay: blue box + magnifier glyph
	float ab = rect_line(p, analysis_center, analysis_half, 0.13);
	vec2 q = p - analysis_center - vec2(-0.25, 0.1);
	float ring = line_mask(abs(length(q) - 0.42), 0.13);
	float handle = line_mask(sd_segment(q, vec2(0.3, 0.3), vec2(0.72, 0.72)), 0.2);
	float mag = max(ring, handle);
	paint = mix(paint, line_blue, max(ab, mag * 0.8) * wear);
	// lift bay: yellow box with hazard corners
	float lb = rect_line(p, lift_center, lift_half, 0.14);
	vec2 dl = abs(p - lift_center) - lift_half + 0.45;
	float corner = step(0.0, dl.x) * step(0.0, dl.y) * rect_fill(p, lift_center, lift_half);
	float hz = stripes(p.x + p.y, 0.3);
	paint = mix(paint, line_yellow, lb * wear);
	paint = mix(paint, mix(hazard_dark, line_yellow, hz), corner * wear);
	// exit lane: green chevrons pointing at the exit gate
	float chev = 0.0;
	if (p.x > 5.9 && p.x < 7.75 && abs(p.y - lift_center.y) < 0.95) {
		float u = fract((p.x - abs(p.y - lift_center.y) * 0.8) / 0.62);
		chev = line_mask(abs(u - 0.5), 0.26);
	}
	paint = mix(paint, line_green, chev * wear);
	// hazard thresholds at both doors
	float in_door = step(door_z.x, p.y) * step(p.y, door_z.y);
	float thr = in_door * (step(walls_x.x - 0.4, p.x) * step(p.x, walls_x.x + 0.3) + step(walls_x.y - 0.3, p.x) * step(p.x, walls_x.y + 0.4));
	paint = mix(paint, mix(hazard_dark, line_yellow, stripes(p.x + p.y, 0.4)), thr);
	painted = max(max(wi, ab), max(lb, max(chev, thr)));
	// darker near the walls (fake contact shadow)
	float edge = min(min(p.x - walls_x.x, walls_x.y - p.x), p.y - walls_z.x);
	edge = max(edge, in_door * 2.0);
	paint *= mix(0.74, 1.0, smoothstep(0.0, 0.9, edge));
	ALBEDO = paint;
	ROUGHNESS = mix(0.85, 0.55, painted) - 0.1 * grime;
	SPECULAR = 0.35;
}
