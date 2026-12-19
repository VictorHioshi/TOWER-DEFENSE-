shader_type canvas_item;
render_mode unshaded;

// Works on the existing moving/aiming cels, without tinting her face or armor.
varying vec2 body_pixel;
void vertex() {
	body_pixel = VERTEX;
}
void fragment() {
	vec3 source = COLOR.rgb;
	float luma = dot(source, vec3(0.22, 0.71, 0.07));
	float t = TIME * 9.0;
	float tail = smoothstep(8.0, 34.0, -body_pixel.x);
	float lower_hair = smoothstep(-48.0, -14.0, body_pixel.y)
		* (1.0 - smoothstep(8.0, 19.0, body_pixel.y));
	float silver = smoothstep(-0.04, 0.12, source.b - source.r + 0.12)
		* smoothstep(0.26, 0.72, luma);
	float strands = 0.89 + 0.11 * sin(t + body_pixel.x * 0.27 - body_pixel.y * 0.33);
	float hair = tail * lower_hair * silver * strands;
	vec3 ember = mix(vec3(0.76, 0.11, 0.15), vec3(1.0, 0.56, 0.23), smoothstep(0.35, 0.87, luma));
	float hem = smoothstep(-4.0, 28.0, body_pixel.y) * tail
		* smoothstep(0.08, 0.30, source.r-source.g) * strands;
	vec3 hot_hem = mix(source, vec3(0.98, 0.39, 0.13) * (0.55 + luma*0.45), hem*0.62);
	COLOR.rgb = mix(hot_hem, ember, hair * 0.94);
}
