shader_type spatial;
// Toy-like sea around the mission-map island: turquoise shallows, deeper blue
// further out, a soft foam line where it meets the beach, gentle sparkle.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform vec3 shallow : source_color = vec3(0.36, 0.86, 0.86);
uniform vec3 deep : source_color = vec3(0.12, 0.47, 0.78);
uniform vec3 foam_col : source_color = vec3(1.0, 1.0, 0.98);
uniform float depth_range = 2.6;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	float water_depth = clamp(-v.z - (-VERTEX.z), 0.0, 50.0);
	float t = clamp(water_depth / depth_range, 0.0, 1.0);
	vec3 col = mix(shallow, deep, smoothstep(0.0, 1.0, t));
	float wob = 0.12 * sin(TIME * 1.6 + world_pos.x * 0.35 + world_pos.z * 0.25);
	float foam = 1.0 - smoothstep(0.08, 0.45 + wob, water_depth);
	col = mix(col, foam_col, foam * 0.85);
	ALBEDO = col;
	ALPHA = clamp(mix(0.6, 0.94, t) + foam, 0.0, 1.0);
	float wx = sin(world_pos.x * 0.8 + TIME * 1.3) + sin(world_pos.z * 0.9 - TIME * 1.1) * 0.7;
	float wz = cos(world_pos.z * 0.7 + TIME * 1.2) + cos(world_pos.x * 1.1 - TIME * 0.9) * 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(wx * 0.05, 0.0, wz * 0.05, 0.0)).xyz);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
