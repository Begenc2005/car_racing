shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// dry bunch grass, blade by blade
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float reach = 60.0;
varying vec3 wp; varying vec3 vn; varying vec3 tint; varying float hh;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o, CAMERA_POSITION_WORLD); float h1 = hash21(o.xz * 2.3), h2 = hash21(o.zx * 4.1 + 2.0); float k = 1.0 - smoothstep(reach * 0.70, reach * 0.96, d + h1 * 8.0); hh = UV.y; vec3 v = (MODEL_MATRIX * vec4(VERTEX * k, 0.0)).xyz;
	float gust = textureLod(noise_tex, o.xz * 0.012 + TIME * vec2(0.031, 0.023), 0.0).r; float a = sin(TIME * 2.3 + o.x * 0.35 + o.z * 0.27 + COLOR.r * 2.0) * 0.35 + sin(TIME * 6.1 + o.x * 1.1 + COLOR.g * 5.0) * 0.18 + (gust - 0.35) * 2.0; v.xz += vec2(0.050, 0.030) * a * hh * hh;
	wp = o + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; vn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 n = textureLod(noise_tex, o.xz * 0.021, 0.0).rgb;
	tint = mix(vec3(0.345, 0.262, 0.138), vec3(0.235, 0.165, 0.084), COLOR.r); tint = mix(tint, vec3(0.245, 0.235, 0.125), smoothstep(0.55, 0.85, h1 * 0.6 + n.r * 0.5) * 0.8); tint = mix(tint, vec3(0.215, 0.165, 0.125), step(0.82, COLOR.g)); if (COLOR.b > 0.5) tint = mix(mix(vec3(0.098, 0.106, 0.058), vec3(0.150, 0.148, 0.088), COLOR.r), vec3(0.115, 0.080, 0.052), step(0.70, COLOR.g)) * mix(0.8, 1.2, h1); tint *= mix(0.80, 1.15, h2);
}
void fragment() {
	vec3 n = normalize(vn); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); vec3 c = tint * mix(0.42, 1.18, smoothstep(0.0, 0.7, hh)); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.62, night)); ALBEDO = c * (1.0 - 0.25 * wetness); ROUGHNESS = mix(0.72, 0.4, wetness); SPECULAR = 0.16; BACKLIGHT = c * vec3(1.0, 0.92, 0.62) * 0.55;
	vec3 e = gi_cube(wp, n); IRRADIANCE = vec4(e * mix(0.30, 0.74, hh), 1.0); RADIANCE = vec4(e * 0.25 * hh, 0.9); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * mix(0.45, 1.0, smoothstep(0.0, 0.5, hh)); EMISSION = c * headbeam(wp);
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
