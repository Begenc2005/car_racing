// cars mirrored in a wet road: a picture of the cars taken from below the road (road_mirror.gd), smeared upright the way rough wet asphalt does it
global uniform sampler2D mir_tex : filter_linear, repeat_disable;
global uniform vec4 mir_p;    // plane of the road, zero = off
global uniform float mir_h;   // height of the eye above it
global uniform vec4 mir_c;    // the car being driven: x, z and the way it points; close to its tyres the image is crisp, further out it dissolves
const float PUDDLE = 0.036;   // wet asphalt is never a looking glass: grains and drops spread the picture even where water stands
vec4 car_mirror(vec3 wp, vec2 suv, vec2 tilt, float sp, vec2 fc) {
	if (dot(mir_p.xyz, mir_p.xyz) < 0.5) return vec4(0.0);
	float k = 1.0 - smoothstep(0.25, 0.90, abs(dot(mir_p.xyz, wp) - mir_p.w)); if (k <= 0.0) return vec4(0.0);
	// the further the mirrored thing is from the water, the wider it is spread
	vec2 q0 = wp.xz - mir_c.xy; vec2 e0 = max(abs(vec2(dot(q0, mir_c.zw), dot(q0, vec2(-mir_c.w, mir_c.z)))) - vec2(2.0, 0.80), 0.0); float hard = mix(0.24, 1.0, smoothstep(0.0, 1.7, length(e0)));
	vec2 wob = vec2(sin(dot(wp.xz, vec2(5.1, 8.3)) + sin(wp.x * 3.7) * 1.4), sin(dot(wp.xz, vec2(-7.7, 4.9)) + sin(wp.z * 4.3) * 1.4)) * 0.20;
	float s = max(sp, 0.012) * hard * clamp(0.75 / mir_h, 0.12, 1.5); vec2 uv = vec2(suv.x, 1.0 - suv.y) + tilt + wob * s; float r = fract(52.9829189 * fract(dot(fc, vec2(0.06711056, 0.00583715))) + floor(TIME * 60.0) * 0.618034); vec4 a = vec4(0.0); float ws = 0.0;
	for (int i = 0; i < 9; i++) { float o = (float(i) + r - 4.5) * 0.30; float w = exp(-o * o * 1.5); vec4 t = min(textureLod(mir_tex, uv + vec2((fract(r * 7.31 + float(i) * 0.618034) - 0.5) * s * 0.95, o * s), 0.0), vec4(9.0, 9.0, 9.0, 1.0)); t.rgb /= 1.0 + 0.30 * max(t.r, max(t.g, t.b)); a += t * w; ws += w; }      // averaged in a compressed scale, so single bright lamps do not sparkle
	a /= ws; a.rgb /= max(1.0 - 0.30 * max(a.r, max(a.g, a.b)), 0.12); for (int i = 0; i < 4; i++) { float o = (float(i) + r) * 1.15 + 1.3; vec3 q = min(textureLod(mir_tex, uv + vec2(0.0, (i % 2 == 0 ? o : -o) * s), 0.0).rgb, vec3(5.0)); a.rgb += max(q - 0.8, vec3(0.0)) * 0.085 / (0.5 + 0.35 * o); }   // bright lamps drag long tails over the rough film
	return a * k;
}
