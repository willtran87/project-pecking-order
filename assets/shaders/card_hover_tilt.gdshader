shader_type canvas_item;
render_mode blend_mix;

uniform vec4 paper_glint : source_color = vec4(1.0, 0.97, 0.86, 0.22);
uniform float hovered : hint_range(0.0, 1.0) = 0.0;
uniform float mouse_norm_x : hint_range(-1.0, 1.0) = 0.0;

void fragment() {
	if (hovered <= 0.01) {
		COLOR = vec4(0.0);
	} else {
		float band = smoothstep(0.45, 0.0, abs((UV.x - 0.5 - mouse_norm_x * 0.28) + (UV.y - 0.5) * 0.45));
		float rim = smoothstep(0.12, 0.0, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
		float a = (band * 0.75 + rim * 0.45) * paper_glint.a * hovered;
		COLOR = vec4(paper_glint.rgb, a);
	}
}
