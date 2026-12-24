shader_type spatial;
render_mode cull_disabled, world_vertex_coords, skip_vertex_transform;
#define LEAF_LIGHT
#include "lit.gdshaderinc"
uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 cam; uniform float tile = 90.0; uniform float fade0 = 30.0;
varying vec3 wp; varying float hh; varying vec3 tint; varying vec3 vn;
float th(ivec2 i) { return texelFetch(hmap, clamp(i, ivec2(0), ivec2(1679)), 0).r; }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec2 p = o.xz + tile * round((cam.xz - o.xz) / tile); vec2 g = (p + 1050.0) / 1.25; ivec2 i = ivec2(floor(g)); vec2 f = g - floor(g);
	float a = th(i), b = th(i + ivec2(1, 0)), c = th(i + ivec2(0, 1)), d = th(i + ivec2(1, 1)); float ok = step(-500.0, min(min(a, b), min(c, d))); float y = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
	vec3 n = texture(noise_tex, p * 0.021).rgb; vec3 n2 = texture(noise_tex, p * 0.13).rgb; float dist = distance(p, cam.xz); float s = ok * (1.0 - smoothstep(fade0, tile * 0.48, dist)) * mix(0.45, 1.35, n.g) * mix(0.7, 1.25, n2.r);
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz; hh = UV.y; float w = sin(TIME * 2.1 + p.x * 0.35 + p.y * 0.27) * 0.5 + sin(TIME * 5.3 + p.x * 1.1) * 0.22; v.xz += vec2(0.13, 0.08) * w * hh * hh * (1.0 + rain_amount);
	wp = vec3(p.x, y - 0.04, p.y) + v * s * vec3(1.0, 1.0, 1.0); tint = mix(vec3(0.108, 0.138, 0.040), vec3(0.195, 0.186, 0.076), clamp(n.r * 0.9 + n2.g * 0.3 - 0.1, 0.0, 1.0)) * mix(0.8, 1.2, fract(p.x * 7.13 + p.y * 3.7));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + v * 0.25), 0.0)).xyz);
	vn = NORMAL; if (s < 0.02) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	NORMAL = normalize(vn); vec3 c = tint * mix(0.62, 1.35, hh); ALBEDO = c * (1.0 - 0.25 * wetness); ROUGHNESS = mix(0.75, 0.4, wetness); SPECULAR = 0.25; BACKLIGHT = c * 0.55; AO = mix(0.6, 1.0, hh); AO_LIGHT_AFFECT = 0.3;
	IRRADIANCE = vec4(gi_ground_at(wp) * mix(0.6, 1.0, hh), 1.0); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0));
}

#include "light.gdshaderinc"
