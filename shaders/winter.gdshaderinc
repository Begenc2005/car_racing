// snow over the land and the marks that tyres leave in everything soft
global uniform vec4 winter;       // snow on the land, snow on the roads, ice, flakes in the air
global uniform sampler2D storm_n : filter_linear_mipmap, repeat_enable;
global uniform sampler2D track_tex : filter_linear, repeat_enable; global uniform vec4 track_p;      // the map of tracks travels with the player: centre xz, width in metres, 1 = on
#ifndef SNOWK
#define SNOWK 1.0
#endif
float pressed(vec2 p) { return textureLod(track_tex, p / track_p.z, 0.0).r; }
// depth of a rut and its slope
vec3 rut(vec2 p, float dist) {
	if (track_p.w < 0.5) return vec3(0.0); vec2 d = abs(p - track_p.xy) / track_p.z; float e = max(d.x, d.y); if (e > 0.495) return vec3(0.0); float f = 1.0 - smoothstep(0.40, 0.49, e);
	float h = pressed(p) * f; float s = track_p.z / 2048.0 * (1.0 + dist * 0.06); float gx = pressed(p + vec2(s, 0.0)) - pressed(p - vec2(s, 0.0)), gz = pressed(p + vec2(0.0, s)) - pressed(p - vec2(0.0, s)); return vec3(h, gx * f, gz * f);
}
// fresh snow: waves of the wind, grains that glitter close by, ruts pressed down to the ground
void snow_lay(inout vec3 c, inout vec3 n, inout float r, inout float ao, vec3 wp, vec3 wn, float k, float dist) {
	vec3 a = texture(storm_n, wp.xz * 0.021).rgb, b = texture(storm_n, wp.xz * 0.19).rgb; float cov = smoothstep(0.30, 0.62, k * 1.15 + (wn.y - 0.90) * 1.5 + (a.r - 0.5) * 0.45 + (b.g - 0.5) * 0.22); if (cov < 0.004) return;
	vec3 sc = vec3(0.715, 0.74, 0.785) * mix(0.88, 1.05, a.g); vec3 sn = wn; float sr = 0.72, sa = 1.0;
	if (dist < 140.0) { float f = 1.0 - smoothstep(50.0, 140.0, dist); vec3 w = texture(storm_n, vec2(wp.x * 0.55 + wp.z * 0.28, wp.z * 1.6 - wp.x * 0.5) * 0.42).rgb; sn = normalize(sn + vec3((w.r - 0.5) * 0.30 + (b.b - 0.5) * 0.34, 0.0, (w.g - 0.5) * 0.42 + (b.r - 0.5) * 0.30) * f);
		if (dist < 16.0) { vec3 g = texture(storm_n, wp.xz * 9.3).rgb; sn = normalize(sn + (g - 0.5) * vec3(0.55, 0.0, 0.55) * (1.0 - dist / 16.0)); sr = mix(sr, 0.22, step(0.80, g.b) * (1.0 - dist / 16.0)); } }
	vec3 q = rut(wp.xz, dist); if (q.x + abs(q.y) + abs(q.z) > 0.004) { float h = q.x; sn = normalize(sn + vec3(q.y, 0.0, q.z) * 1.9); sc = mix(sc, vec3(0.56, 0.59, 0.64), smoothstep(0.15, 0.9, h) * 0.75); sa = 1.0 - 0.45 * smoothstep(0.1, 0.8, h); cov *= 1.0 - 0.45 * smoothstep(0.72, 1.0, h) * (0.5 + b.g); sc *= 1.0 + 0.10 * smoothstep(0.02, 0.2, abs(q.y) + abs(q.z)) * (1.0 - h); }
	c = mix(c, sc, cov); n = normalize(mix(n, sn, cov)); r = mix(r, sr, cov); ao = mix(ao, sa, cov);
}
// sand, earth and gravel keep the print as well; damp ground goes dark and shiny in it
void print_lay(inout vec3 c, inout vec3 n, inout float r, inout float ao, vec3 wp, float soft, float dist, float wet) { vec3 q = rut(wp.xz, dist) * soft; if (q.x + abs(q.y) + abs(q.z) < 0.004) return; n = normalize(n + vec3(q.y, 0.0, q.z) * 1.7); float h = smoothstep(0.1, 0.9, q.x); c *= mix(1.0, mix(0.72, 0.50, wet), h) * (1.0 + 0.16 * smoothstep(0.03, 0.25, abs(q.y) + abs(q.z)) * (1.0 - h)); r = mix(r, mix(0.95, 0.30, wet), h * 0.7); ao *= 1.0 - 0.30 * h; }
// whatever stands about wears a cap of snow
void snow_cap(inout vec3 al, inout float r, inout float met, vec3 wn, vec3 wp) { if (winter.x * SNOWK < 0.01) return; float s = winter.x * SNOWK * smoothstep(0.28, 0.62, wn.y + (texture(storm_n, wp.xz * 0.23 + wp.y * 0.17).g - 0.5) * 0.55); al = mix(al, vec3(0.71, 0.74, 0.79), s); r = mix(r, 0.78, s); met *= 1.0 - s; }
