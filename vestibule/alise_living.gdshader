shader_type canvas_item;
// The painting breathes, turns its head a little and lets the wind in.
uniform sampler2D wind : filter_linear;      // R hair, G cloth, B head
uniform sampler2D face : source_color, filter_linear; // closed eyes, soft smile
uniform vec4 face_box = vec4(0.43004, 0.08381, 0.57437, 0.15048);
uniform float clock = 0.0;
uniform float lids : hint_range(0.0, 1.0) = 0.0;
uniform float smile : hint_range(0.0, 1.0) = 0.0;
uniform vec2 gaze = vec2(0.0);
uniform float gust = 1.0;
uniform vec3 grade = vec3(1.0);
uniform vec3 rim = vec3(1.0, 0.75, 0.45);
uniform float rim_side = 1.0;
uniform float flash = 0.0;
void fragment() {
	vec2 uv = UV;
	vec4 w = texture(wind, uv);
	float breath = sin(clock * 1.55);
	// The torso rises from the belt up; the feet stay planted.
	uv.y += breath * 0.0021 * (1.0 - smoothstep(0.20, 0.46, uv.y));
	float wave = sin(clock * 1.25 - uv.y * 9.0 + uv.x * 4.0) + 0.45 * sin(clock * 2.3 - uv.y * 17.0);
	uv.x += (wave * 0.0105 - 0.004) * w.r * gust;
	uv.y += sin(clock * 1.6 + uv.x * 8.0) * 0.0035 * w.r * gust;
	float sway = sin(clock * 1.05 - uv.y * 6.0 + uv.x * 3.0) + 0.35 * sin(clock * 2.1 + uv.x * 11.0);
	uv.x += sway * 0.0095 * w.g * gust;
	// Head: a small turn about the neck, plus a hint of parallax.
	vec2 neck = vec2(0.50, 0.175);
	float turn = (gaze.x * 0.040 + sin(clock * 0.7) * 0.008) * w.b;
	vec2 d = (uv - neck) * vec2(0.6467, 1.0);
	d = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * d;
	uv = neck + d / vec2(0.6467, 1.0) - vec2(gaze.x * 0.0040, gaze.y * 0.0030) * w.b;
	vec4 c = texture(TEXTURE, uv);
	vec2 f = (uv - face_box.xy) / (face_box.zw - face_box.xy);
	if (f.x > 0.0 && f.x < 1.0 && f.y > 0.0 && f.y < 1.0) {
		vec3 other = texture(face, f).rgb;
		float eyes = (1.0 - smoothstep(0.50, 0.56, f.y)) * lids;
		float mouth = smoothstep(0.50, 0.56, f.y) * smile;
		float soft = smoothstep(0.0, 0.05, f.x) * smoothstep(0.0, 0.05, 1.0 - f.x) * smoothstep(0.0, 0.05, f.y) * smoothstep(0.0, 0.05, 1.0 - f.y);
		c.rgb = mix(c.rgb, other, max(eyes, mouth) * soft);
	}
	// Light from the scene catches one edge of the silhouette.
	float lit = clamp(c.a - texture(TEXTURE, uv + vec2(0.0065 * rim_side, -0.0025)).a, 0.0, 1.0);
	c.rgb = c.rgb * grade + rim * lit * 0.26 + vec3(1.0, 0.55, 0.22) * flash * 0.35;
	COLOR = c;
}
