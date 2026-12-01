shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform vec4 shadow_color : source_color = vec4(0.07, 0.055, 0.045, 0.36);
uniform vec2 box_roundness = vec2(0.0, 0.0);
uniform float softness : hint_range(0.08, 1.0) = 0.76;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dist = length(p);
	if (box_roundness.x > 0.01 || box_roundness.y > 0.01) {
		vec2 b = clamp(box_roundness, vec2(0.0), vec2(0.88));
		vec2 q = abs(p) - b;
		float corner_r = max(0.08, 1.0 - max(b.x, b.y));
		dist = (length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0)) / corner_r + (1.0 - corner_r);
	}
	float mask = 1.0 - smoothstep(1.0 - softness, 1.0, dist);
	mask = mask * (0.65 + 0.35 * mask);
	ALBEDO = shadow_color.rgb;
	ALPHA = clamp(shadow_color.a * mask, 0.0, 0.85);
}
