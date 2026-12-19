shader_type canvas_item;
render_mode unshaded;

// No screen readback or extra pass. Let feet, boss warnings and projectiles
// show through the lower part of the viewport while the portrait runs.
uniform float is_warning = 0.0;
void fragment() {
	float floor_fade = smoothstep(0.54, 0.83, SCREEN_UV.y);
	float lower_opacity = mix(0.42, 0.19, is_warning);
	COLOR.a *= mix(1.0, lower_opacity, floor_fade);
}
