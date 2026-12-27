shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
// ground and sealed concrete: a dull mirror with damp, nearly perfect patches (the mirror picture comes from road_mirror.gd)
#include "lit.gdshaderinc"
uniform float lvl = 1.0;
#include "mirror.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rgh : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D lm : filter_linear_mipmap, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0); uniform float sat = 0.30;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
vec3 soft_mirror(vec2 suv, vec2 tilt, float sp, vec2 fc) {   // twelve looks at the mirror picture, spread upright, jittered per pixel
	vec2 uv = vec2(suv.x, 1.0 - suv.y) + tilt; float s = sp * clamp(0.75 / mir_h, 0.12, 1.5); float r = fract(52.9829189 * fract(dot(fc, vec2(0.06711056, 0.00583715))) + floor(TIME * 60.0) * 0.618034); vec3 a = vec3(0.0); float ws = 0.0;
	for (int i = 0; i < 12; i++) { float o = (float(i) + r - 6.0) / 6.0; float w = exp(-o * o * 2.6); vec3 q = textureLod(mir_tex, uv + vec2((fract(r * 5.71 + float(i) * 0.618034) - 0.5) * s * 0.42, o * s), 0.0).rgb; a += q / (1.0 + max(q.r, max(q.g, q.b)) * 0.22) * w; ws += w; }
	return a / ws;
}
float ln(float x, float c, float w, float a) { return clamp((w - abs(x - c)) / a + 0.5, 0.0, 1.0); }
void fragment() {
	vec2 uv = wp.xz / 6.0; vec3 c = texture(alb, uv).rgb; vec3 c2 = texture(alb, wp.zx / 9.7 + 0.37).rgb; vec3 n1 = texture(noise_tex, wp.xz * 0.083).rgb; vec3 n2 = texture(noise_tex, wp.xz * 0.31 + 0.3).rgb; c = mix(c, c2, smoothstep(0.35, 0.65, n1.b) * 0.55); float lum = dot(c, vec3(0.3, 0.6, 0.1)); c = mix(vec3(lum), c, sat) * tint;
	float r = texture(rgh, uv).r; vec2 jg = abs(fract(wp.xz / 5.125 + vec2(0.146, 0.05)) - 0.5) * 5.125; float aw = max(fwidth(wp.x) + fwidth(wp.z), 0.002); float joint = 1.0 - smoothstep(0.006, 0.006 + aw, 2.5625 - max(jg.x, jg.y)); c *= 1.0 - 0.55 * joint;
	float yl = max(ln(wp.x, 5.55, 0.05, aw), ln(wp.x, -6.6, 0.05, aw)) * smoothstep(0.30, 0.52, n2.g * 0.6 + n1.r * 0.4); c = mix(c, vec3(0.62, 0.36, 0.03) * mix(0.6, 1.0, n2.r), yl * 0.80);
	float damp = smoothstep(0.34, 0.60, n1.g * 0.66 + n2.r * 0.34); float gl = mix(0.55, 1.0, damp) * (1.0 - 0.6 * joint); c *= mix(1.0, 0.58, damp); ALBEDO = c; ROUGHNESS = mix(clamp(0.34 + r * 0.25, 0.3, 0.6), 0.14, damp); SPECULAR = 0.45;
	vec3 nm = texture(nrm, uv).xyz; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = mix(0.45, 0.10, damp);
	vec3 e = texture(lm, UV2).rgb * lvl; v_sun = 1.0; IRRADIANCE = vec4(e, 1.0); RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	float cv = clamp(dot(VIEW, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.0, 1.0); float F = 0.10 + 0.90 * pow(1.0 - cv, 3.9); vec2 tl = (nm.xy - 0.5) * vec2(1.0, -1.0) * mix(0.012, 0.006, damp) + (n2.rg - 0.5) * 0.004;
	vec3 rf = dot(mir_p.xyz, mir_p.xyz) > 0.5 ? soft_mirror(SCREEN_UV, tl, mix(0.20, 0.048, damp), FRAGCOORD.xy) : gi_reflect((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz, 0.3); EMISSION = rf * F * gl * 1.45 * lvl;
}
#include "light.gdshaderinc"
