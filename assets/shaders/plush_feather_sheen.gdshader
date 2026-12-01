shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 sheen_color : source_color = vec4(1.0, 0.90, 0.70, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.65;
uniform float rim_strength : hint_range(0.0, 0.6) = 0.17;
uniform float crown_strength : hint_range(0.0, 0.4) = 0.048;

varying vec3 v_world_normal;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float upper_mask = smoothstep(-0.18, 0.62, v_world_normal.y);
	float crown = smoothstep(0.38, 0.98, v_world_normal.y) * crown_strength;
	float glow = fresnel * upper_mask * rim_strength + crown;
	ALBEDO = sheen_color.rgb;
	ALPHA = clamp(glow, 0.0, 0.45);
}
