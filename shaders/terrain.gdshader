shader_type spatial;
render_mode cull_back, diffuse_lambert;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
#include "paving.gdshaderinc"
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; uniform sampler2D cliff_n : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;   // scanned rock face: colour + cavity, normal rg + roughness
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos; varying vec3 wn; varying vec3 gi;
instance uniform int gi_off = 0;
void vertex() { gi = gi_vertex(gi_off, VERTEX_ID); wpos = VERTEX; wn = NORMAL; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
void fragment() {
	vec3 n1 = texture(noise_tex, wpos.xz * 0.009).rgb; vec3 n2 = texture(noise_tex, wpos.xz * 0.07).rgb;
	float gd = length(VERTEX); vec3 g1 = texture(alb, vec3(wpos.xz / 3.1, 21.0)).rgb; vec3 g2 = texture(alb, vec3(wpos.zx / 8.7 + 0.31, 21.0)).rgb; vec3 n3 = texture(noise_tex, wpos.xz * 0.0031).rgb;
	float dry = smoothstep(0.42, 0.80, n1.r * 0.6 + n3.g * 0.4); float park = step(abs(wpos.x + 5.0), 600.0) * step(-600.0, wpos.z); float stripe = mix(0.5, smoothstep(-0.3, 0.3, sin((wpos.x * 0.42 + wpos.z * 0.91) * 0.95)), park * (1.0 - smoothstep(25.0, 90.0, gd) * 0.6)); float cl = smoothstep(0.56, 0.74, n2.g) * smoothstep(0.35, 0.6, n1.b);
	vec3 g = mix(g1, g2, 0.45) * mix(vec3(0.42, 0.55, 0.26), vec3(0.66, 0.60, 0.33), dry * 0.75) * mix(0.62, 1.20, n2.r) * mix(0.90, 1.08, stripe) * mix(vec3(1.0), vec3(0.66, 0.86, 0.70), cl) * 0.66; float spk = step(0.985, hash21(floor(wpos.xz * 9.0))) * smoothstep(0.5, 0.7, n1.g) * (1.0 - smoothstep(18.0, 45.0, gd)); g = mix(g, vec3(0.62, 0.55, 0.10), spk);
	g = mix(vec3(dot(g, vec3(0.3, 0.6, 0.1))) * vec3(1.05, 1.0, 0.86), g, 0.74);   // no lawn is that green
	if (park < 0.5) {   // open hillside: straw, heath and dark scrub in patches instead of a lawn
		float sc = smoothstep(0.50, 0.66, n1.g * 0.6 + n2.b * 0.4); float st = smoothstep(0.38, 0.66, n3.r * 0.55 + n1.b * 0.45); g = mix(vec3(dot(g, vec3(0.333))), g, 0.62) * vec3(1.06, 0.98, 0.92); g = mix(g, g2 * vec3(0.86, 0.72, 0.42) * mix(0.55, 1.0, n2.r), st * 0.62); g = mix(g, g1 * vec3(0.20, 0.27, 0.13), sc * 0.75);
	}
	float kr = smoothstep(0.35, 0.62, COLOR.r + (n2.r - 0.5) * 0.5) * (1.0 - smoothstep(0.15, 0.45, COLOR.g)); vec3 r = vec3(0.0); vec3 rn = wn;
	if (kr > 0.004) {
		// rock: scanned cliff from three sides, a near and a far scale, weather streaks and sun-bleached ledges
		vec3 tw = pow(abs(wn), vec3(5.0)); tw /= tw.x + tw.y + tw.z; float far = smoothstep(50.0, 330.0, gd); vec2 px = vec2(wpos.z * sign(wn.x), -wpos.y), pz = vec2(-wpos.x * sign(wn.z), -wpos.y), py = wpos.xz; vec2 wob = (n1.rg - 0.5) * 1.6;
		const float S1 = 0.085; const float S2 = 0.0247; vec4 k1 = texture(cliff, px * S1 + wob) * tw.x + texture(cliff, pz * S1 + wob) * tw.z + texture(cliff, py * S1 + wob) * tw.y; vec4 k2 = texture(cliff, px * S2 + 0.37) * tw.x + texture(cliff, pz * S2 + 0.37) * tw.z + texture(cliff, py * S2 + 0.37) * tw.y;
		float kf = 0.40 + 0.35 * far; r = mix(k1.rgb, k2.rgb, kf) * mix(1.0, k1.a, 0.75 * (1.0 - far)) * mix(1.0, k2.a, 0.75); vec2 ruv = abs(wn.x) > abs(wn.z) ? wpos.zy : wpos.xy; vec3 rm = texture(noise_tex, ruv / 260.0).rgb; float drip = texture(noise_tex, vec2(ruv.x * 0.055, ruv.y * 0.006)).g;
		r *= mix(0.62, 1.25, rm.r * 0.6 + rm.g * 0.4) * mix(1.0, 0.70, smoothstep(0.52, 0.72, drip) * (1.0 - tw.y)); r = mix(r, r * vec3(1.08, 1.0, 0.86), smoothstep(0.4, 0.7, rm.b)); r *= 0.92;
		vec2 m1x = texture(cliff_n, px * S1 + wob).rg * 2.0 - 1.0, m1z = texture(cliff_n, pz * S1 + wob).rg * 2.0 - 1.0, m2x = texture(cliff_n, px * S2 + 0.37).rg * 2.0 - 1.0, m2z = texture(cliff_n, pz * S2 + 0.37).rg * 2.0 - 1.0; vec2 mx = m1x * (1.0 - 0.6 * far) + m2x * 1.2, mz = m1z * (1.0 - 0.6 * far) + m2z * 1.2;
		rn = normalize(wn + (vec3(0.0, mx.y, mx.x * sign(wn.x)) * tw.x + vec3(-mz.x * sign(wn.z), mz.y, 0.0) * tw.z) * 0.9);
	}
	vec3 s = texture(alb, vec3(wpos.xz / 4.0, 26.0)).rgb;
	float ks = smoothstep(0.18, 0.52, COLOR.g + (n2.g - 0.5) * 0.35); float wets = 0.0;
	if (ks > 0.01) {   // beach: wind ripples, trampled patches, a wrack line and dark wet sand along the water
		float hy = wpos.y + (n2.b - 0.5) * 0.40; vec3 n4 = texture(noise_tex, wpos.xz * 0.61).rgb; float rip = sin((wpos.x * 0.35 + wpos.z * 0.94 + n2.r * 1.6) * 21.0) * (1.0 - smoothstep(6.0, 30.0, gd)); float tr = smoothstep(0.52, 0.72, n4.g) * (1.0 - smoothstep(14.0, 60.0, gd));
		s = mix(vec3(dot(s, vec3(0.333))), s, 0.80) * mix(0.70, 1.02, n1.r * 0.5 + n2.g * 0.5) * (1.0 + 0.05 * rip) * (1.0 - 0.24 * tr) * 0.84;
		float wr = (1.0 - smoothstep(0.03, 0.16, abs(hy - 1.05))) * smoothstep(0.45, 0.62, n4.r); s = mix(s, vec3(0.045, 0.036, 0.022), wr * 0.7); wets = 1.0 - smoothstep(0.55, 0.92, hy); s *= mix(1.0, 0.42, wets); float vg = smoothstep(1.3, 1.9, wpos.y) * smoothstep(0.50, 0.66, n2.g * 0.6 + n1.g * 0.4); s = mix(s, g2 * vec3(0.66, 0.62, 0.34), vg * 0.7);
	}
	vec3 c = mix(mix(g, r, kr), s, ks * (1.0 - kr));
	if (COLOR.b > 0.02) { float jn; vec3 pv = paving(texture(alb, vec3(wpos.xz / 3.0, 17.0)).rgb, wpos.xz, texture(noise_tex, wpos.xz * 0.043).rgb, jn); c = mix(c, pv, smoothstep(0.3, 0.6, COLOR.b)); }
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.66, night)); ALBEDO = c * (1.0 - 0.4 * wetness); ROUGHNESS = mix(mix(0.95, 0.30, wets * ks), 0.55, wetness); SPECULAR = 0.05; RADIANCE = vec4(0.0, 0.0, 0.0, 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(wn, rn, kr), 0.0)).xyz); NORMAL_MAP = vec3(mix(texture(nrm, vec3(wpos.xz / 3.1, 21.0)).rg, vec2(0.5), kr), 1.0);
float gy = textureLod(groundmap, wpos.xz / 2200.0 + 0.5, 0.0).r * 80.0 - 10.0; vec3 gE = mix(gi_ground_at(wpos), gi, smoothstep(1.6, 2.6, abs(wpos.y - gy))); v_sun = sun_static(wpos, wn); IRRADIANCE = vec4(gE, 1.0);
	HAZE
}

#include "light.gdshaderinc"
