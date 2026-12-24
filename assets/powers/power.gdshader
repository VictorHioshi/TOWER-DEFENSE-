shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// One material for every power of Alise. Heat decides colour; hot parts add
// light, cold parts cover the background, so fire has body on bright skies.
uniform sampler2D grain : repeat_enable, filter_linear;
uniform int form = 0;
uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform float gain = 1.0;
uniform vec3 cold = vec3(0.34, 0.03, 0.03);
uniform vec3 mid = vec3(0.95, 0.20, 0.05);
uniform vec3 warm = vec3(1.0, 0.62, 0.18);
uniform vec3 hot = vec3(1.0, 0.95, 0.80);

// Falling ramp. smoothstep with swapped edges is undefined on some phones.
float fall(float hi, float lo, float x) { return 1.0 - smoothstep(lo, hi, x); }
vec4 burn(float heat) {
	heat = clamp(heat * gain, 0.0, 1.25);
	// Most of a flame is red and orange; white is kept for the very heart.
	vec3 ink = mix(cold, mid, smoothstep(0.05, 0.38, heat));
	ink = mix(ink, warm, smoothstep(0.38, 0.84, heat));
	ink = mix(ink, mix(warm, hot, 0.62), smoothstep(0.84, 1.08, heat));
	ink = mix(ink, hot, smoothstep(1.08, 1.25, heat));
	float body = smoothstep(0.02, 0.34, heat);
	return vec4(ink * body, body * mix(0.80, 0.62, smoothstep(0.5, 1.2, heat)));
}
float line(float d, float w) { return 1.0 - smoothstep(0.0, w, abs(d)); }
float ngon(vec2 p, float sides, float turn) {
	float a = atan(p.y, p.x) + turn;
	float s = TAU / sides;
	return cos(floor(0.5 + a / s) * s - a) * length(p);
}

