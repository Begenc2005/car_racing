// cars mirrored in a wet road: a picture of the cars taken from below the road (road_mirror.gd), smeared upright the way rough wet asphalt does it
global uniform sampler2D mir_tex : filter_linear, repeat_disable;
global uniform vec4 mir_p;    // plane of the road, zero = off
global uniform float mir_h;   // height of the eye above it
vec4 car_mirror(vec3 wp, vec2 suv, vec2 tilt, float sp, vec2 fc) {
	if (dot(mir_p.xyz, mir_p.xyz) < 0.5) return vec4(0.0);
	float k = 1.0 - smoothstep(0.25, 0.90, abs(dot(mir_p.xyz, wp) - mir_p.w)); if (k <= 0.0) return vec4(0.0);
	vec2 uv = vec2(suv.x, 1.0 - suv.y) + tilt; float s = sp * clamp(0.75 / mir_h, 0.12, 1.5); float r = fract(52.9829189 * fract(dot(fc, vec2(0.06711056, 0.00583715))) + floor(TIME * 60.0) * 0.618034); vec4 a = vec4(0.0); float ws = 0.0;
	for (int i = 0; i < 5; i++) { float o = (float(i) + r - 2.5) * 0.4; float w = 1.0 - 0.75 * o * o; a += min(textureLod(mir_tex, uv + vec2((fract(r * 7.31 + float(i) * 0.618) - 0.5) * s * 0.30, o * s), 0.0), vec4(9.0, 9.0, 9.0, 1.0)) * w; ws += w; }
	a /= ws; if (sp > 0.02) for (int i = 0; i < 4; i++) { float o = (float(i) + r) * 1.15 + 1.0; vec3 q = min(textureLod(mir_tex, uv + vec2(0.0, (i % 2 == 0 ? o : -o) * s), 0.0).rgb, vec3(12.0)); a.rgb += max(q - 0.8, vec3(0.0)) * 0.085 / (0.5 + 0.35 * o); }   // bright lamps drag long tails over the rough film
	return a * k;
}
