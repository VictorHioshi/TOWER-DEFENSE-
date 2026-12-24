shader_type canvas_item;
// The painted plaza at the player's own hour: dawn, day, sunset or night.
uniform sampler2D grain : repeat_enable, filter_linear;
uniform float clock = 0.0;
uniform vec3 grade = vec3(1.0);
uniform vec3 lift = vec3(0.0);
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float flare = 0.0;
uniform float dim = 0.0;
float lamp(vec2 uv, vec2 at, float size) {
	vec2 d = (uv - at) * vec2(4.03, 1.0);
	return exp(-dot(d, d) / (size * size));
}
void fragment() {
	vec2 uv = UV;
	// Clouds drift, the far fountain shimmers.
	float sky = 1.0 - smoothstep(0.05, 0.42, uv.y);
	vec3 c = texture(TEXTURE, uv).rgb;
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(lum), night * 0.42) * grade + lift;
	float cloud = texture(grain, uv * vec2(1.4, 0.7) + vec2(clock * 0.006, 0.0)).r;
	c *= 1.0 + (cloud - 0.5) * 0.22 * sky;
	float beat = 0.86 + 0.14 * sin(clock * 9.0) * sin(clock * 5.3 + 1.0);
	float fire = lamp(uv, vec2(0.2368, 0.700), 0.055) + lamp(uv, vec2(0.3872, 0.700), 0.055)
		+ lamp(uv, vec2(0.5767, 0.703), 0.060) + lamp(uv, vec2(0.7813, 0.700), 0.060);
	float halo = lamp(uv, vec2(0.2368, 0.72), 0.26) + lamp(uv, vec2(0.3872, 0.72), 0.26)
		+ lamp(uv, vec2(0.5767, 0.72), 0.28) + lamp(uv, vec2(0.7813, 0.72), 0.28);
	c += vec3(1.0, 0.52, 0.18) * beat * (fire * (0.25 + 0.55 * night + flare) + halo * (0.05 + 0.34 * night + 0.35 * flare));
	// Sun (or moon) behind the great gate, with slow shafts.
	vec2 s = (uv - vec2(0.680, 0.590)) * vec2(4.03, 1.0);
	float r = length(s);
	float a = atan(s.y, s.x);
	float ray = texture(grain, vec2(a * 0.55 + clock * 0.008, 0.2)).r * texture(grain, vec2(a * 0.9 - clock * 0.011, 0.7)).r;
	vec3 sun = mix(vec3(1.0, 0.74, 0.42), vec3(0.42, 0.58, 1.0), night);
	c += sun * (exp(-r * 4.2) * 0.42 + smoothstep(0.18, 0.62, ray) * exp(-r * 1.5) * 0.34) * (0.92 + 0.08 * sin(clock * 0.8));
	c *= 1.0 - dim;
	COLOR = vec4(c, 1.0);
}
