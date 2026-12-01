shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec4 base_emerald : source_color = vec4(0.115, 0.255, 0.228, 1.0);
uniform vec4 weave_deep : source_color = vec4(0.082, 0.192, 0.174, 1.0);
uniform vec4 center_pool : source_color = vec4(0.165, 0.345, 0.302, 1.0);
uniform vec4 brass_inlay : source_color = vec4(0.82, 0.66, 0.34, 1.0);

void fragment() {
	// Rich botanical emerald-teal casino/club baize herringbone weave (10:1 contrast vs hens & ivory cards!)
	vec2 w = UV * vec2(58.0, 42.0);
	float diag_a = 0.5 + 0.5 * sin((w.x + w.y) * 3.14159);
	float diag_b = 0.5 + 0.5 * sin((w.x - w.y) * 3.14159);
	float checker = smoothstep(0.25, 0.75, fract(w.x * 0.25));
	float weave = mix(diag_a, diag_b, checker) * 0.14;

	// Subtle Art-Deco brass border & geometric court lines
	vec2 centered = abs(UV - vec2(0.5)) * 2.0;
	float outer_border = smoothstep(0.012, 0.003, abs(max(centered.x, centered.y) - 0.91));
	float inner_border = smoothstep(0.008, 0.002, abs(max(centered.x, centered.y) - 0.87));
	float brass_mask = clamp(outer_border * 0.55 + inner_border * 0.35, 0.0, 0.65);

	// Sunlit emerald pool in the center, deep velvet vignette toward edges
	float dist = length((UV - vec2(0.5)) * vec2(1.70, 1.60));
	float pool = smoothstep(1.08, 0.10, dist);

	vec3 col = mix(weave_deep.rgb, base_emerald.rgb, 0.62 + weave);
	col = mix(col * 0.78, center_pool.rgb, pool * 0.48);
	col = mix(col, brass_inlay.rgb, brass_mask);
	ALBEDO = col;
	ROUGHNESS = 0.88;
}
