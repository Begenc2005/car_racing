shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never, shadows_disabled, unshaded;
#define NO_CANOPY
#include "lit.gdshaderinc"
// windows from inside: faint tint and dust, the dashboard mirrored in the windscreen, drops that run and the sector that the wipers clear
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 w0 = vec4(0.0); uniform vec4 w1 = vec4(0.0);      // wiper: pivot xy, inner and outer radius
uniform vec4 s0 = vec4(0.0); uniform vec4 s1 = vec4(0.0);      // sector: first and last angle, angle now, direction
uniform float wipe_t = 99.0; uniform float wipe_p = 1.0; uniform float wiping = 0.0; uniform float drops = 0.0; uniform float speed = 0.0; uniform vec3 mirror_c = vec3(0.01);
varying vec3 wp; varying vec3 wn; varying float fr; varying vec2 q;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; fr = COLOR.r; q = UV; }
vec3 h3(vec2 p) { vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); a += dot(a, a.yxz + 33.33); return fract((a.xxy + a.yzz) * a.zyx); }
// seconds since the blade went over this point, as a share of a full cycle; 1 where no blade comes
float since(vec2 p, vec4 w, vec4 s) { vec2 d = p - w.xy; float l = length(d); if (l < w.z || l > w.w) return 1.0; float a = degrees(atan(d.x, d.y)); float lo = min(s.x, s.y), hi = max(s.x, s.y); if (a < lo || a > hi) return 1.0; float f = (a - s.x) / (s.y - s.x), n = s.z; float e = smoothstep(0.0, 0.012, min(l - w.z, w.w - l)); float t = s.w > 0.0 ? (f < n ? (n - f) * 0.5 : 1.0 - (f - n) * 0.5 - n * 0.0) : (f > n ? (f - n) * 0.5 : (n + f) * 0.5); return mix(1.0, clamp(t, 0.0, 1.0), e); }
// one layer of round drops: returns slope and cover
vec3 layer(vec2 p, float cell, float dens, float age, float t) { vec2 c = floor(p / cell); vec3 o = vec3(0.0); for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) { vec2 i = c + vec2(float(x), float(y)); vec3 h = h3(i); float born = h.z; if (h.x * 0.999 > dens * smoothstep(born * 0.7, born * 0.7 + 0.25, age)) continue; vec2 m = (i + 0.2 + 0.6 * h.yz) * cell; float r = cell * (0.12 + 0.30 * h.y * h.y); vec2 d = p - m; d.y *= 0.86; float l = length(d) / r; if (l < 1.0) { float z = sqrt(1.0 - l * l); o = vec3(d / r * (0.35 + 0.65 * l), smoothstep(1.0, 0.72, l)); } } return o; }
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 n = normalize(wn); float f = pow(1.0 - clamp(abs(dot(v, n)), 0.0, 1.0), 5.0); vec3 col = vec3(0.0); float al = 0.0;
	float sunb = pow(max(dot(v, sun_dir), 0.0), 24.0); float dust = texture(noise_tex, q * 3.1).r * texture(noise_tex, q * 17.0 + 0.3).g; float clean = fr > 0.5 && wiping > -0.5 ? min(since(q, w0, vec4(s0.xy, 0.5, 1.0)), since(q, w1, vec4(s1.xy, 0.5, 1.0))) : 1.0; float film = mix(0.62, 1.0, step(0.99, clean)) * (0.35 + 1.3 * dust);
	vec3 veil = sun_color.rgb * (0.0016 + 0.020 * sunb) * film * sun_static(wp, vec3(0.0, 1.0, 0.0)) * (1.0 - 0.7 * wetness) + gi_cube(wp, vec3(0.0, 1.0, 0.0)) * 0.0035 * film; vec3 mir = fr > 0.5 ? mirror_c * (0.04 + 0.96 * f) * 1.3 : vec3(0.0);
	float tint = fr > 0.5 ? 0.06 : 0.09; col = veil + mir; al = tint;
	if (drops > 0.01) {
		float age = 1.0; if (fr > 0.5 && wiping > 0.5) { age = min(since(q, w0, s0), since(q, w1, s1)); } vec2 p = q; float run = clamp(speed / 30.0, 0.0, 1.0); p.y -= TIME * 0.0; float a2 = smoothstep(0.0, 0.9, age);
		vec3 d = layer(p, 0.0065, 0.55 * drops, a2, 0.0); vec3 d2 = layer(p * 1.0 + 3.3, 0.0165, 0.42 * drops, a2 * 0.9, 0.0); if (d2.z > d.z) d = d2;
		// drops that the wind pushes up the glass (down when the car stands)
		float vy = mix(-0.05, 0.42, run); vec2 g = vec2(q.x / 0.030, 0.0); float ci = floor(g.x); vec3 h = h3(vec2(ci, 7.0)); float yy = q.y - TIME * vy * (0.5 + h.y) + h.x * 3.0; float cy = floor(yy / 0.34); vec3 hh = h3(vec2(ci, cy)); if (hh.z < 0.75 * drops && a2 > 0.15) { float mx = (ci + 0.25 + 0.5 * hh.x) * 0.030 + 0.0035 * sin(q.y * 55.0 + hh.y * 9.0); vec2 e = vec2(q.x - mx, (yy - (cy + 0.5) * 0.34)); float r = 0.0026 + 0.0022 * hh.y; float l = length(e * vec2(1.0, 0.8)) / r; if (l < 1.0) d = vec3(e / r, smoothstep(1.0, 0.7, l)); else { float tl = e.y * sign(-vy); if (tl > 0.0 && tl < 0.12) { float wd = r * 0.55 * (1.0 - tl / 0.12); float s = abs(e.x) / max(wd, 1e-4); if (s < 1.0) d = vec3(e.x / max(wd, 1e-4) * 0.6, 0.0, smoothstep(1.0, 0.5, s) * 0.6); } } }
		if (d.z > 0.01) { vec2 o = vec2(d.x, d.y) * 0.055; vec3 s = textureLod(scr, clamp(SCREEN_UV + o * vec2(-1.0, 1.0), 0.002, 0.998), 2.0).rgb; float rim = dot(d.xy, d.xy); float glint = pow(max(dot(normalize(vec3(d.xy, 0.5)), normalize(vec3(-0.35, 0.65, 0.6))), 0.0), 30.0); vec3 c = s * (1.06 - 0.50 * rim * rim) + gi_cube(wp, vec3(0.0, 1.0, 0.0)) * 0.10 * glint; col = mix(col, c, d.z); al = mix(al, 1.0, d.z * 0.96); }
		else { vec3 s = textureLod(scr, SCREEN_UV, 1.6 * a2).rgb; col = mix(col, s, 0.35 * a2 * drops); al = mix(al, 1.0, 0.35 * a2 * drops); }
	}
	if (drops > 0.01) {      // falling rain behind the glass: three curtains at different distance, leaning the faster the car goes
		float az = atan(v.x, -v.z), st = 0.0; for (int i = 0; i < 3; i++) { float fi = float(i); float sc = 26.0 + fi * 23.0; float lean = v.y * 0.0; vec2 g = vec2((az + lean) * sc + fi * 7.3, v.y * (2.1 + fi * 0.9) + TIME * (3.4 - fi * 0.6) + texture(noise_tex, vec2(floor(az * sc + fi * 7.3) * 0.137, fi * 0.31)).r * 9.0); float cx = abs(fract(g.x) - 0.5); float len = smoothstep(0.62, 0.9, texture(noise_tex, vec2(floor(g.x) * 0.0137 + 0.2, g.y * 0.11)).g); st += (1.0 - smoothstep(0.02, 0.07 + fi * 0.05, cx)) * len * (0.30 - fi * 0.06); }
		vec3 sk = gi_cube(wp, vec3(0.0, 1.0, 0.0)) * 0.30; col = mix(col, sk, clamp(st * drops, 0.0, 0.5)); al = max(al, clamp(st * drops, 0.0, 0.5)); }
	ALBEDO = al > 0.001 ? col / max(al, 0.001) * (drops > 0.01 ? al : al) / max(al, 0.001) * 1.0 : col; ALPHA = al; if (drops < 0.01) { ALBEDO = col / max(al, 0.02); }
}
