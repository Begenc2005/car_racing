shader_type spatial;
render_mode cull_disabled;
#define LEAF_LIGHT
#define TREE_LIT
#define AIRY
#include "lit.gdshaderinc"
#include "wood.gdshaderinc"
// woods in the distance: every tree is a photograph of the real model, with its normals and its own shade. One mesh of loose quads per 256 m cell, places come from a table.
uniform float lod_r = 0.0; uniform sampler2D trees : filter_nearest, repeat_disable; uniform sampler2D index : filter_nearest, repeat_disable; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D ntex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D vtex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 sel;       // where the near models were last chosen (xz), how far they reach, how far the pictures reach
uniform float size[9]; uniform float thin = 1.0; uniform int model[16]; uniform vec4 tone[9];   // tint, saturation
varying vec3 wp; varying float hh; varying float rnd; varying vec3 vr; varying vec3 vb; varying float can; varying float self_r; varying flat int md; varying vec2 qv;
void vertex() {
	vec2 org = MODEL_MATRIX[3].xz; ivec2 cc = ivec2(floor(org / 256.0 + 16.001)); vec2 oc = texelFetch(index, cc, 0).rg; int q = VERTEX_ID / 4; int id = int(oc.r + 0.5) + q; vec4 t = texelFetch(trees, ivec2(id % 1024, id / 1024), 0); vec2 p = org + t.xy; float code = t.w; int kind = int(code) & 7; float var = float((int(code) >> 3) & 1); rnd = fract(code) * 2.0;
	vec2 c64 = (floor(p / 64.0) + 0.5) * 64.0; float d = distance(p, CAMERA_POSITION_WORLD.xz); float drop = smoothstep(sel.w * 0.70, sel.w, d);
	if (float(q) >= oc.g * thin || distance(c64, sel.xy) < sel.z || rnd < drop) { VERTEX = vec3(0.0, -4000.0, 0.0); }
	else {
		float y = textureLod(land_h, (p + 4096.0) / 8192.0, 0.0).r * 1600.0 - 150.12; if (lod_r > 1.0) { float rr = 0.36 * max(3.3 * distance(p, CAMERA_POSITION_WORLD.xz) / lod_r - 6.0, 0.0); if (rr > 0.5) { vec2 q0 = (p + 4096.0) / 8192.0; vec2 d1 = vec2(rr, 0.0) / 8192.0, d2 = vec2(rr, rr) * 0.72 / 8192.0, d3 = vec2(d2.x, -d2.y); float me = textureLod(land_h, q0 + d1, 0.0).r + textureLod(land_h, q0 - d1, 0.0).r + textureLod(land_h, q0 + d1.yx, 0.0).r + textureLod(land_h, q0 - d1.yx, 0.0).r + textureLod(land_h, q0 + d2, 0.0).r + textureLod(land_h, q0 - d2, 0.0).r + textureLod(land_h, q0 + d3, 0.0).r + textureLod(land_h, q0 - d3, 0.0).r; float ym = mix(me * 200.0 - 150.12, y, 0.24); y = y - ym > 2.2 ? -4000.0 : min(y, ym); } } int m = model[(kind << 1) + int(var)]; float S = size[m] * t.z * (thin < 0.99 ? 1.22 : 1.0); vec3 tc = CAMERA_POSITION_WORLD - vec3(p.x, y + S * 0.4, p.y); float up = clamp(tc.y / max(length(tc.xz), 1.0), 0.0, 1.2); tc.y = 0.0; tc = normalize(tc + vec3(1e-4)); vec3 rt = vec3(tc.z, 0.0, -tc.x); vec2 k = VERTEX.xy;
		float side = floor(mod((atan(tc.x, tc.z) - rnd * 6.2831853 - 0.4) / 1.5707963 + 0.5, 4.0)); int tl = m * 4 + int(side);      // the side of the tree that really faces us
		vec3 w = vec3(p.x, y, p.y) + rt * (k.x * S * 0.25 * mix(0.82, 1.20, fract(rnd * 7.31))) + vec3(0.0, k.y * S, 0.0) - tc * (up * 0.30 * k.y * S); wp = w; hh = k.y; vr = rt; vb = tc; can = textureLod(land_vis, (p + 4096.0) / 8192.0, 0.0).w; md = m; qv = vec2(k.x, k.y);
		VERTEX = w - MODEL_MATRIX[3].xyz; UV = (vec2(float(tl % 8), float(tl / 8)) + vec2(k.x * 0.496 + 0.5, 1.0 - k.y * 0.996 - 0.002)) / vec2(8.0, 5.0);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec4 c = texture(tex, UV); vec4 n = texture(ntex, UV); float mip = textureQueryLod(tex, UV).x; ALPHA = clamp(c.a * (1.0 + max(mip, 0.0) * 0.22), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec4 v = texture(vtex, UV); vec2 q = n.rg * 2.0 - 1.0; vec2 bq = vec2(qv.x * 1.7, (hh - 0.45) * 1.6); bq /= max(1.0, length(bq) * 1.05); q = mix(q, bq, 0.24); vec3 wn = normalize(vr * q.x + vec3(0.0, q.y + 0.10, 0.0) + vb * sqrt(max(1.0 - dot(q, q), 0.05))); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); float ao = n.b;
	vec3 sd = -normalize(vec3(sun_mat[0].z, sun_mat[1].z, sun_mat[2].z)); vec3 od = vec3(dot(sd, vr), sd.y, dot(sd, vb)); vec3 q2 = od * od; float self = dot(q2, vec3(od.x > 0.0 ? v.r : v.g, od.y > 0.0 ? v.b : v.b * 0.3, od.z > 0.0 ? v.a : n.a));
	vec4 tn = tone[md]; vec3 a = leaf_tone(c.rgb, fract(rnd * 3.7), 0.5, tn.w, tn.rgb, 0.6, night); a *= mix(vec3(0.66, 0.72, 0.74), vec3(1.26, 1.20, 1.02), fract(rnd * 11.9)); float cn = mix(1.0, smoothstep(0.02, 0.78, hh), can * 0.80);
	CROWN_LIGHT(a, ao, self, cn, wn, wp, 0.5)
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
