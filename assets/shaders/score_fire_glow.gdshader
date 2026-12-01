shader_type canvas_item;
render_mode blend_add;

uniform vec4 flame_core : source_color = vec4(1.0, 0.90, 0.42, 0.85);
uniform vec4 flame_outer : source_color = vec4(1.0, 0.34, 0.18, 0.75);
uniform float intensity : hint_range(0.0, 1.5) = 0.0;
uniform float speed : hint_range(0.0, 6.0) = 2.8;

void fragment() {
	if (intensity <= 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = UV;
		float t = TIME * speed;
		float n1 = sin(uv.x * 18.0 + t * 2.1) * 0.5 + 0.5;
		float n2 = cos(uv.x * 31.0 - t * 3.4 + uv.y * 9.0) * 0.5 + 0.5;
		float tongues = mix(n1, n2, 0.48);

		// Rise strongest from bottom and outer edges of the score box
		float edge_x = min(uv.x, 1.0 - uv.x);
		float edge_y = min(uv.y, 1.0 - uv.y);
		float rim = 1.0 - smoothstep(0.0, 0.28, min(edge_x * 1.4, edge_y));
		float upward = smoothstep(1.0, 0.0, uv.y * (1.25 - tongues * 0.55));
		float mask = clamp((rim * 0.85 + upward * 0.45) * (0.65 + 0.55 * tongues) * intensity, 0.0, 1.0);

		vec3 col = mix(flame_outer.rgb, flame_core.rgb, smoothstep(0.35, 0.85, mask));
		COLOR = vec4(col * mask, mask * 0.72);
	}
}
