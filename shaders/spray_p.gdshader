shader_type particles;
// Water thrown up by the tyres and torn off the underbody.  CUSTOM.x = age 0..1, y = seed, z = final size (m), w = drops
uniform vec3 base_v = vec3(0.0); uniform float pw = 0.0; uniform vec4 pud = vec4(0.0); uniform vec3 whl = vec3(0.8, -1.3, 1.3);   // half track, front and rear axle (z)
float r1(uint s) { s = (s ^ 61u) ^ (s >> 16u); s *= 9u; s = s ^ (s >> 4u); s *= 0x27d4eb2du; s = s ^ (s >> 15u); return float(s) / 4294967295.0; }
void start() {
	uint s = NUMBER * 7919u + RANDOM_SEED * 31u + uint(TIME * 977.0); float k = r1(s), sd = r1(s + 1u) < 0.5 ? -1.0 : 1.0, a = r1(s + 2u), b = r1(s + 3u), c = r1(s + 4u);
	vec3 l; float up, sz;
	float pf = max(pud.x, pud.y), pr = max(pud.z, pud.w), ph = 0.0; float kf = 0.12 + 0.30 * pf;
	if (k < 0.52) { l = vec3(sd * (whl.x + (a - 0.5) * 0.22), 0.06 + 0.22 * b * b, whl.z + 0.18 + 0.30 * c); up = mix(0.7, 3.6, pow(r1(s + 5u), 1.6)); sz = mix(1.6, 3.0, a); }
	else if (k < 0.52 + kf) { l = vec3(sd * (whl.x + 0.10 + a * 0.16), 0.05 + 0.12 * b, whl.y + 0.20 + 0.3 * c); up = mix(0.3, 1.5, r1(s + 5u)); sz = mix(0.7, 1.3, a); }
	else { l = vec3((a - 0.5) * 2.0 * whl.x, 0.08 + 0.25 * b, whl.z + 0.55 + 0.4 * c); up = mix(0.3, 2.2, r1(s + 5u)); sz = mix(2.0, 3.6, b); }
	if (k < 0.52 + kf) { ph = k < 0.52 ? (sd < 0.0 ? pud.z : pud.w) : (sd < 0.0 ? pud.x : pud.y); up *= 1.0 + 0.9 * ph; sz *= 1.0 + 0.5 * ph; }      // sheets of water out of the puddles
	vec3 X = normalize(EMISSION_TRANSFORM[0].xyz), Y = normalize(EMISSION_TRANSFORM[1].xyz);
	VELOCITY = base_v * mix(0.14, 0.46, r1(s + 6u)) + Y * up * (0.35 + 0.65 * pw) + X * ((r1(s + 7u) - 0.5) * 1.5 + sd * (k < 0.52 + kf ? 0.55 : 0.0)) * (0.5 + pw) + X * sd * ph * mix(1.5, 6.5, r1(s + 11u)) * (0.3 + pw);
	TRANSFORM = mat4(1.0); TRANSFORM[3].xyz = (EMISSION_TRANSFORM * vec4(l, 1.0)).xyz - base_v * DELTA * r1(s + 8u); TRANSFORM[0].xyz = VELOCITY; CUSTOM = vec4(0.0, r1(s + 9u), sz, k < 0.52 + kf ? 1.0 : 0.35); COLOR = vec4(1.0, 1.0, 1.0, pw * (1.0 + 1.1 * ph));
}
void process() {
	CUSTOM.x += DELTA / LIFETIME; if (CUSTOM.x > 1.0) { ACTIVE = false; }
	float f = exp(-DELTA * 2.6); vec3 air = base_v * 0.05 * (1.0 - CUSTOM.x); VELOCITY = air + (VELOCITY - air) * f; VELOCITY.y -= 1.8 * DELTA; TRANSFORM[0].xyz = VELOCITY;
}
