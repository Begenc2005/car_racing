shader_type spatial;
render_mode cull_disabled, world_vertex_coords, skip_vertex_transform;
#define SNOWK 0.0
#define LEAF_LIGHT
#define AIRY
#include "lit.gdshaderinc"
// living grass and ripe grain: tufts follow the viewer, height and mask come from the land's own maps
uniform sampler2D veg : hint_default_black, filter_nearest, repeat_disable; uniform sampler2D vegl : hint_default_black, filter_linear, repeat_disable; uniform sampler2D ctrl : hint_default_black, filter_linear, repeat_disable; uniform sampler2D nrm_t : hint_default_white, filter_linear, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 cam; uniform float tile = 60.0; uniform vec2 fade = vec2(18.0, 28.0); uniform vec2 inner = vec2(-2.0, -1.0); uniform float big = 1.0; uniform float dryland = 0.0;
varying vec3 wp; varying float hh; varying vec3 tint; varying vec3 vn; varying float ripe;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec2 p = o.xz + tile * round((cam.xz - o.xz) / tile); vec2 uv = (p + 4096.0) / 8192.0; float dist = distance(p, CAMERA_POSITION_WORLD.xz); float g = textureLod(vegl, uv, 0.0).a; float h1 = hash21(p), h2 = hash21(p.yx + 3.1);
	float vis = g * (1.0 - smoothstep(fade.x, fade.y, dist + h1 * 4.0)) * smoothstep(inner.x, inner.y, dist + h2 * 3.0);
	if (vis < 0.045 || g < 0.10 + 0.18 * h2) { wp = vec3(0.0); hh = 0.0; tint = vec3(0.0); vn = vec3(0.0, 1.0, 0.0); ripe = 0.0; VERTEX = vec3(0.0); NORMAL = vn; POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		vec3 n = textureLod(noise_tex, p * 0.0085, 0.0).rgb, n2 = textureLod(noise_tex, p * 0.063, 0.0).rgb, n3 = textureLod(noise_tex, p * 0.0013, 0.0).rgb; vec4 k = textureLod(ctrl, uv, 0.0); vec4 v0 = textureLod(veg, uv, 0.0); float kd = floor(v0.r * 5.1 + 0.25); ripe = step(0.35, v0.g) * step(0.5, kd) * step(kd, 1.5);
		vec4 lf = textureLod(vegl, uv, 0.0); float y = textureLod(land_h, uv, 0.0).r * 1600.0 - 150.0 + (lf.g < 0.02 ? lf.b * 3.0 : 0.0); float s = mix(mix(0.62, 1.60, n.g) * mix(0.70, 1.35, n2.r) * mix(1.0, 1.45, step(0.90, h2)), 1.9 + 0.3 * h1, ripe) * min(vis * 1.6, 1.0) * mix(0.70, 1.20, h1); s *= 1.0 - 0.55 * winter.x; vec2 nx = textureLod(nrm_t, uv, 0.0).rg * 2.0 - 1.0; vec3 gn = normalize(vec3(nx.x, sqrt(max(1.0 - dot(nx, nx), 0.05)), nx.y));
		vec3 v = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz; hh = UV.y; float gust = textureLod(noise_tex, p * 0.012 + TIME * vec2(0.031, 0.023), 0.0).r; float w = sin(TIME * 2.1 + p.x * 0.35 + p.y * 0.27) * 0.35 + sin(TIME * 5.3 + p.x * 1.1) * 0.15 + (gust - 0.35) * 2.2; v.xz *= big * mix(1.0, 0.6, ripe); v.xz += vec2(0.13, 0.08) * w * hh * hh * (1.0 + rain_amount); 
		wp = vec3(p.x, y - 0.03, p.y) + v * vec3(s, s, s); wp.y -= dot(v.xz * s, gn.xz) / max(gn.y, 0.4);
		float moist = clamp(k.a + (n.r - 0.5) * 0.50 + (n2.g - 0.5) * 0.30 + (n3.b - 0.5) * 0.5, 0.0, 1.0); float dry = 1.0 - smoothstep(0.30, 0.58, moist), lush = smoothstep(0.55, 0.85, moist);
		float old = clamp(dry * 0.85 + step(0.80, h2) * 0.55, 0.0, 1.0); tint = mix(vec3(0.098, 0.122, 0.036), vec3(0.262, 0.214, 0.100), old); tint = mix(tint, vec3(0.072, 0.108, 0.029), lush * 0.6 * (1.0 - 0.6 * step(0.80, h2))) * mix(0.70, 1.30, h1) * mix(0.78, 1.18, n.g * 0.5 + n2.r * 0.5) * mix(vec3(1.0), vec3(1.10, 1.02, 0.80), smoothstep(0.45, 0.75, n3.r)); tint = mix(tint, mix(vec3(0.40, 0.285, 0.105), vec3(0.50, 0.37, 0.15), h1), ripe); tint = mix(tint, tint * vec3(0.72, 0.85, 0.75), smoothstep(0.3, 0.7, k.g)); if (dryland > 0.5) tint = mix(mix(vec3(0.335, 0.265, 0.140), vec3(0.240, 0.215, 0.120), h2), vec3(0.135, 0.150, 0.062), smoothstep(0.55, 0.95, g) * (0.35 + 0.65 * h1)) * mix(0.78, 1.18, n2.r);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; vn = normalize(gn + v * vec3(0.55, 0.1, 0.55)); NORMAL = normalize((VIEW_MATRIX * vec4(vn, 0.0)).xyz);
	}
}
void fragment() {
	vec3 n = normalize(vn); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); vec3 c = tint * mix(0.34, 1.42, hh) * mix(vec3(1.0), vec3(1.18, 1.02, 0.72), smoothstep(0.65, 1.0, hh) * 0.6); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.62, night)); ALBEDO = c * (1.0 - 0.25 * wetness); ROUGHNESS = mix(0.62, 0.35, wetness); SPECULAR = 0.14; BACKLIGHT = c * vec3(1.0, 1.0, 0.55) * 0.75;
	vec3 e = gi_cube(wp, n); IRRADIANCE = vec4(e * mix(0.45, 1.05, hh), 1.0); RADIANCE = vec4(e * 0.25 * hh, 0.9); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * mix(0.45, 1.0, hh);
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
