shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
// Window shader: frames, mullions, spandrels and photographic interiors projected into a virtual room behind the pane.
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2DArray rooms : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform float day_gain = 0.20;
varying vec3 wpos; varying flat vec4 inf; varying vec3 wn; varying vec3 gi;
instance uniform int gi_off = 0;
void vertex() { gi = gi_vertex(gi_off, VERTEX_ID); wpos = VERTEX; inf = COLOR; wn = NORMAL; TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = vec3(0.0, 1.0, 0.0); }
vec3 fcol(int s) {
	if (s == 10 || s == 21) return vec3(0.72, 0.71, 0.68);
	if (s == 11) return vec3(0.03, 0.055, 0.045);
	if (s == 12) return vec3(0.13, 0.065, 0.03);
	if (s >= 40 && s < 60) return s == 43 ? vec3(0.12, 0.09, 0.06) : vec3(0.23, 0.24, 0.25);
	return vec3(0.022, 0.023, 0.025);
}
vec3 gtint(int s) {
	if (s == 40) return vec3(0.55, 0.75, 0.95); if (s == 41) return vec3(0.65, 0.72, 0.75); if (s == 42) return vec3(0.5, 0.8, 0.72);
	if (s == 43) return vec3(0.9, 0.72, 0.5); if (s == 44) return vec3(0.35, 0.4, 0.47); return vec3(0.92, 0.95, 0.95);
}
void fragment() {
	int sty = int(inf.g * 255.0 + 0.5); int room = int(inf.b * 255.0 + 0.5); float seed = inf.r;
	vec2 cs = UV2; vec2 cell = floor(UV / cs + 1e-4); vec2 f = UV - cell * cs;
	float dist = length(VERTEX); vec2 px = fwidth(UV) + 1e-5;
	bool curtain = sty >= 40 && sty < 60; bool shop = sty >= 60;
	// ---- frame mask
	float ft = curtain ? 0.035 : (shop ? 0.055 : 0.065);
	vec2 e = min(f, cs - f); float fr = max(1.0 - smoothstep(ft - px.x, ft + px.x, e.x), 1.0 - smoothstep(ft - px.y, ft + px.y, e.y));
	float bars = 0.0; float sp = 0.0;
	if (sty < 20) { bars = 1.0 - smoothstep(0.028 - px.x, 0.028 + px.x, abs(f.x - cs.x * 0.5)); bars = max(bars, 1.0 - smoothstep(0.025 - px.y, 0.025 + px.y, abs(f.y - cs.y * 0.68))); }
	else if (sty < 40) { float n = sty == 21 ? 3.0 : 2.0; float w = cs.x / n; float q = abs(fract(f.x / w) - 0.5) * w; bars = 1.0 - smoothstep(0.03 - px.x, 0.03 + px.x, w * 0.5 - q); }
	else if (shop) { float n = max(1.0, floor(cs.x / 1.7 + 0.5)); float w = cs.x / n; float q = abs(fract(f.x / w) - 0.5) * w; bars = 1.0 - smoothstep(0.022 - px.x, 0.022 + px.x, w * 0.5 - q); }
	else { sp = 1.0 - smoothstep(0.85 - px.y, 0.85 + px.y, f.y); bars = 1.0 - smoothstep(0.022 - px.y, 0.022 + px.y, abs(f.y - 0.85)); }
	float frame = clamp(max(fr, bars), 0.0, 1.0);
	// ---- interior
	vec3 dir = normalize(VERTEX);
	vec3 td = vec3(dot(dir, TANGENT), dot(dir, BINORMAL), dot(dir, -NORMAL)); td.z = max(td.z, 0.02);
	float ru = curtain ? cs.x * ceil(4.6 / cs.x) : cs.x; float rid = floor(UV.x / ru + 1e-4); vec2 rc = vec2(curtain ? rid : cell.x, cell.y);
	float h = hash21(rc * 17.13 + seed * 911.7 + 3.1); float h2 = fract(h * 57.31); float h3 = fract(h * 173.7);
	float mx = curtain ? 0.0 : (shop ? 0.3 : 1.1); float sill = curtain ? 0.0 : (shop ? 0.4 : 0.75);
	vec3 bx = vec3(ru + 2.0 * mx, max(cs.y + sill + 0.25, 2.7), shop ? 7.5 : 4.6 + h2 * 1.6);
	vec3 p = vec3((curtain ? UV.x - rid * ru : f.x) + mx, f.y + sill, 0.0);
	vec3 inv = 1.0 / (td + vec3(1e-4)); vec3 tm = max(-p * inv, (bx - p) * inv); float t = min(min(tm.x, tm.y), tm.z);
	vec3 hit = p + td * t; vec3 q = (hit - vec3(bx.x * 0.5, 1.45, bx.z * 0.5)) / (bx * 0.5); q.y *= 0.62 * bx.y / 2.7;
	vec3 d = normalize(q); vec2 euv = vec2(atan(d.x, d.z) * 0.15915494 + floor(h3 * 4.0) * 0.25, acos(clamp(d.y, -1.0, 1.0)) * 0.31830989);
	int lay = room; if (room >= 9 && room < 14) lay = 9 + int(h2 * 4.99); else if (curtain) lay = h3 > 0.35 ? 14 : (h2 > 0.5 ? 15 : 5);
	vec3 rm = textureLod(rooms, vec3(euv, float(lay)), clamp(log2(dist * 0.035), 0.0, 5.0)).rgb;
	rm *= mix(1.15, 0.45, clamp(hit.z / bx.z, 0.0, 1.0));
	// curtains and blinds
	if (!shop) {
		float cv = curtain ? step(cs.y - (h2 * h2 * 1.9), f.y) * step(0.45, h3) : max(step(f.x, cs.x * (h2 * 0.42)), step(cs.x * (1.0 - fract(h * 91.7) * 0.42), f.x)) * step(0.25, h3);
		float pat = curtain ? 0.75 + 0.25 * step(0.35, fract(f.y * 14.0)) * step(dist, 45.0) : 0.72 + 0.28 * sin(f.x * 46.0 + h * 40.0);
		rm = mix(rm, vec3(0.62, 0.59, 0.53) * pat * (curtain ? 0.8 : 0.9), cv * 0.92);
	}
	float plit = shop ? 0.93 : (curtain ? 0.42 : 0.52);
	float lit = step(fract(h * 311.9 + 0.17), plit);
	vec3 warm = mix(vec3(1.0, 0.74, 0.46), vec3(0.92, 0.96, 1.0), curtain ? step(0.3, h2) : step(0.82, h2));
	vec3 nightc = rm * warm * lit * (shop ? 1.9 : (0.55 + 0.9 * h3)) + rm * 0.012;
	vec3 dayc = rm * (gi * (shop ? 0.42 : 0.34) + warm * lit * (shop ? 0.55 : 0.12));
	vec3 inside = mix(dayc, nightc, night) * gtint(sty);
	// ---- combine
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float fres = 0.05 + 0.95 * pow(1.0 - ndv, 5.0);
	vec2 tilt = (vec2(hash21(cell + seed * 31.0), hash21(cell * 1.7 + seed * 77.0)) - 0.5) * 0.016;
	vec3 n = normalize(NORMAL + TANGENT * tilt.x + BINORMAL * tilt.y);
	vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(dir, n), 0.0)).xyz;
	float open = smoothstep(-0.02, 0.5, rw.y + (wpos.y - 14.0) * 0.007);
	float g = 1.0 - max(frame, sp);
	vec3 fc = mix(fcol(sty), gtint(sty) * 0.05, sp * (1.0 - frame));
	ALBEDO = mix(fc, vec3(0.012), g);
	NORMAL = n;
	METALLIC = mix(curtain ? 0.6 * frame : 0.0, 0.0, g);
	ROUGHNESS = mix(mix(0.42, 0.10, sp * (1.0 - frame)), 0.035, g);
	SPECULAR = mix(0.5, curtain ? 1.0 : 0.75, g);
	v_sun = sun_static(wpos, wn); IRRADIANCE = vec4(gi, 1.0); RADIANCE = vec4(gi * mix(0.32, 0.5, night), (1.0 - open) * 0.92);
	EMISSION = inside * g * (1.0 - fres);
	HAZE
}

#include "light.gdshaderinc"
