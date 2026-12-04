shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, blend_mix, shadows_disabled;

// Player-coloured silhouette drawn only where the mechanic is hidden behind
// something (a raised car, a wall, a shelf), so players never lose sight of
// their mechanic.  Used as a material overlay.
uniform vec4 color : source_color = vec4(0.2, 0.5, 1.0, 0.6);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

void fragment() {
	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	// reverse-Z: larger = closer.  Visible parts of the mechanic itself are in
	// the depth buffer, so only draw where something clearly nearer (about 30 cm
	// at gameplay distance) covers it; the mechanic's own arms do not count.
	if (FRAGCOORD.z > scene_depth * 0.98) {
		discard;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.55 + 0.45 * rim);
}
