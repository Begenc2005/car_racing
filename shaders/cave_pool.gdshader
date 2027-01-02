shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
#define NO_CANOPY
#include "lit.gdshaderinc"
// still water under the mountain: black where nothing shines, and every light twice
uniform vec4 glow[12]; uniform vec3 glow_c[12]; uniform int glows = 0; uniform float pulse = 1.0; uniform sampler2D wave_tex : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 w = texture(wave_tex, wp.xz * 0.05 + TIME * 0.006).rgb * 2.0 - 1.0, w2 = texture(wave_tex, wp.zx * 0.13 - TIME * 0.009).rgb * 2.0 - 1.0; vec3 n = normalize(vec3((w.x + w2.x) * 0.022, 1.0, (w.y + w2.y) * 0.022)); vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 r = reflect(vd, n); float f = 0.04 + 0.96 * pow(1.0 - clamp(-dot(vd, n), 0.0, 1.0), 5.0); vec3 e = vec3(0.0);
	for (int i = 0; i < glows; i++) { vec3 d = glow[i].xyz - wp; float t = max(dot(d, r), 0.0); vec3 c = d - r * t; float s = 0.25 + t * 0.02; vec3 c2 = c; c2.y *= 0.35; e += glow_c[i] * glow[i].w * (exp(-dot(c2, c2) / (s * s * 3.5)) * 2.2 + 0.10 / (1.0 + dot(c, c) * 0.25)); }
	ALBEDO = vec3(0.004, 0.010, 0.009); ROUGHNESS = 0.06; SPECULAR = 0.5; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); IRRADIANCE = vec4(vec3(0.0), 1.0); RADIANCE = vec4(vec3(0.0), 1.0); v_sun = 0.0; vec2 su = SCREEN_UV + n.xz * 0.45 * clamp(6.0 / length(VERTEX), 0.02, 0.6); EMISSION = textureLod(scr, su, 0.0).rgb * mix(0.34, 0.92, clamp(f * 1.6, 0.0, 1.0)) + e * (f * 1.2 + 0.05) * pulse + vec3(0.001, 0.006, 0.005); ALPHA = 1.0;
}
#include "light.gdshaderinc"
