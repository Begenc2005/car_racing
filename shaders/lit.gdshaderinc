#include "common.gdshaderinc"
#include "screens.gdshaderinc"
#include "skyknee.gdshaderinc"
// Baked path-traced light (per vertex, ground map, ambient cubes, local reflections) plus one static sun shadow map for the whole track.
global uniform sampler2D gi_vert : filter_nearest, repeat_disable;
global uniform sampler2D gi_ground : filter_linear_mipmap, repeat_disable;
global uniform sampler2DArray gi_probe : filter_linear, repeat_disable;
global uniform sampler2DArray gi_refl : filter_linear_mipmap, repeat_disable;
global uniform vec4 gi_rp;      // reflection probe a, b, blend, on
global uniform vec4 gi_pa; global uniform vec4 gi_pb;   // where those two probes stand
global uniform float gi_gain;
global uniform sampler2D sun_map : filter_nearest, repeat_disable;
global uniform mat4 sun_mat;
global uniform vec4 sun_par;    // on, depth bias, normal offset, texel size
// --- the highlands: open country without a baked light map; sky light from a visibility map, relief shadows from a full size sun map
global uniform sampler2D land_vis : filter_linear, repeat_disable;   // direction of the open sky xz, open share, canopy
global uniform sampler2D land_sun : filter_linear, repeat_disable;   // is the sun visible here (relief and woods)
global uniform sampler2D land_tun : filter_nearest, repeat_disable;  // tunnels: inside or not, height of the road
global uniform vec3 land_up; global uniform vec3 land_gnd; global uniform vec4 land_dir; global uniform vec3 land_lamp;   // sky from above, light thrown back by the ground, brighter side of the sky (xyz, share), tunnel lamps
global uniform vec4 air_r;      // clear air: extinction per metre for red, green, blue; share of low mist
varying float v_sun;
global uniform vec4 head_p; global uniform vec4 head_d;   // the player's head lamps: point between them and strength, direction of travel
/// dipped beam on the ground: two soft fans with a sharp upper edge that climbs towards the kerb
vec3 headbeam(vec3 wp) {
	if (head_p.w < 0.01) return vec3(0.0);
	vec3 d = wp - head_p.xyz; float x = dot(d, head_d.xyz); float hi = head_d.w; if (x < 0.5 || x > 75.0 + 105.0 * hi) return vec3(0.0);
	float z = dot(d.xz, vec2(-head_d.z, head_d.x)); float v = d.y / x - 0.020 * smoothstep(0.02, 0.16, z / x); float cut = 1.0 - smoothstep(-0.034 + 0.030 * hi, -0.002 + 0.085 * hi, v); float w = 1.0 + x * 0.27;
	float a = exp(-pow((z - 0.62) / w, 2.0) * 1.5) + exp(-pow((z + 0.62) / w, 2.0) * 1.5); float hot = 0.75 + 1.25 * exp(-pow(z / (0.6 + x * 0.080), 2.0)) + 1.6 * hi * exp(-pow(z / (0.9 + x * 0.055), 2.0));
	return vec3(2.62, 2.50, 2.30) * (head_p.w * cut * smoothstep(0.9, 15.0, x) * a * hot * (1.0 - smoothstep(58.0 + 90.0 * hi, 75.0 + 105.0 * hi, x)) / (1.0 + x * x * mix(0.0026, 0.0009, hi)));
}
vec2 map_uv(vec3 p) { return p.xz * (land_on > 0.5 ? 0.0001220703125 : 0.000454545454) + 0.5; }
#ifdef NO_TUNNEL
float land_tunnel(vec3 p) { return 0.0; }
#else
float land_tunnel(vec3 p) { vec3 t = textureLod(land_tun, p.xz * 0.0001220703125 + 0.5, 0.0).rgb; return step(0.5, t.r) * step(t.g * 1600.0 - 156.0, p.y) * step(p.y, max(t.g, t.b) * 1600.0 - 138.0); }
#endif
float in_tunnel(vec3 p) { if (land_on > 0.5) return land_tunnel(p); return step(p.z, -903.0) * step(p.y, 53.0) * smoothstep(-240.0, -230.0, p.x) * (1.0 - smoothstep(248.0, 258.0, p.x)); }   // no sky to mirror in there
global uniform sampler2D haze_tex : filter_linear_mipmap, repeat_enable; global uniform vec4 haze_p;   // the sky once more; density, brightness, height falloff
#include "winter.gdshaderinc"
#include "storm.gdshaderinc"
// air between the eye and the surface. Clear air takes blue light out first and gives it back as blue veil, mist is colourless and lies low;
// both take on the colour that the sky has just behind, so hills and towers melt into it
vec4 haze_t(vec3 v, mat4 iv, out vec3 T) {
	float d = length(v); vec3 r = mat3(iv) * v / d; float hm = iv[3].y + r.y * d * 0.5; float m = haze_p.x * exp(-max(hm, 0.0) * haze_p.z);
	if (air_r.w > 0.0) { float y0 = iv[3].y - 27.0, y1 = y0 + r.y * d; float dy = y1 - y0; float lowm = abs(dy) < 0.5 ? exp(-max(y0, 0.0) * 0.045) : (exp(-max(min(y0, y1), 0.0) * 0.045) - exp(-max(max(y0, y1), 0.0) * 0.045)) / (0.045 * abs(dy)) ; m += air_r.w * lowm; }
	vec3 od = (vec3(m) + air_r.rgb * exp(-max(hm, 0.0) * 0.00013)) * d * (1.0 - 0.9 * in_tunnel(iv[3].xyz + r * d)); T = exp(-od);
	vec3 c = min(sky_knee(textureLod(haze_tex, vec2(atan(r.x, -r.z) * 0.15915494, 0.5 - asin(clamp(r.y, 0.012, 0.6)) * 0.31830989), 5.0).rgb, haze_p.w), vec3(2.2)) * haze_p.y; if (fog_b.z > 0.00001) { float ux = atan(r.x, -r.z) * 0.15915494; c = min(sky_knee((textureLod(haze_tex, vec2(ux - 0.021, 0.48), 6.0).rgb + textureLod(haze_tex, vec2(ux + 0.021, 0.48), 6.0).rgb + textureLod(haze_tex, vec2(ux, 0.47), 7.0).rgb) / 3.0, haze_p.w), vec3(2.2)) * haze_p.y; }
	float mu = max(dot(r, sun_dir), 0.0); c *= 1.0 + 0.55 * land_on * pow(mu, 6.0) * smoothstep(0.0, 0.12, m * d);   // mist glows towards the sun
	vec3 oc = c * (vec3(1.0) - T); if (storm_q.x + fog_b.z > 0.00001) { vec4 vl = veils(iv[3].xyz, r, d * (1.0 - in_tunnel(iv[3].xyz + r * d)), c); T *= vl.a; oc = oc * vl.a + vl.rgb; } return vec4(oc, T.g);
}
vec4 haze(vec3 v, mat4 iv) { vec3 T; return haze_t(v, iv, T); }
#ifdef AIRY
varying float v_air;
#define AIR_(x) v_air = x;
#else
#define AIR_(x)
#endif
#define HAZE if (winter.x > 0.01) { vec3 wp_ = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; if (in_tunnel(wp_) < 0.5) snow_cap(ALBEDO, ROUGHNESS, METALLIC, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, wp_); } vec3 hT_; vec4 hz_ = haze_t(VERTEX, INV_VIEW_MATRIX, hT_); if (scr_w.w > 0.01) EMISSION += ALBEDO * scr_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); ALBEDO *= hT_; SPECULAR *= sqrt(hz_.w) * smoothstep(0.0, 0.10, hz_.w); RADIANCE.rgb *= hT_; EMISSION = EMISSION * hT_ + hz_.rgb; AIR_(hz_.w)
#ifdef NO_CANOPY
const float CANOPY = 0.0;
#else
const float CANOPY = 0.62;
#endif
global uniform sampler2D land_h : filter_linear, repeat_disable;
global uniform sampler2D land_lampm : filter_linear, repeat_disable;
vec3 land_amb(vec3 wp, vec3 n) {
	vec4 v = textureLod(land_vis, wp.xz * 0.0001220703125 + 0.5, 0.0); vec3 b = vec3(v.x * 2.0 - 1.0, 0.0, v.y * 2.0 - 1.0); b.y = sqrt(max(1.0 - dot(b.xz, b.xz), 0.05)); vec3 q = normalize(n + b * 0.55 * (1.0 - v.z));
	float k = 0.5 + 0.5 * q.y; vec3 e = (land_up * (k * (1.0 + land_dir.w * dot(q, land_dir.xyz)))) * v.z * (1.0 - CANOPY * v.w) + land_gnd * ((1.0 - k) * (0.35 + 0.65 * v.z) + 0.16 * (1.0 - v.z)) * (1.0 - 0.5 * CANOPY * v.w);
	if (night > 0.3) { vec2 lu = wp.xz * 0.0001220703125 + 0.5; float l = textureLod(land_lampm, lu, 0.0).r; if (l > 0.02) e += LAMP_COL * (l * l * 2.6 * (night - 0.2) * (0.55 + 0.45 * n.y) * exp(-abs(wp.y - (textureLod(land_h, lu, 0.0).r * 1600.0 - 150.0)) * 0.10) / max(gi_gain, 0.1)); }
	if (storm_q.w > 0.01) e = mix(e, storm_c.rgb * (0.42 + 0.14 * n.y) / max(gi_gain, 0.1), storm_q.w * 0.85);
	return mix(e, land_lamp * (0.55 + 0.45 * abs(n.y)), land_tunnel(wp));
}
vec3 gi_vertex(int off, int id) { int i = off + id; return texelFetch(gi_vert, ivec2(i % 2048, i / 2048), 0).rgb * gi_gain; }
vec3 gi_ground_at(vec3 wp) { if (land_on > 0.5) return land_amb(wp, vec3(0.0, 1.0, 0.0)) * gi_gain; return texture(gi_ground, wp.xz / 2200.0 + 0.5).rgb * gi_gain; }
vec3 gi_ground_lod(vec3 wp, float l) { if (land_on > 0.5) return land_amb(wp, vec3(0.0, 1.0, 0.0)) * gi_gain; return textureLod(gi_ground, wp.xz / 2200.0 + 0.5, l).rgb * gi_gain; }
vec3 gi_cube(vec3 wp, vec3 n) {
	if (land_on > 0.5) return land_amb(wp, n) * gi_gain;
	vec2 uv = wp.xz / 2200.0 + 0.5; vec3 q = n * n;
	return (textureLod(gi_probe, vec3(uv, n.x > 0.0 ? 0.0 : 1.0), 0.0).rgb * q.x + textureLod(gi_probe, vec3(uv, n.y > 0.0 ? 2.0 : 3.0), 0.0).rgb * q.y + textureLod(gi_probe, vec3(uv, n.z > 0.0 ? 4.0 : 5.0), 0.0).rgb * q.z) * gi_gain;
}
vec2 oct_uv(vec3 d) { d /= abs(d.x) + abs(d.y) + abs(d.z); vec2 e = d.xz; if (d.y < 0.0) e = (1.0 - abs(d.zx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.z >= 0.0 ? 1.0 : -1.0); return (e * 0.5 + 0.5) * 0.9921875 + 0.00390625; }
vec3 stormy(vec3 c) { return storm_q.w > 0.01 ? mix(c, storm_c.rgb * 0.75, storm_q.w * 0.9) : c; }
vec3 gi_reflect(vec3 dir, float rough) { vec2 uv = oct_uv(dir); float l = rough * 6.0; return stormy(sky_knee(mix(textureLod(gi_refl, vec3(uv, gi_rp.x), l).rgb, textureLod(gi_refl, vec3(uv, gi_rp.y), l).rgb, gi_rp.z) * gi_gain, haze_p.w * haze_p.y * 3.0)); }
// local reflection: the ray is followed to a street sized bubble around each probe, so shop windows and lamps stay where they are
vec3 bubble(vec3 p, vec3 d, vec3 c) { vec3 l = p - c; float r = length(l); vec3 m = l * min(1.0, 25.0 / max(r, 0.001)); float b = dot(m, d), q = dot(m, m) - 676.0; return mix(m + d * (-b + sqrt(max(b * b - q, 0.0))), d * 26.0, smoothstep(16.0, 44.0, r)); }
vec3 gi_reflect_local(vec3 p, vec3 dir, float rough) { float l = rough * 6.0; return stormy(sky_knee(mix(textureLod(gi_refl, vec3(oct_uv(bubble(p, dir, gi_pa.xyz)), gi_rp.x), l).rgb, textureLod(gi_refl, vec3(oct_uv(bubble(p, dir, gi_pb.xyz)), gi_rp.y), l).rgb, gi_rp.z) * gi_gain, haze_p.w * haze_p.y * 3.0)); }
global uniform sampler2D land_ix : filter_nearest, repeat_disable; global uniform sampler2D land_tiles : filter_linear, repeat_disable; global uniform float land_rows;   // shade of trees and rocks: 25 cm tiles beside the roads
/// shade of the woods at a point, from the ground up to a few metres
float land_shade(vec3 p, vec2 uv, float coarse) {
#ifndef NO_CANOPY
	float up = clamp(p.y - (textureLod(land_h, uv, 0.0).r * 1600.0 - 150.0), 0.0, 5.0); p.xz -= sun_dir.xz * (up / max(sun_dir.y, 0.12));
#endif
	vec2 t = (p.xz + 4096.0) / 31.0; vec2 e = texelFetch(land_ix, ivec2(clamp(floor(t), vec2(0.0), vec2(264.0))), 0).rg; int id = int(e.r * 255.0 + 0.5) + int(e.g * 255.0 + 0.5) * 256;
	if (id == 65535) return coarse; if (id == 65534) return 1.0;
	return textureLod(land_tiles, (vec2(float(id & 63), float(id >> 6)) * 128.0 + 2.0 + fract(t) * 124.0) / vec2(8192.0, land_rows * 128.0), 0.0).r;
}
global uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable; global uniform vec4 cloud_p;   // drifting shade of the clouds: offset, scale, strength
float cloud_shade(vec3 wp) { if (cloud_p.w < 0.01) return 1.0; vec2 q = (wp.xz - sun_dir.xz * (wp.y / max(sun_dir.y, 0.15))) * cloud_p.z + cloud_p.xy; return 1.0 - cloud_p.w * textureLod(cloud_tex, q, 0.0).r; }
float sun_static(vec3 wp, vec3 n) {
	float co = 1.0;
	if (land_on > 0.5) {
		vec2 uv = wp.xz * 0.0001220703125 + 0.5; vec2 s = textureLod(land_sun, uv, 0.0).rg; co = smoothstep(0.12, 0.88, s.r) * (1.0 - land_tunnel(wp));
#ifndef TREE_LIT
		if (co > 0.0) co *= land_shade(wp, uv, s.g);
#endif
		return co * cloud_shade(wp);
	}
	if (sun_par.x < 0.5 || gi_rp.w < 0.5 || co <= 0.0) return co;
	vec3 p = (sun_mat * vec4(wp + n * sun_par.z, 1.0)).xyz; if (p.x < 0.002 || p.y < 0.002 || p.x > 0.998 || p.y > 0.998) return co;
	float inv = sun_par.w; vec2 q = p.xy / inv - 0.5; vec2 f = fract(q); vec2 b = (floor(q) + 0.5) * inv; float z = p.z - sun_par.y;
	vec4 a = step(vec4(z), textureGather(sun_map, b + vec2(-0.5, -0.5) * inv)); vec4 c = step(vec4(z), textureGather(sun_map, b + vec2(1.5, -0.5) * inv));
	vec4 d = step(vec4(z), textureGather(sun_map, b + vec2(-0.5, 1.5) * inv)); vec4 e = step(vec4(z), textureGather(sun_map, b + vec2(1.5, 1.5) * inv));
	// gather order: (0,1) (1,1) (1,0) (0,0)
	vec4 wx = vec4(1.0 - f.x, 1.0, 1.0, f.x); vec4 wy = vec4(1.0 - f.y, 1.0, 1.0, f.y);
	float r0 = a.w * wx.x + a.z * wx.y + c.w * wx.z + c.z * wx.w; float r1 = a.x * wx.x + a.y * wx.y + c.x * wx.z + c.y * wx.w;
	float r2 = d.w * wx.x + d.z * wx.y + e.w * wx.z + e.z * wx.w; float r3 = d.x * wx.x + d.y * wx.y + e.x * wx.z + e.y * wx.w;
	return min((r0 * wy.x + r1 * wy.y + r2 * wy.z + r3 * wy.w) / 9.0, co);
}
