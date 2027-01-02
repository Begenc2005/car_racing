shader_type spatial;
render_mode cull_disabled, world_vertex_coords, skip_vertex_transform;
#define SNOWK 0.0
#define LEAF_LIGHT
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D hmap : filter_nearest, repeat_disable; uniform sampler2D hcity : filter_nearest, repeat_disable;   // open land (1.25 m cells) and lawns, medians and parks in town (0.5 m cells)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 cam; uniform float tile = 90.0; uniform float fade0 = 30.0;
varying vec3 wp; varying float hh; varying vec3 tint; varying vec3 vn;
float th(ivec2 i, bool c) { return c ? texelFetch(hcity, clamp(i, ivec2(0), ivec2(2559, 2079)), 0).r : texelFetch(hmap, clamp(i, ivec2(0), ivec2(1679)), 0).r; }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec2 p = o.xz + tile * round((cam.xz - o.xz) / tile); bool city = false; vec2 gc = (p + 620.0) * 2.0; if (all(greaterThan(gc, vec2(2.0))) && all(lessThan(gc, vec2(2556.0, 2076.0)))) city = th(ivec2(gc), true) > -500.0; vec2 g = city ? gc : (p + 1050.0) / 1.25; ivec2 i = ivec2(floor(g)); vec2 f = g - floor(g);
	float a = th(i, city), b = th(i + ivec2(1, 0), city), c = th(i + ivec2(0, 1), city), d = th(i + ivec2(1, 1), city); float ok = step(-500.0, min(min(a, b), min(c, d))); float y = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
	vec3 n = texture(noise_tex, p * 0.021).rgb; vec3 n2 = texture(noise_tex, p * 0.13).rgb; float dist = distance(p, cam.xz); float s = ok * (1.0 - smoothstep(fade0, tile * 0.48, dist)) * (city ? mix(0.42, 0.72, n2.r) : mix(0.45, 1.35, n.g) * mix(0.7, 1.25, n2.r));
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz; hh = UV.y; float w = sin(TIME * 2.1 + p.x * 0.35 + p.y * 0.27) * 0.5 + sin(TIME * 5.3 + p.x * 1.1) * 0.22; v.xz += vec2(0.13, 0.08) * w * hh * hh * (1.0 + rain_amount);
	wp = vec3(p.x, y - 0.04, p.y) + v * s * vec3(1.0, 1.0, 1.0); tint = mix(vec3(0.108, 0.138, 0.040), vec3(0.195, 0.186, 0.076), clamp(n.r * 0.9 + n2.g * 0.3 - 0.1, 0.0, 1.0)) * mix(0.8, 1.2, fract(p.x * 7.13 + p.y * 3.7)); if (city) tint = mix(tint, vec3(0.068, 0.108, 0.034), 0.75);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + v * 0.25), 0.0)).xyz);
	vn = NORMAL; if (s < 0.02) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	NORMAL = normalize(vn); vec3 c = mix(vec3(dot(tint, vec3(0.3, 0.6, 0.1))) * vec3(1.05, 1.0, 0.86), tint, 0.78) * mix(0.62, 1.35, hh); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.62, night)); ALBEDO = c * (1.0 - 0.25 * wetness); ROUGHNESS = mix(0.75, 0.4, wetness); SPECULAR = 0.10; BACKLIGHT = c * 0.55; AO = mix(0.6, 1.0, hh); AO_LIGHT_AFFECT = 0.3;
	vec3 gE = gi_ground_at(wp); IRRADIANCE = vec4(gE * mix(0.6, 1.0, hh), 1.0); RADIANCE = vec4(gE * 0.25 * hh, 1.0); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0));
	HAZE BACKLIGHT *= hz_.w;
}

#include "light.gdshaderinc"
