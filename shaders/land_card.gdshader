shader_type spatial;
render_mode cull_disabled, world_vertex_coords, skip_vertex_transform, alpha_to_coverage;
#define LEAF_LIGHT
#define AIRY
#include "lit.gdshaderinc"
// meadow further out: photographs of scanned grass on crossed cards, sharing height, colour and wind with the blades
uniform sampler2D card : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D cardn : filter_linear_mipmap, repeat_disable; varying vec2 cuv; varying vec3 crt;
// living grass and ripe grain: tufts follow the viewer, height and mask come from the land's own maps
uniform sampler2D veg : hint_default_black, filter_nearest, repeat_disable; uniform sampler2D vegl : hint_default_black, filter_linear, repeat_disable; uniform sampler2D ctrl : hint_default_black, filter_linear, repeat_disable; uniform sampler2D nrm_t : hint_default_white, filter_linear, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 cam; uniform float tile = 60.0; uniform vec2 fade = vec2(18.0, 28.0); uniform vec2 inner = vec2(-2.0, -1.0); uniform float big = 1.0; uniform float dryland = 0.0;
varying vec3 wp; varying float hh; varying vec3 tint; varying vec3 vn; varying float ripe; varying float dn;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec2 p = o.xz + tile * round((cam.xz - o.xz) / tile); vec2 uv = (p + 4096.0) / 8192.0; float dist = distance(p, CAMERA_POSITION_WORLD.xz); float g = textureLod(vegl, uv, 0.0).a; float h1 = hash21(p), h2 = hash21(p.yx + 3.1);
	vec2 nx = textureLod(nrm_t, uv, 0.0).rg * 2.0 - 1.0; vec3 gn = normalize(vec3(nx.x, sqrt(max(1.0 - dot(nx, nx), 0.05)), nx.y)); dn = smoothstep(0.18, 0.55, g);
	float vis = g * smoothstep(mix(0.44, 0.80, dryland), mix(0.66, 0.92, dryland), gn.y + h2 * 0.06) * (1.0 - smoothstep(fade.x, fade.y, dist + h1 * 4.0)) * smoothstep(inner.x, inner.y, dist + h2 * 3.0);
	if (vis < 0.15 || g < 0.27 + 0.16 * h2) { wp = vec3(0.0); hh = 0.0; tint = vec3(0.0); vn = vec3(0.0, 1.0, 0.0); ripe = 0.0; VERTEX = vec3(0.0); NORMAL = vn; POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		vec3 n = textureLod(noise_tex, p * 0.0085, 0.0).rgb, n2 = textureLod(noise_tex, p * 0.063, 0.0).rgb, n3 = textureLod(noise_tex, p * 0.0013, 0.0).rgb; vec4 k = textureLod(ctrl, uv, 0.0); vec4 v0 = textureLod(veg, uv, 0.0); float kd = floor(v0.r * 5.1 + 0.25); ripe = step(0.35, v0.g) * step(0.5, kd) * step(kd, 1.5);
		vec4 lf = textureLod(vegl, uv, 0.0); float y = textureLod(land_h, uv, 0.0).r * 1600.0 - 150.0 + (lf.g < 0.02 ? lf.b * 3.0 : 0.0); float s = mix(mix(0.45, 1.45, n.g) * mix(0.65, 1.30, n2.r), 1.9 + 0.3 * h1, ripe) * min(vis * 1.6, 1.0) * mix(0.75, 1.15, h1); s *= 1.0 - 0.55 * winter.x; s = max(s, mix(0.72, 1.0, h1) * min(vis * 2.2, 1.0));
		vec3 v = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz; hh = UV.y; float gust = textureLod(noise_tex, p * 0.012 + TIME * vec2(0.031, 0.023), 0.0).r; float w = sin(TIME * 2.1 + p.x * 0.35 + p.y * 0.27) * 0.35 + sin(TIME * 5.3 + p.x * 1.1) * 0.15 + (gust - 0.35) * 2.2; v.xz *= big * mix(1.0, 0.6, ripe); if (dryland > 0.5) { v.xz *= 0.62; v.y *= 1.25; } v.xz += vec2(0.13, 0.08) * w * hh * hh * (1.0 + rain_amount); 
		wp = vec3(p.x, y - 0.03, p.y) + v * vec3(s, s, s); wp.y -= dot(v.xz * s, gn.xz) / max(gn.y, 0.4);
		float moist = clamp(k.a + (n.r - 0.5) * 0.50 + (n2.g - 0.5) * 0.30 + (n3.b - 0.5) * 0.5, 0.0, 1.0); float dry = 1.0 - smoothstep(0.30, 0.58, moist), lush = smoothstep(0.55, 0.85, moist);
		tint = mix(vec3(0.088, 0.128, 0.032), vec3(0.260, 0.215, 0.092), clamp(dry * 0.85 + step(0.86, h2) * 0.5, 0.0, 1.0)); tint = mix(tint, vec3(0.060, 0.120, 0.024), lush * 0.7) * mix(0.75, 1.25, h1); tint = mix(tint, mix(vec3(0.40, 0.285, 0.105), vec3(0.50, 0.37, 0.15), h1), ripe); tint = mix(tint, tint * vec3(0.72, 0.85, 0.75), smoothstep(0.3, 0.7, k.g));
		if (dryland > 0.5) tint = mix(mix(vec3(0.335, 0.265, 0.140), vec3(0.240, 0.215, 0.120), h2), vec3(0.135, 0.150, 0.062), smoothstep(0.55, 0.95, g) * (0.35 + 0.65 * h1)) * mix(0.78, 1.18, n2.r); float q = n2.b * 0.7 + h1 * 0.3; float row = g < 0.66 ? (h2 > 0.72 ? 1.0 : 0.0) : (q < 0.36 ? 0.0 : (q < 0.56 ? 1.0 : (n.b > 0.50 && dry < 0.6 ? 3.0 : 2.0))); if (dryland > 0.5) row = h2 > 0.5 ? 1.0 : 2.0; else if (k.g > 0.5) row = min(row, 1.0); float col = floor(fract(h1 * 7.31 + UV2.x * 0.37) * 4.0); cuv = vec2((col + clamp(UV.x, 0.008, 0.992)) * 0.25, (row + 1.0 - clamp(UV.y, 0.008, 0.992)) * 0.25); crt = normalize((MODEL_MATRIX * vec4(NORMAL.z, 0.0, -NORMAL.x, 0.0)).xyz);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; vn = normalize(gn + v * vec3(0.35, 0.1, 0.35)); NORMAL = normalize((VIEW_MATRIX * vec4(vn, 0.0)).xyz);
	}
}
void fragment() {
	vec4 t = texture(card, cuv); vec4 tn = texture(cardn, cuv); float mip = max(textureQueryLod(card, cuv).y, 0.0); ALPHA = clamp(t.a * (1.0 + mip * 0.30), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.40; ALPHA_ANTIALIASING_EDGE = 0.30; ALPHA_TEXTURE_COORDINATE = cuv * vec2(textureSize(card, 0));
	vec3 n = normalize(vn + crt * (tn.r * 2.0 - 1.0) * 0.55); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); vec3 rel = t.rgb / vec3(0.1196, 0.1215, 0.0463); vec3 c = tint * mix(vec3(dot(rel, vec3(0.3, 0.6, 0.1))), rel, mix(0.75, 0.12, dryland)) * mix(mix(1.12, 0.80, dn), 1.45, hh) * mix(0.72, 1.12, tn.b); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.62, night)); ALBEDO = min(c, vec3(0.75)) * (1.0 - 0.25 * wetness); ROUGHNESS = mix(0.62, 0.35, wetness); SPECULAR = 0.14; BACKLIGHT = c * vec3(1.0, 1.0, 0.55) * 0.75;
	vec3 e = gi_cube(wp, n); IRRADIANCE = vec4(e * mix(mix(0.90, 0.45, dn), 1.05, hh), 1.0); RADIANCE = vec4(e * 0.25 * hh, 0.9); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * mix(0.80, 1.15, hh);
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
