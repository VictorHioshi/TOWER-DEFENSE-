shader_type canvas_item;
render_mode unshaded;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
varying vec4 sprite_tint;

void vertex() {
	// Save CanvasItem/vertex modulation separately from the texture.
	sprite_tint = COLOR;
}

void fragment() {
	vec4 sprite = texture(TEXTURE, UV);
	vec3 flash = mix(sprite.rgb * sprite_tint.rgb, vec3(1.0), clamp(flash_amount, 0.0, 1.0));
	COLOR = vec4(flash, sprite.a * sprite_tint.a);
}
