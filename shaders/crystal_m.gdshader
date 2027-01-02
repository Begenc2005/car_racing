shader_type spatial;
render_mode cull_front, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// crystals that keep the light for a while: clear edges, a glowing heart, brighter when something hums near them
uniform float pulse = 1.0; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; varying vec3 wp; varying vec3 col; varying float up; varying vec3 on;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; col = INSTANCE_CUSTOM.rgb; up = UV.y; on = NORMAL; }
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); float f = pow(1.0 - abs(dot(vd, wn)), 2.2); vec3 n = texture(noise_tex, vec2(wp.x + wp.z, wp.y * 0.6) * 0.9).rgb; vec3 rd = refract(vd, wn, 0.66); float heart = texture(noise_tex, rd.xy * 0.35 + wp.zy * 0.22).g;
	float h2 = texture(noise_tex, rd.zy * 0.9 + wp.xy * 0.55).r; float vein = smoothstep(0.045, 0.0, abs(h2 - 0.5)); float core = smoothstep(0.45, 0.80, heart); float flat_ = 0.5 + 0.5 * dot(wn, normalize(vec3(0.4, 0.8, 0.3)));
	float e = mix(0.05, 0.34, core) * mix(1.5, 0.45, up) + 0.16 * flat_ * flat_ + f * 0.85 + vein * 0.30; float wave = 0.72 + 0.28 * sin(TIME * 0.9 + wp.x * 0.11 + wp.z * 0.09); vec3 w = mix(col * col, mix(col, vec3(1.0), 0.45), clamp(f * 0.8 + vein * 0.6 + core * 0.25, 0.0, 1.0));
	ALBEDO = col * 0.10; ROUGHNESS = 0.08 + 0.12 * n.r; METALLIC = 0.0; SPECULAR = 0.7; IRRADIANCE = vec4(vec3(0.0), 1.0); RADIANCE = vec4(vec3(0.0), 1.0); v_sun = 0.0; EMISSION = w * e * wave * pulse * 1.25 + mix(vec3(0.9), col, 0.4) * headbeam(wp) * (0.25 + f);
	HAZE
}
#include "light.gdshaderinc"
