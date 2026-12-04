shader_type spatial;
render_mode world_vertex_coords;
#include "res://assets/shaders/common.gdshaderinc"

// Glossy oil with a thin-film rainbow sheen and slow ripples.
uniform vec3 base : source_color = vec3(0.025, 0.02, 0.035);
uniform float sheen = 0.38;
// Mirror-like by default (V001).  Gameplay spills use a duller setting so the
// dark puddle reads against the floor instead of reflecting the bright room.
uniform float gloss_roughness = 0.03;
uniform float gloss_specular = 0.9;
uniform float gloss_clearcoat = 1.0;
varying vec3 wpos;

void vertex() { wpos = VERTEX; }

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.25;
	float h = fbm(p * 2.2 + vec2(t, -t * 0.7));
	float rip = sin(length(p - vec2(2.3, -0.6)) * 18.0 - TIME * 2.0) * 0.5 + 0.5;
	vec3 vn = normalize(vec3(dFdx(h), 1.0, dFdy(h)));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float phase = h * 2.5 + fres * 1.5 + rip * 0.1;
	vec3 film = 0.5 + 0.5 * cos(6.2831853 * (phase + vec3(0.0, 0.33, 0.67)));
	float mask = smoothstep(0.35, 0.75, h);
	ALBEDO = base + film * sheen * 0.22 * mask;
	EMISSION = film * sheen * 0.06 * mask;
	ROUGHNESS = gloss_roughness;
	METALLIC = 0.1;
	SPECULAR = gloss_specular;
	NORMAL_MAP = vec3(0.5 + (h - 0.5) * 0.15, 0.5 + (rip - 0.5) * 0.04, 1.0);
	CLEARCOAT = gloss_clearcoat;
	CLEARCOAT_ROUGHNESS = 0.0;
}
