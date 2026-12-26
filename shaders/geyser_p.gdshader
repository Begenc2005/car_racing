shader_type particles;
// Water shooting out of a broken hydrant.  CUSTOM.x = age 0..1, y = seed, z = final size (m), w = drops
uniform float pw = 1.0;
float r1(uint s) { s = (s ^ 61u) ^ (s >> 16u); s *= 9u; s = s ^ (s >> 4u); s *= 0x27d4eb2du; s = s ^ (s >> 15u); return float(s) / 4294967295.0; }
void start() {
	uint s = NUMBER * 7919u + RANDOM_SEED * 31u + uint(TIME * 977.0); float a = r1(s) * 6.2832, c = r1(s + 1u), v = mix(7.4, 10.6, r1(s + 2u)) * mix(0.35, 1.0, pw) * (0.93 + 0.07 * sin(TIME * 7.0));
	bool low = r1(s + 3u) < 0.22; VELOCITY = low ? vec3(cos(a) * 2.4, 1.2 + 1.6 * c, sin(a) * 2.4) * pw : vec3(cos(a) * 0.75 * c, v, sin(a) * 0.75 * c);
	TRANSFORM = mat4(1.0); TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + VELOCITY * DELTA * r1(s + 4u); TRANSFORM[0].xyz = VELOCITY; CUSTOM = vec4(0.0, r1(s + 5u), low ? mix(1.0, 2.0, c) : mix(0.9, 2.3, c), 1.0); COLOR = vec4(1.0, 1.0, 1.0, (low ? 0.9 : 1.7) * pw);
}
void process() {
	CUSTOM.x += DELTA / LIFETIME; if (CUSTOM.x > 1.0) { ACTIVE = false; }
	VELOCITY.y -= 9.0 * DELTA; VELOCITY *= exp(-DELTA * 0.35); VELOCITY.xz += vec2(0.5, 0.25) * DELTA; TRANSFORM[0].xyz = VELOCITY;
}
