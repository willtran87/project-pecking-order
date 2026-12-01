shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 light_color : source_color = vec4(1.0, 0.88, 0.64, 0.14);
uniform float slat_count : hint_range(0.0, 16.0) = 0.0;
uniform float edge_softness : hint_range(0.05, 0.5) = 0.26;
uniform float length_falloff : hint_range(0.3, 3.0) = 1.35;

void fragment() {
	float x_fade = smoothstep(0.0, edge_softness, UV.x) * smoothstep(1.0, 1.0 - edge_softness, UV.x);
	float y_fade = pow(clamp(1.0 - UV.y, 0.0, 1.0), length_falloff) * smoothstep(0.0, 0.10, UV.y);
	float blind_mask = 1.0;
	if (slat_count > 0.5) {
		float wave = sin(UV.y * slat_count * 6.2831853);
		blind_mask = mix(0.32, 1.0, smoothstep(-0.25, 0.45, wave));
		y_fade = smoothstep(0.0, 0.16, UV.y) * smoothstep(1.0, 0.12, UV.y);
	}
	float alpha = light_color.a * x_fade * y_fade * blind_mask;
	ALBEDO = light_color.rgb;
	ALPHA = clamp(alpha, 0.0, 0.45);
}
