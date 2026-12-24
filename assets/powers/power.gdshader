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
uniform vec3 cold = vec3(0.30, 0.01, 0.07);
uniform vec3 mid = vec3(0.95, 0.08, 0.16);
uniform vec3 warm = vec3(1.0, 0.50, 0.14);
uniform vec3 hot = vec3(1.0, 0.95, 0.80);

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

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float up = 1.0 - UV.y;
	float r = length(p);
	float a = atan(p.y, p.x);
	float heat = 0.0;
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
		heat -= smoothstep(0.16, 0.0, up) * (0.35 + 1.3 * p.x * p.x);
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