// --- Painted fire. The picture is brush work; the shader only makes it live:
// it advances along its own strokes in two crossed phases, bends with the
// grain and is eaten from its dark paint inward when it goes out.
uniform sampler2D art : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 extent = vec2(100.0, 100.0);
uniform vec3 tint = vec3(1.0);
vec4 brush(vec2 q) {
	vec4 c = texture(art, clamp(q, 0.0, 1.0));
	vec2 rim = smoothstep(vec2(0.0), vec2(0.025), q) * smoothstep(vec2(0.0), vec2(0.025), 1.0 - q);
	return vec4(c.rgb * c.a, c.a) * rim.x * rim.y;
}
vec4 flow(vec2 uv, vec2 speed, float rate, float bend, float t) {
	vec2 w = texture(grain, uv * vec2(0.55, 0.40) + vec2(seed, t * 0.55)).rg - 0.5;
	vec2 q = uv + w * bend;
	float a1 = fract(t * rate + seed);
	float a2 = fract(a1 + 0.5);
	float k = abs(2.0 * a1 - 1.0);
	return mix(brush(q - speed * (a1 - 0.5) / rate), brush(q - speed * (a2 - 0.5) / rate), k);
}
vec4 eaten(vec4 c, vec2 uv, float bite, float t) {
	if (bite <= 0.0) { return c; }
	float n = texture(grain, uv * vec2(0.9, 0.7) + vec2(seed * 1.7, t * 0.35)).r;
	float life = dot(c.rgb, vec3(0.30, 0.45, 0.05)) + n * 0.62;
	float th = bite * 1.32;
	float keep = smoothstep(th - 0.05, th + 0.06, life);
	// A burning edge runs just ahead of the hole.
	c.rgb += vec3(0.9, 0.32, 0.06) * c.a * keep * (1.0 - smoothstep(th + 0.04, th + 0.20, life));
	return c * keep;
}
vec4 shine(vec4 c) {
	// Bright paint adds light on top of the scene; dark paint covers it.
	float lit = smoothstep(0.45, 1.0, c.g / max(0.02, c.a));
	return vec4(c.rgb * tint * (1.0 + 0.16 * lit), c.a * mix(0.94, 0.66, lit)) * clamp(gain, 0.0, 1.1);
}
vec4 stream(vec2 px, float girth, float t) {
	float n = texture(grain, px * vec2(0.0016, 0.004) + vec2(-t * 1.6, seed)).r - 0.5;
	float v = 0.5 + px.y / girth;
	float span = girth * 2.0;
	vec4 c1 = texture(art, vec2(px.x / span - t * 2.9 + seed, clamp(v + n * 0.16, 0.0, 1.0)));
	vec4 c2 = texture(art, vec2(px.x / (span * 1.45) - t * 2.1 + 0.37, clamp(1.0 - v + n * 0.20, 0.0, 1.0)));
	c1.rgb *= c1.a; c2.rgb *= c2.a;
	return c1 + c2 * (1.0 - c1.a);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float up = 1.0 - UV.y;
	float r = length(p);
	float a = atan(p.y, p.x);
	float heat = 0.0;
	// Drawn fire holds each pose for a moment, like hand animation.
	float t = floor(clock * 24.0) / 24.0;
	if (form == 9 || form == 10) { // painted tornado / bonfire
		float rise = smoothstep(0.0, 0.16, age);
		float die = smoothstep(0.50, 1.0, age);
		vec2 q = vec2(UV.x, 1.0 - up / max(0.08, mix(0.30, 1.0, rise)));
		q.x = 0.5 + (UV.x - 0.5) / mix(0.62, 1.0, rise) + sin(up * 7.0 - t * 9.0) * 0.022 * up;
		// A tall bonfire closes into a point instead of filling its plate.
		if (form == 10) {
			float slim = clamp(extent.y / extent.x - 0.7, 0.0, 1.0);
			q.x = 0.5 + (q.x - 0.5) * (1.0 + slim * (1.5 * up * up + 0.35 * fall(0.22, 0.0, up)));
		}
		vec4 c = flow(q, vec2(0.0, form == 9 ? -0.48 : -0.62), 2.1, 0.050, t);
		COLOR = shine(eaten(c, UV, die, t));
	} else if (form == 11) { // painted explosion
		float grow = 0.50 + 0.50 * sqrt(clamp(age * 2.2, 0.0, 1.0));
		float c0 = cos(seed * TAU); float s0 = sin(seed * TAU);
		vec2 o = mat2(vec2(c0, s0), vec2(-s0, c0)) * p / (grow * 0.80);
		vec4 c = flow(o * 0.5 + 0.5, o * 0.42, 1.9, 0.045, t);
		c = eaten(c, UV, smoothstep(0.16, 0.95, age), t);
		// Thrown shards: long, sharp and gone before the cloud.
		float cell = (a / TAU + seed) * 13.0;
		float id = mod(floor(cell), 13.0);
		float k1 = fract(sin(id * 12.9898 + seed * 40.0) * 43758.5);
		float far = (0.40 + 0.60 * k1) * (1.0 - pow(1.0 - min(1.0, age * 2.6), 3.0));
		float near = far * smoothstep(0.05, 0.55, age);
		float along = clamp((r - near) / max(0.01, far - near), 0.0, 1.0);
		float thick = (0.014 + 0.026 * k1) * (1.0 - smoothstep(0.30, 0.60, age)) * smoothstep(0.0, 0.75, along) * (1.0 - smoothstep(0.75, 1.0, along));
		float across = abs(fract(cell) - 0.5 + (k1 - 0.5) * 0.75) * TAU / 13.0 * r;
		float shard = (1.0 - smoothstep(thick * 0.6, thick + 0.006, across)) * step(near, r) * step(r, far) * step(0.002, thick);
		vec3 ink = mix(vec3(1.0, 0.40, 0.08), vec3(1.0, 0.94, 0.72), 1.0 - smoothstep(0.0, max(0.001, thick * 0.7), across));
		c = mix(c, vec4(ink, 1.0), shard);
		float flash = (1.0 - smoothstep(0.0, 0.20, age)) * (1.0 - smoothstep(0.10, 0.62, r));
		c = mix(c, vec4(1.0, 0.97, 0.84, 1.0), flash);
		COLOR = shine(c) * (1.0 - smoothstep(0.97, 1.0, r));
	} else if (form == 12) { // painted jet
		vec2 px = vec2(UV.x, UV.y - 0.5) * extent;
		float open = smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.60, 1.0, age) * 0.75);
		float mouth = smoothstep(-6.0, extent.y * 1.10, px.x);
		float run = texture(grain, vec2(px.x / extent.y * 0.16 - t * 1.5, seed)).r - 0.5;
		float n = run * 0.9;
		// Both ends taper: a jet has a mouth and a tip, never a cut.
		float tip = smoothstep(0.0, min(extent.y * 1.3, extent.x * 0.35), extent.x - px.x);
		float girth = extent.y * (0.86 + n * 0.45) * sqrt(mouth * tip) * open + 0.5;
		vec4 c = stream(px, girth, t) * fall(0.51, 0.40, abs(px.y) / girth);
		c = eaten(c, vec2(px.x / extent.y, UV.y), smoothstep(0.52, 1.0, age), t);
		float core = extent.y * 0.072 * open * min(1.0, mouth * 3.0) * min(1.0, tip * 1.6) * (1.0 + n * 1.2);
		float d = abs(px.y + n * extent.y * 0.05);
		c = mix(c, vec4(1.0, 0.66, 0.16, 1.0), fall(core * 2.1 + 1.0, core * 1.3, d) * fall(0.95, 0.6, age));
		c = mix(c, vec4(1.0, 0.97, 0.80, 1.0), fall(core * 1.25 + 1.0, core * 0.75, d) * fall(0.95, 0.6, age));
		COLOR = shine(c) * smoothstep(0.0, 0.03, UV.x) * (1.0 - smoothstep(0.95, 1.0, UV.x));
	} else if (form == 13 || form == 14) { // painted comet: falling / bullet
		float run = form == 14 ? floor(TIME * 24.0) / 24.0 : t;
		vec2 q = form == 14 ? vec2(1.0 - UV.x, UV.y) : vec2(1.0 - UV.y, UV.x);
		COLOR = shine(flow(q, vec2(0.75, 0.0), 3.1, 0.050 * smoothstep(0.0, 0.5, q.x), run)) ;
	} else if (form == 15) { // painted burning floor
		float on = smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.84, 1.0, age));
		vec4 c = flow(vec2(UV.x, 1.0 - up / max(0.1, on)), vec2(0.10, -0.55), 2.2, 0.060, t);
		COLOR = shine(eaten(c, UV, smoothstep(0.80, 1.0, age), t));
	} else if (form == 16) { // painted floor mark: circle, cracks
		vec2 o = p / mix(0.72, 1.0, smoothstep(0.0, 0.16, age));
		float show = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.70, 1.0, age));
		float wave = 0.80 + 0.30 * sin(length(o) * 9.0 - clock * 11.0);
		vec4 c = brush(o * 0.5 + 0.5);
		COLOR = vec4(c.rgb * wave * 1.15, c.a * 0.72) * show * gain;
	} else if (form == 17) { // painted slash: the jet bent around her
		float head = age * 1.35 * TAU + seed;
		float tail = fract((head - a) / TAU);
		float width = 0.34 * pow(max(0.0, 1.0 - tail * 1.40), 0.70);
		float edge = 0.95 - 0.05 * tail;
		float inner = (r - (edge - width)) / max(0.001, width);
		vec4 c = textureLod(art, vec2(-tail * 1.6 + seed, clamp(inner, 0.02, 0.98)), 0.0);
		c = vec4(c.rgb * c.a, c.a);
		float rim = smoothstep(0.62, 0.90, inner) * (1.0 - smoothstep(0.0, 0.42, tail));
		c = mix(c, vec4(1.0, 0.95, 0.76, 1.0), rim);
		c *= step(0.0, inner) * (1.0 - smoothstep(0.97, 1.03, inner)) * smoothstep(0.0, 0.025, tail);
		COLOR = shine(c * (1.0 - smoothstep(0.50, 1.0, age)));
	} else if (form == 18) { // painted smoke, drifting up behind the fire
		float n = texture(grain, UV * 0.55 + vec2(seed, clock * 0.16)).r;
		float m = texture(grain, UV * 1.25 + vec2(-seed, clock * 0.24)).g;
		float b = 0.98 - r * (1.25 - 0.35 * age) + (n - 0.5) * 1.5 + (m - 0.5) * 0.5;
		float body = smoothstep(0.22, 0.36, b) * (1.0 - smoothstep(0.30, 1.0, age)) * smoothstep(0.0, 0.10, age) * 0.72;
		float lit = smoothstep(0.30, 1.0, b - p.y * 0.40);
		vec3 ink = mix(vec3(0.13, 0.08, 0.11), vec3(0.40, 0.30, 0.30), lit) + vec3(0.55, 0.18, 0.03) * lit * (1.0 - smoothstep(0.0, 0.40, age));
		COLOR = vec4(ink, 1.0) * body * (1.0 - smoothstep(0.90, 1.0, r)) * gain;
	} else {
	if (form == 0) { // eruption
		float n = texture(grain, vec2(UV.x * 0.9 + seed, UV.y * 0.55 + clock * 1.5)).r;
		float m = texture(grain, vec2(UV.x * 1.9 - seed, UV.y * 0.9 + clock * 2.4)).g;
		float rise = smoothstep(0.0, 0.16, age);
		float wide = mix(0.86, 0.34, pow(up, 0.7)) * mix(0.45, 1.0, rise) * (1.0 - 0.45 * smoothstep(0.55, 1.0, age));
		float sway = (n - 0.5) * 0.65 * up;
		heat = 1.28 - abs(p.x + sway) / wide * 1.05;
		heat += (n - 0.5) * 1.15 + (m - 0.5) * 0.45;
		heat -= pow(up / max(0.05, rise), 2.2) * 1.05;
		heat -= smoothstep(0.42, 1.0, age) * 1.7;
		// Round, dissolving root: no visible plate edge at the feet.
		heat -= fall(0.16, 0.0, up) * (0.35 + 1.3 * p.x * p.x);
		heat -= pow(smoothstep(0.30, 1.0, abs(p.x) + (n - 0.5) * 0.35), 1.4) * 2.1;
		heat *= smoothstep(0.0, 0.05, up) * (1.0 - smoothstep(0.86, 1.0, abs(p.x)));
	} else if (form == 1) { // explosion
		float grow = sqrt(clamp(age * 1.7, 0.0, 1.0));
		float n = texture(grain, vec2(a / TAU * 3.0 + seed, r * 0.55 - age * 0.9)).r;
		vec2 puff = p * (0.62 - 0.20 * age) + seed * 3.7;
		float m = texture(grain, puff + texture(grain, puff * 0.6 + age * 0.15).rg * 0.16).r;
		heat = (grow * 0.72 - r) * 2.0 + (n - 0.45) * 0.9 + (m - 0.45) * 2.1 + 0.42;
		// It breaks up from the heart outward instead of fading as a disc.
		heat -= smoothstep(0.10, 0.90, age) * (1.75 - r * 0.7);
		float wave = r + (n - 0.5) * 0.16 - grow * 0.90;
		heat = max(heat, line(wave, 0.030 + 0.05 * (1.0 - age)) * pow(1.0 - age, 1.6) * (0.35 + n) * 1.05);
		float ray = pow(texture(grain, vec2(a / TAU * 5.0 + seed, 0.31)).b, 5.0) * 5.0;
		heat = max(heat, ray * (1.0 - smoothstep(0.0, 0.42, age)) * (1.0 - r));
		heat *= 1.0 - smoothstep(0.88, 1.0, r);
	} else if (form == 2) { // sweeping blade
		float head = age * 1.35 * TAU + seed;
		float tail = fract((head - a) / TAU);
		float open = 1.0 - smoothstep(0.45, 1.0, age);
		float n = texture(grain, vec2(tail * 1.3 - clock, r * 2.6 + seed)).r;
		float width = 0.27 * pow(max(0.0, 1.0 - tail * 1.45), 0.75);
		float edge = 0.90 - 0.05 * tail;
		float inner = (r - (edge - width)) / max(0.001, width);
		heat = smoothstep(0.0, 0.92, inner) * (1.0 - smoothstep(edge, edge + 0.045, r));
		heat *= (1.22 - tail * 1.4) + (n - 0.5) * 1.5 * (0.35 + tail);
		heat *= open * smoothstep(0.0, 0.03, tail) * step(r, 0.99);
	} else if (form == 3) { // beam
		float n = texture(grain, vec2(UV.x * 1.5 - clock * 3.4, UV.y * 0.55 + seed)).r;
		float m = texture(grain, vec2(UV.x * 4.0 - clock * 6.0, UV.y * 1.2)).g;
		float open = smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.45, 1.0, age));
		float wide = (0.74 + (n - 0.5) * 0.45) * open * smoothstep(-0.02, 0.10, UV.x);
		heat = 1.36 - pow(abs(p.y) / max(0.001, wide), 0.80) * 1.34 + (m - 0.5) * 0.60 + (n - 0.5) * 0.30;
		heat *= step(0.02, open) * (1.0 - smoothstep(0.90, 1.0, UV.x));
	} else if (form == 4) { // sigil
		float spin = clock * 0.9 + seed;
		float w = 0.022;
		float l = line(r - 0.94, w) + line(r - 0.88, w * 0.6) + line(r - 0.60, w * 0.8) + line(r - 0.22, w);
		l += line(ngon(p, 3.0, spin) - 0.30, w) * step(r, 0.61);
		l += line(ngon(p, 3.0, spin + PI / 3.0) - 0.30, w) * step(r, 0.61);
		l += line(ngon(p, 4.0, -spin * 0.7) - 0.62, w) * step(r, 0.88) * step(0.60, r);
		float cell = fract((a - spin * 0.6) / TAU * 26.0);
		float id = floor((a - spin * 0.6) / TAU * 26.0);
		// Each cell holds one rune: a stem, a tilted arm and sometimes a dot.
		vec2 g = vec2(cell * 2.0 - 1.0, (r - 0.745) / 0.075);
		float k1 = fract(sin(id * 12.9898) * 43758.5);
		float k2 = fract(sin(id * 78.233) * 12543.1);
		float inside = step(abs(g.y), 1.0) * step(abs(g.x), 0.62);
		float rune = line(g.x - (k1 - 0.5) * 0.7, 0.20);
		rune += line(g.y - g.x * (k2 * 2.6 - 1.3) - (k1 - 0.5), 0.24);
		rune += step(0.55, k2) * line(length(g - vec2(0.25, k1 - 0.5)) - 0.34, 0.20);
		l += min(rune, 1.0) * inside * 0.80;
		float reveal = smoothstep(0.0, 0.16, age) * (1.0 - smoothstep(0.72, 1.0, age));
		heat = l * 0.82 * reveal + (1.0 - smoothstep(0.0, 1.0, r)) * 0.20 * reveal;
		heat *= 1.0 - smoothstep(0.97, 1.0, r);
	} else if (form == 5) { // falling star: nose at the bottom
		vec2 q = vec2(p.x, UV.y);
		float n = texture(grain, vec2(UV.x * 0.8 + seed, UV.y * 0.6 + clock * 2.6)).r;
		float m = texture(grain, vec2(UV.x * 2.0, UV.y * 1.2 + clock * 3.8)).g;
		float wide = 0.62 * smoothstep(0.0, 0.80, UV.y);
		float trail = 1.15 - abs(q.x + (n - 0.5) * 0.7 * up) / max(0.01, wide) + (n - 0.5) * 1.1 + (m - 0.5) * 0.5;
		trail *= smoothstep(0.0, 0.45, UV.y) * (1.0 - smoothstep(0.84, 0.97, UV.y));
		float head = 1.55 - length(vec2(p.x * 0.5, (UV.y - 0.83) * 1.05)) * 6.2;
		heat = max(trail, head);
	} else if (form == 6) { // guard dome
		float on = smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.93, 1.0, age));
		vec2 q = p * (1.0 + 0.45 * r * r) * 4.2 + vec2(clock * 0.22, -clock * 0.16);
		vec2 s = vec2(1.0, 1.7320508);
		vec2 h1 = mod(q, s) - s * 0.5;
		vec2 h2 = mod(q - s * 0.5, s) - s * 0.5;
		vec2 h = abs(dot(h1, h1) < dot(h2, h2) ? h1 : h2);
		float web = smoothstep(0.40, 0.50, max(h.x, dot(h, vec2(0.5, 0.8660254))));
		float n = texture(grain, vec2(a / TAU * 2.0 + clock * 0.35, r * 0.8 - clock * 0.4)).r;
		float rim = smoothstep(0.62, 0.95, r) * (1.0 - smoothstep(0.955, 1.0, r));
		float glint = pow(max(0.0, 1.0 - length(p - vec2(-0.38, -0.52)) * 1.9), 2.0);
		rim *= smoothstep(0.74, 0.95, r);
		heat = rim * (0.45 + n * 0.75) + web * (0.10 + 0.42 * smoothstep(0.35, 0.95, r)) * (0.4 + n) + glint * 0.40;
		heat *= on * step(r, 1.0);
	} else if (form == 8) { // bullet: nose at the right
		float run = TIME * 5.0 + seed;
		float n = texture(grain, vec2(UV.x * 1.1 + run, UV.y * 0.5 + seed)).r;
		float m = texture(grain, vec2(UV.x * 2.6 + run * 1.7, UV.y * 0.9)).g;
		float body = pow(UV.x, 0.8);
		float wide = 0.80 * body * (1.0 - smoothstep(0.86, 0.985, UV.x));
		heat = 1.20 - abs(p.y + (n - 0.5) * 0.9 * (1.0 - UV.x)) / max(0.02, wide) + (n - 0.5) * 0.9 * (1.2 - UV.x) + (m - 0.5) * 0.35;
		heat *= smoothstep(0.0, 0.30, UV.x);
		float nose = 1.75 - length(vec2((UV.x - 0.86) * 7.0, p.y * 1.7)) * 1.5;
		heat = max(heat, nose);
	} else { // burning ground
		float n = texture(grain, vec2(UV.x * 1.7 + seed, UV.y * 0.42 + clock * 1.25)).r;
		float m = texture(grain, vec2(UV.x * 3.6 - seed, UV.y * 0.8 + clock * 2.1)).g;
		float on = smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.80, 1.0, age));
		float tall = (0.42 + 0.58 * n) * (1.0 - pow(abs(p.x), 3.0)) * on;
		heat = 1.10 - up / max(0.02, tall) + (m - 0.5) * 0.75;
		heat *= smoothstep(0.0, 0.06, up);
	}
	COLOR = burn(heat);
	}
}
