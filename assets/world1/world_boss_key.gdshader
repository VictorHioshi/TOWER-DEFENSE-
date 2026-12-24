shader_type canvas_item;
render_mode unshaded;

// The shared tessellated skin deforms both source art and its matching matte.
uniform sampler2D silhouette : filter_linear_mipmap, repeat_disable;
uniform vec3 backdrop = vec3(0.424, 0.514, 0.573);
uniform bool is_gryphon = false;
// grounded skin: front step, rear step, weapon hook, off-hand brace
uniform vec4 grounded_pose;
// flying skin: left flap, right flap, talon pitch, tail rudder
uniform vec4 flight_pose;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
varying vec4 paint;

vec2 pivot(vec2 point, vec2 joint, float radians) {
	vec2 d = point-joint;
	float c = cos(radians);
	float s = sin(radians);
	return joint + vec2(c*d.x-s*d.y,s*d.x+c*d.y);
}

void vertex() {
	paint = COLOR;
	vec2 p = UV;
	vec2 shift = vec2(0.0);
	if (is_gryphon) {
		float feathers = 1.0-smoothstep(0.39,0.55,p.y);
		float left = feathers*(1.0-smoothstep(0.36,0.50,p.x));
		float right = feathers*smoothstep(0.45,0.60,p.x);
		shift += (pivot(p,vec2(0.36,0.465),flight_pose.x)-p)*left;
		shift += (pivot(p,vec2(0.51,0.51),flight_pose.y)-p)*right;
		float talons = smoothstep(0.55,0.70,p.y)*(1.0-smoothstep(0.45,0.58,p.x));
		shift += (pivot(p,vec2(0.37,0.58),flight_pose.z)-p)*talons;
		float tail = smoothstep(0.69,0.90,p.x)*smoothstep(0.56,0.71,p.y);
		shift += (pivot(p,vec2(0.64,0.60),flight_pose.w)-p)*tail;
	} else {
		float lower = smoothstep(0.53,0.73,p.y);
		float split = smoothstep(0.51,0.62,p.x);
		float front = lower*(1.0-split)*smoothstep(0.32,0.41,p.x);
		float rear = lower*split;
		shift += (pivot(p,vec2(0.53,0.55),grounded_pose.x)-p)*front;
		shift += (pivot(p,vec2(0.61,0.55),grounded_pose.y)-p)*rear;
		shift.y -= (front * max(0.0,grounded_pose.x)+rear * max(0.0,-grounded_pose.y))*0.07;
		float weapon = (1.0-smoothstep(0.38,0.53,p.x))*smoothstep(0.33,0.50,p.y);
		shift += (pivot(p,vec2(0.468,0.432),grounded_pose.z)-p)*weapon;
		float offhand = smoothstep(0.67,0.79,p.x)*smoothstep(0.33,0.49,p.y)*(1.0-smoothstep(0.62,0.71,p.y));
		shift += (pivot(p,vec2(0.69,0.38),grounded_pose.w)-p)*offhand;
	}
	VERTEX += shift*1024.0;
}

void fragment() {
	vec2 art_uv = UV;
	vec4 texel = texture(TEXTURE, art_uv, -0.45);
	float key = texture(silhouette, art_uv, -0.45).r;
	vec3 cleaned = clamp((texel.rgb - backdrop * (1.0 - key)) / max(0.12, key), vec3(0.0), vec3(1.0));
	COLOR = vec4(mix(cleaned, vec3(1.0, 0.95, 0.76), flash_amount) * paint.rgb, texel.a * paint.a * key);
}
