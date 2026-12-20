shader_type canvas_item;
render_mode unshaded;

// Only the illustration sprite uses this material. Leave the source JPGs intact.
uniform sampler2D silhouette : filter_linear_mipmap, repeat_disable;
uniform vec3 backdrop = vec3(0.424, 0.514, 0.573);
uniform float wing_flex = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
varying vec4 paint;

void vertex() {
	paint = COLOR;
}

void fragment() {
	// Both art and coverage sample the same bounded feather deformation.
	float wing = smoothstep(0.12, 0.42, abs(UV.x - 0.50)) * (1.0 - smoothstep(0.37, 0.63, UV.y));
	vec2 art_uv = clamp(UV + vec2(0.0, wing_flex * wing), vec2(0.0), vec2(1.0));
	vec4 texel = texture(TEXTURE, art_uv, 0.38);
	float key = texture(silhouette, art_uv).r;
	vec3 cleaned = clamp((texel.rgb - backdrop * (1.0 - key)) / max(0.12, key), vec3(0.0), vec3(1.0));
	COLOR = vec4(mix(cleaned, vec3(1.0, 0.95, 0.76), flash_amount) * paint.rgb, texel.a * paint.a * key);
}
