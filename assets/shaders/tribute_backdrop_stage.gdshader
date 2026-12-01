shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color_a : source_color = vec4(0.11, 0.22, 0.27, 1.0);
uniform vec4 color_b : source_color = vec4(0.18, 0.34, 0.32, 1.0);
uniform vec4 accent_color : source_color = vec4(0.85, 0.62, 0.30, 1.0);
uniform float flow_speed : hint_range(0.0, 2.5) = 0.42;
uniform float fever_mix : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.6, 1.6);
	float t = TIME * flow_speed;

	// Balatro-inspired iterative domain-warped swirl
	vec2 q = p;
	for (int i = 0; i < 4; i++) {
		float fi = float(i) + 1.0;
		q += vec2(
			0.38 / fi * sin(fi * 2.1 * q.y + t + 0.7 * fi),
			0.38 / fi * cos(fi * 2.1 * q.x - t * 0.85 + 1.1 * fi)
		);
	}

	float wave = 0.5 + 0.5 * sin(q.x * 2.4 + q.y * 1.9 + t * 0.4);
	float ribbon = smoothstep(0.66, 0.96, 0.5 + 0.5 * cos(q.x * 3.3 - q.y * 2.7 - t * 0.6));

	vec3 base = mix(color_a.rgb, color_b.rgb, wave);
	base = mix(base, accent_color.rgb, ribbon * 0.34);

	// Kaleidoscopic Cluck Fever overlay when fever_mix > 0
	if (fever_mix > 0.01) {
		vec3 disco = vec3(
			0.42 + 0.36 * sin(q.x * 3.5 + t * 2.0),
			0.26 + 0.32 * sin(q.y * 3.5 + t * 2.0 + 2.1),
			0.48 + 0.36 * sin((q.x + q.y) * 2.8 + t * 2.0 + 4.2)
		);
		base = mix(base, disco, fever_mix * 0.68);
	}

	// Soft studio tabletop vignette so the central walnut diorama pops cleanly
	float dist = length((UV - vec2(0.5)) * vec2(1.15, 1.05));
	float vig = smoothstep(0.95, 0.18, dist);
	base *= mix(0.52, 1.08, vig);

	// Subtle CRT/linen micro-grain for tactile warmth
	float scan = 0.985 + 0.015 * sin(UV.y * 420.0);
	ALBEDO = base * scan;
}
