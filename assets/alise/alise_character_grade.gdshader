shader_type canvas_item;
render_mode unshaded;

// The ordinary grade does not sample any neighbors. Only the Burst hover atlas
// gets a restrained detail pass; the gauntlet and primitive VFX do not.
uniform bool command_detail = false;
void fragment() {
	vec3 art = COLOR.rgb;
	if (command_detail && TEXTURE_PIXEL_SIZE.x < 0.001) {
		vec2 tap = TEXTURE_PIXEL_SIZE * 1.65;
		vec3 mean = (texture(TEXTURE,UV + vec2(tap.x,0.0)).rgb
			+ texture(TEXTURE,UV - vec2(tap.x,0.0)).rgb
			+ texture(TEXTURE,UV + vec2(0.0,tap.y)).rgb
			+ texture(TEXTURE,UV - vec2(0.0,tap.y)).rgb) * 0.25;
		float interior = smoothstep(0.63,0.98,COLOR.a);
		art = clamp(art + clamp(art-mean,vec3(-0.11),vec3(0.11)) * 0.44 * interior, 0.0, 1.0);
		COLOR.a *= mix(0.72,1.0,smoothstep(0.13,0.74,COLOR.a));
		// Isolate the painted far arm across the four hover cels. A sloped,
		// feathered boundary keeps the edge of the red cape continuous.
		vec2 cel = vec2(fract(UV.x * 8.0) * 176.0, UV.y * 168.0);
		float edge = 96.8 + max(0.0,cel.y-76.0)*0.39
			+ max(0.0,cel.y-91.0)*0.32;
		float trim = smoothstep(edge-0.45,edge+0.65,cel.x)
			* smoothstep(67.0,72.0,cel.y) * (1.0-smoothstep(99.0,101.0,cel.y));
		COLOR.a *= 1.0-trim;
	}
	float y = dot(art, vec3(0.2126, 0.7152, 0.0722));
	float shadow = smoothstep(0.045, 0.18, y) * (1.0 - smoothstep(0.33, 0.58, y));
	float gold = smoothstep(0.11, 0.28, art.r - art.b)
		* smoothstep(0.018, 0.10, art.g - art.b) * smoothstep(0.30, 0.62, y);
	float cloth = smoothstep(0.09, 0.30, art.r - art.g)
		* (1.0 - smoothstep(0.005, 0.06, art.g - art.b));
	float silver = smoothstep(0.02, 0.15, art.b - art.g) * smoothstep(0.43, 0.77, y);
	COLOR.rgb = clamp(art + vec3(0.033, 0.022, 0.032)*shadow
		+ vec3(0.046, 0.027, 0.009)*gold
		+ vec3(0.027, -0.008, 0.002)*cloth
		+ vec3(0.009,0.014,0.026)*silver, 0.0, 1.0);
}
