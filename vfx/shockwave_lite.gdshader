shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float t = clamp(progress, 0.0, 1.0);
	float r = mix(0.035, 0.455, t);
	float d = abs(length(UV - vec2(0.5)) - r);
	float band = 1.0 - smoothstep(0.004, 0.025, d);
	float fade = smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.26, 1.0, t));
	COLOR = vec4(1.0, 0.62, 0.34, band * fade * 0.63);
}
