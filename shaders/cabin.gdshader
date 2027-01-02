shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define NO_CANOPY
#include "lit.gdshaderinc"
// inside the car: leather, suede, moulded grain, carbon, metal, cloth. How much sky and ground every point sees through the windows was traced beforehand
uniform sampler2DArray ka : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray kn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sheet : source_color, filter_linear, repeat_disable; uniform sampler2D back : source_color, filter_linear, repeat_disable, hint_default_black;
uniform float lum = 1.0; uniform float cam_x = 0.0; uniform vec3 glow = vec3(0.0); uniform vec3 glow_p = vec3(0.0, -9.0, 0.0); uniform vec3 amb = vec3(0.0); uniform float amb_y = 0.0; uniform vec3 glow_s = vec3(0.0, -9.0, 0.0);
varying vec3 lp; varying vec3 ln; varying vec3 wp; varying vec3 wn; varying float kd; varying vec3 see; varying vec3 cp;
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; kd = CUSTOM0.x * 255.0; see = vec3(CUSTOM0.yz, COLOR.a); cp = COLOR.rgb * COLOR.rgb; }
//                          leather suede soft  carbon brushed gloss cloth rubber carpet thread chrome screen hard mirror wood  knit
const float LAY[16] = float[](0.0,  1.0,  2.0,  3.0,   4.0,    2.0,  5.0,  2.0,   6.0,   2.0,   2.0,   2.0,   2.0, 2.0,   8.0,  7.0);
const float SCL[16] = float[](4.2,  5.5, 15.0, 24.0,   6.5,    1.0,  4.5,  9.0,   3.2,   9.0,   1.0,   1.0,  20.0, 1.0,   2.6, 11.0);
const float RGH[16] = float[](0.52, 0.94, 0.62, 0.34,  0.34,   0.09, 0.95, 0.66,  0.98,  0.62,  0.10,  0.07,  0.42, 0.04, 0.24, 0.92);
const float BMP[16] = float[](1.0,  0.9,  0.9,  0.75,  0.35,   0.0,  0.9,  0.25,  1.3,   0.0,   0.0,   0.0,   0.35, 0.0,  0.12, 1.1);
void fragment() {
	int k = clamp(int(kd + 0.5), 0, 15); vec3 n0 = normalize(wn); vec3 n = n0; vec3 a = cp; float r = RGH[k], ao = 1.0, met = (k == 4 || k == 10) ? 1.0 : 0.0; float sc = SCL[k], ly = LAY[k]; vec3 em = vec3(0.0); float dist = length(VERTEX);
	if (BMP[k] > 0.0 || k == 4) {
		vec3 l = normalize(ln); vec3 w = pow(abs(l), vec3(8.0)); w /= w.x + w.y + w.z; vec3 q = lp * sc; vec3 dx = dFdx(q), dy = dFdy(q); vec3 c = vec3(0.0), t3 = vec3(0.0); float o = 0.0, rr = 0.0;
		for (int i = 0; i < 3; i++) { if (w[i] < 0.04) continue; vec2 p, gx, gy; if (i == 0) { p = vec2(q.z, -q.y); gx = vec2(dx.z, -dx.y); gy = vec2(dy.z, -dy.y); } else if (i == 2) { p = vec2(q.x, -q.y); gx = vec2(dx.x, -dx.y); gy = vec2(dy.x, -dy.y); } else { p = q.xz; gx = dx.xz; gy = dy.xz; }
			if (k == 14 || k == 4) { p = i == 0 ? p : p; } vec4 ca = textureGrad(ka, vec3(p, ly), gx, gy), cn = textureGrad(kn, vec3(p, ly), gx, gy); vec2 t = cn.rg * 2.0 - 1.0; c += ca.rgb * w[i]; o += cn.a * w[i]; rr += cn.b * w[i]; t3 += (i == 0 ? vec3(0.0, t.y, t.x) : (i == 2 ? vec3(t.x, t.y, 0.0) : vec3(t.x, 0.0, -t.y))) * w[i]; }
		float s = w.x + w.y + w.z; float g = dot(c, vec3(0.333)) * 5.0; c = (k == 14) ? c * 5.0 : vec3(g); if (k == 8) c = pow(c, vec3(0.8)); a *= mix(vec3(1.0), c, k == 4 ? 0.9 : 1.0); ao = mix(1.0, o, 0.8); n = normalize((MODEL_MATRIX * vec4(normalize(l + t3 * BMP[k]), 0.0)).xyz);
		if (k == 0) { float big = textureLod(ka, vec3(lp.xz * 0.9 + lp.y, 0.0), 5.0).g; r = mix(r, r * (0.7 + rr * 0.6), 0.7); a *= 0.9 + big * 0.5; } else if (k == 3) r = 0.36; else if (k == 4) r = clamp(rr, 0.18, 0.5); else r = mix(r, rr, 0.25);
	}
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 rf = reflect(v, n); vec3 eu = gi_cube(wp + vec3(0.0, 0.8, 0.0), normalize(vec3(n.x * 0.8, 1.0, n.z * 0.8))), ed = gi_cube(wp, normalize(vec3(n.x, -0.35, n.z))); if (storm_q.w > 0.01) { eu = mix(eu, storm_c.rgb * 1.35, storm_q.w * 0.9); ed = mix(ed, storm_c.rgb * 0.75, storm_q.w * 0.9); } float sunny = sun_static(wp + vec3(0.0, 0.6, 0.0), vec3(0.0, 1.0, 0.0)) * max(sun_dir.y, 0.0);
	vec3 e = (eu * see.x + ed * see.y) * 1.30; vec3 bn = (eu + ed) * 0.5 * 0.070 + sun_color.rgb * sunny * 0.018 * vec3(1.06, 1.0, 0.92); e += bn * (0.25 + 0.75 * see.z); e *= ao;
	{ vec3 g = glow_p - lp; float d2 = dot(g, g); e += glow * (max(dot(normalize(ln), g / sqrt(d2 + 1e-4)), 0.0) + 0.15) / (0.02 + d2); g = glow_s - lp; d2 = dot(g, g); e += glow * 0.8 * (max(dot(normalize(ln), g / sqrt(d2 + 1e-4)), 0.0) + 0.1) / (0.02 + d2); e += amb * (0.25 + 0.75 * see.z) * (0.3 + exp(-abs(lp.y - amb_y) * 5.0)); }
	float op = clamp((see.x + see.y) * 1.7, 0.0, 1.0); float win = smoothstep(-0.55, 0.02, rf.y) * (1.0 - smoothstep(0.42, 0.75, rf.y) * 0.86); vec3 sp = gi_reflect(rf, r) * win * (0.20 + 0.80 * op) + bn * 1.2; sp += glow * 0.6;
	if (k == 11) { if (UV.x < -0.5) { em = a * lum * (0.10 + 0.55 * step(0.2, a.r)); } else { vec3 t = texture(sheet, UV).rgb; em = t * lum; a = vec3(0.006); r = 0.11; if (cp.r < 0.95) { em = cp * lum * 0.7; a = cp * 0.3; } } }
	if (k == 13 && UV.x > 2.0) { vec3 t = texture(back, clamp(vec2(0.5 - 0.5 * (UV.x - 4.0 - cam_x) / 0.629, 0.5 - 0.5 * UV.y / 0.1494), 0.004, 0.996)).rgb; em = t * vec3(0.84, 0.88, 0.90); a = vec3(0.0); r = 0.05; sp *= 0.0; e *= 0.0; }      // outside mirrors: a part of the same view to the rear
	else if (k == 13) { vec3 ax = normalize(MODEL_MATRIX[2].xyz), ux = normalize(MODEL_MATRIX[1].xyz), sx = normalize(MODEL_MATRIX[0].xyz); float fz = max(dot(rf, ax), 0.05); vec2 tu = vec2(dot(rf, sx), dot(rf, ux)) / fz / vec2(0.629, 0.1494); vec3 t = texture(back, clamp(vec2(0.5 - 0.5 * tu.x, 0.5 - 0.5 * (tu.y - 0.34)), 0.004, 0.996)).rgb; em = t * vec3(0.90, 0.93, 0.92); a = vec3(0.0); r = 0.05; sp *= 0.0; e *= 0.0; }
	float wet = 0.0; ALBEDO = a; ROUGHNESS = r; METALLIC = met; SPECULAR = k == 13 ? 0.0 : (k == 1 || k == 6 || k == 8 || k == 15 ? 0.12 : 0.5); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); AO = 1.0; 
	if (k == 3 || k == 14) { CLEARCOAT = 0.0; float f = pow(1.0 - max(dot(-v, n0), 0.0), 5.0); vec3 rc = reflect(v, n0); float wc = smoothstep(-0.55, 0.02, rc.y) * (1.0 - smoothstep(0.42, 0.75, rc.y) * 0.86); em += gi_reflect(rc, 0.08) * (0.04 + 0.96 * f) * wc * (0.10 + 0.90 * op) * 0.8; if (k == 3) { met = 0.55; METALLIC = met; } }
	IRRADIANCE = vec4(e, 1.0); RADIANCE = vec4(sp, 1.0); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * 0.82 * cloud_shade(wp); EMISSION = em;
}
#include "light.gdshaderinc"
