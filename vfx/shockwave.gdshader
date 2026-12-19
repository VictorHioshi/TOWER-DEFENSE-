shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Peak displacement in screen pixels, not in fractions of the ColorRect.
uniform float strength : hint_range(0.0, 12.0) = 7.0;

void fragment() {
	float age = clamp(progress, 0.0, 1.0);
	vec2 center = UV - vec2(0.5);
	float distance_from_center = length(center);
	vec2 direction = center / max(distance_from_center, 0.0001);
	float radius = mix(0.045, 0.435, 1.0 - pow(1.0 - age, 1.25));
	float width = mix(0.052, 0.022, age);
	float signed_distance = distance_from_center - radius;
	float ring = 1.0 - smoothstep(0.0, width, abs(signed_distance));
	float envelope = smoothstep(0.0, 0.095, age) * (1.0 - smoothstep(0.44, 1.0, age));

	// Fade by the crop boundary. Cap the actual sample displacement by the room
	// left in this rect, so even an exact-size local screen copy is safe.
	vec2 local_margin = min(UV, vec2(1.0) - UV);
	float crop_edge = min(local_margin.x, local_margin.y);
	float crop_fade = smoothstep(0.012, 0.060, crop_edge);
	vec2 uv_per_pixel = max(vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y))), vec2(0.000001));
	vec2 room_px = local_margin / uv_per_pixel;
	float max_warp = max(0.0, min(room_px.x, room_px.y) - 1.5);
	float crest = -clamp(signed_distance / (width * 0.55), -1.0, 1.0);
	float offset_px = min(clamp(strength, 0.0, 12.0), max_warp) * ring * envelope * crop_fade * crest;
	vec2 screen_edge = SCREEN_PIXEL_SIZE * 0.5;
	vec2 sample_uv = clamp(SCREEN_UV + direction * offset_px * SCREEN_PIXEL_SIZE, screen_edge, vec2(1.0) - screen_edge);
	vec3 background = texture(screen_texture, sample_uv).rgb;
	float opacity = ring * envelope * crop_fade * 0.42 * step(0.001, strength);
	COLOR = vec4(background, opacity);
}
