shader_type particles;
// Sparks: thrown along the scrape, slowed by the air, bouncing off the road.  CUSTOM.x = age, y = speed (m/s)
uniform vec3 dir = vec3(0.0, 1.0, 0.0); uniform float spread = 0.5; uniform float vmin = 4.0; uniform float vmax = 16.0; uniform float floor_y = -1000.0; uniform vec3 base_v = vec3(0.0); uniform float bounce = 0.35; uniform float drag = 1.3;
float r1(uint s) { s = (s ^ 61u) ^ (s >> 16u); s *= 9u; s = s ^ (s >> 4u); s *= 0x27d4eb2du; s = s ^ (s >> 15u); return float(s) / 4294967295.0; }
void start() {
	uint s = NUMBER * 7919u + RANDOM_SEED; vec3 rv = vec3(r1(s), r1(s + 1u), r1(s + 2u)) * 2.0 - 1.0; vec3 d = normalize(normalize(dir) + rv * spread); float k = r1(s + 3u);
	VELOCITY = base_v * mix(0.35, 0.95, r1(s + 5u)) + d * mix(vmin, vmax, k * k); vec3 o = EMISSION_TRANSFORM[3].xyz; TRANSFORM = mat4(1.0); TRANSFORM[3].xyz = o + rv * 0.05 - VELOCITY * LIFETIME * 0.02 * r1(s + 4u); CUSTOM = vec4(0.0, length(VELOCITY), r1(s + 6u), 0.55 + 0.45 * r1(s + 7u)); COLOR = vec4(1.0);
}
void process() {
	CUSTOM.x += DELTA / (LIFETIME * CUSTOM.w); if (CUSTOM.x > 1.0) { ACTIVE = false; }
	VELOCITY += vec3(0.0, -9.8, 0.0) * DELTA; VELOCITY *= 1.0 - min(drag * DELTA, 0.9);
	if (TRANSFORM[3].y < floor_y + 0.02 && VELOCITY.y < 0.0) { VELOCITY.y *= -bounce; VELOCITY.xz *= 0.75; }
	float s = length(VELOCITY); CUSTOM.y = s; vec3 y = s > 0.01 ? VELOCITY / s : vec3(0.0, 1.0, 0.0); vec3 x = normalize(cross(y, vec3(0.12, 0.9, 0.31))); TRANSFORM[0].xyz = x; TRANSFORM[1].xyz = y; TRANSFORM[2].xyz = cross(x, y);
}
