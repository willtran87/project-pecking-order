shader_type canvas_item;
render_mode blend_add;

uniform vec4 foil_tint : source_color = vec4(1.0, 0.86, 0.48, 0.24);
uniform float sweep_speed : hint_range(0.0, 4.0) = 0.85;
uniform float prism_mix : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	float diag = UV.x * 0.82 + UV.y * 0.58;
	float phase = fract(TIME * sweep_speed * 0.32);
	float center = mix(-0.35, 1.65, phase);
	float primary = smoothstep(0.24, 0.0, abs(diag - center));
	float secondary = smoothstep(0.09, 0.0, abs(diag - (center - 0.14))) * 0.65;
	float band = clamp(primary + secondary, 0.0, 1.0);

	vec3 prism = vec3(
		0.55 + 0.45 * sin((diag + TIME * 0.4) * 9.0),
		0.55 + 0.45 * sin((diag + TIME * 0.4) * 9.0 + 2.094),
		0.55 + 0.45 * sin((diag + TIME * 0.4) * 9.0 + 4.188)
	);
	vec3 col = mix(foil_tint.rgb, prism, prism_mix);
	float edge_fade = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x)
		* smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	COLOR = vec4(col * band * edge_fade, band * foil_tint.a * edge_fade);
}
