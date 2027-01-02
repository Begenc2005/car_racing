shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
#define SNOWK 0.0
// brake disc: turned friction ring, drilled and vented. UV.x = turn, UV.y = 0..1 across the face, 2..3 across the edge
#define AIRY
#include "lit.gdshaderinc"
#include "light.gdshaderinc"
uniform float ceramic = 0.0;
instance uniform vec2 brk = vec2(0.0);   // how hot the disc is (0..1), how much the holes smear into rings
instance uniform float spin = 0.0;       // see car_part
varying vec3 wp; varying float rr; varying vec3 tn;
void vertex() {
	if (spin != 0.0) { mat2 q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))); VERTEX.yz = q * VERTEX.yz; NORMAL.yz = q * NORMAL.yz; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; rr = length(VERTEX.yz); tn = normalize(vec3(0.0, -VERTEX.z, VERTEX.y)); }
void fragment() {
	float u = UV.x; float t = UV.y; vec3 tv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(tn, 0.0)).xyz); vec3 bv = normalize(cross(NORMAL, tv)); float edge = step(1.5, t);
	float px = max(length(dFdx(VERTEX)), length(dFdy(VERTEX))); float ho = 0.0; float hb = 0.0; vec2 tilt = vec2(0.0); float ring = 0.0;
	vec3 al; float me; float ro;
	if (edge < 0.5) {
		float w = 0.066; float K = 12.0;
		for (int i = 0; i < 5; i++) {      // swept rows of drilled holes
			float ti = 0.13 + 0.185 * float(i); float q = u * K + 0.17 * float(i) + 0.05 * float(i * i) * 0.5; q = (fract(q) - 0.5) / K * 6.2831853 * rr; vec2 d = vec2(q, (t - ti) * w); float l = length(d);
			ho = max(ho, 1.0 - smoothstep(0.0031 - px * 0.6, 0.0031 + px * 0.6, l)); hb = max(hb, sqrt(max(1.0 - d.y * d.y / 9.6e-6, 0.0)) * 0.0062 * K / (6.2831853 * rr)); float r2 = 1.0 - smoothstep(0.0031, 0.0046 + px * 0.5, l); ring = max(ring, r2); if (l < 0.006) tilt = d / max(l, 1e-4) * r2;
		}
		ho = mix(ho, hb, brk.y); ring *= 1.0 - brk.y; tilt *= 1.0 - brk.y;
		float far = clamp(px * 900.0, 0.0, 1.0); float g = (hash21(vec2(floor(t * 95.0), 7.0)) - 0.5) * (1.0 - far) + (hash21(vec2(floor(t * 23.0), 3.0)) - 0.5);
		float worn = smoothstep(0.035, 0.05, t) * (1.0 - smoothstep(0.955, 0.97, t));      // the pads never touch the outermost and innermost millimetres
		vec3 st = mix(vec3(0.17, 0.135, 0.11), vec3(0.40, 0.395, 0.385) * (1.0 + g * 0.30), worn); vec2 cg = vec2(u * 6.2831853 * rr, t * w) * 330.0; float fib = mix(hash21(floor(cg * vec2(0.30, 1.0))), hash21(floor(cg * vec2(1.0, 0.30)) + 9.0), step(0.5, hash21(floor(cg * 0.25)))); fib = mix(fib, 0.5, far);
		vec3 ce = vec3(0.105, 0.105, 0.112) * (0.75 + fib * 0.5 + g * 0.10); al = mix(st, ce, ceramic); me = mix(mix(0.55, 1.0, worn), 0.55, ceramic); ro = mix(mix(0.75, 0.33 + g * 0.05, worn), 0.36 + fib * 0.10, ceramic);
		al = mix(al, al * 1.25, ring * (1.0 - ho)); al = mix(al, vec3(0.004), ho); ro = mix(ro, 0.9, ho); me = mix(me, 0.0, ho); NORMAL = normalize(NORMAL + (tv * tilt.x + bv * tilt.y) * 0.75 * (1.0 - ho));
	} else {      // cooling channels between the two friction rings
		float v = abs(fract(u * 54.0) - 0.5); float aw = px / rr * 54.0 / 6.2831853; aw = mix(aw, 1.0, brk.y); float s = smoothstep(0.17 - aw, 0.17 + aw, v) * smoothstep(0.24, 0.28, t - 2.0) * (1.0 - smoothstep(0.72, 0.76, t - 2.0)); s = mix(s, 0.62 * smoothstep(0.24, 0.28, t - 2.0) * (1.0 - smoothstep(0.72, 0.76, t - 2.0)), clamp(aw * 2.5 - 0.5, 0.0, 1.0));
		al = mix(vec3(0.20, 0.17, 0.15), vec3(0.09), ceramic); al = mix(al, vec3(0.004), s); me = mix(0.6, 0.0, s); ro = 0.62;
	}
	if (brk.x > 0.01) {   // worked hard: dull red first, then orange, hottest where the pads run
		float hz = edge < 0.5 ? smoothstep(0.0, 0.35, t) * (1.0 - 0.25 * smoothstep(0.75, 1.0, t)) * (1.0 - ho * 0.8) : 0.75; float h = brk.x * hz * (0.97 + 0.03 * sin(t * 90.0)); EMISSION = mix(vec3(0.42, 0.018, 0.001), vec3(3.4, 0.62, 0.045), h * h) * h * h * 1.2;
	}
	ALBEDO = al; METALLIC = me; ROUGHNESS = ro; SPECULAR = 0.5;
	// the grooves run around the axle and scatter light across themselves: that draws the long radial highlights
	float an = (1.0 - edge) * (1.0 - ho) * mix(0.50, 0.22, ceramic); vec3 rad = vec3(0.0); mat3 iv = mat3(INV_VIEW_MATRIX); float r2o = clamp(ro * 0.8, 0.05, 1.0);
	for (int i = 0; i < 4; i++) { vec3 n2 = normalize(NORMAL + bv * an * (float(i) - 1.5) * 0.667); rad += gi_reflect(iv * reflect(-VIEW, n2), r2o); }
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float ao = COLOR.r;
	v_sun = sun_static(wp, wn); IRRADIANCE = vec4(gi_cube(wp, wn) * ao, gi_rp.w); RADIANCE = vec4(rad * 0.25 * mix(0.35, 1.0, ao), gi_rp.w);
	HAZE
}
