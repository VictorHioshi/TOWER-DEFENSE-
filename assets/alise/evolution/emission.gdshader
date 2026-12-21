shader_type canvas_item;
render_mode unshaded, blend_add;
void fragment() {
	// Bounded additive emission; no viewport sampling, HDR buffer or extra pass.
	vec4 c = COLOR;
	COLOR = vec4(min(c.rgb * 1.10, vec3(1.0)), c.a);
}
