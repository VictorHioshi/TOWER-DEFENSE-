shader_type canvas_item;
render_mode unshaded;

// One colour pass over the existing artwork. No extra taps, alpha, outline,
// white halo or changes to atlas sizing. A restrained lift reveals the
// engraving on the armour against dark stone without washing out the hair.
void fragment() {
	vec3 art = COLOR.rgb;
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
