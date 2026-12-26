shader_type spatial;
render_mode specular_schlick_ggx, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// what is left of the spokes at speed: a smeared surface that follows their front. COLOR = share of painted / dark / bright metal, a = how much of the turn is metal
#include "lit.gdshaderinc"
#include "light.gdshaderinc"
uniform vec4 col : source_color = vec4(0.62, 0.63, 0.65, 1.0);
instance uniform float amount = 0.0;
varying vec3 wp; varying vec3 tn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tn = normalize(vec3(0.0, -VERTEX.z, VERTEX.y)); }
void fragment() {
	vec3 c = COLOR.rgb / max(COLOR.r + COLOR.g + COLOR.b, 0.01); ALBEDO = (col.rgb * c.r + vec3(0.030) * c.g + vec3(0.78) * c.b) * 0.80; METALLIC = 0.95; ROUGHNESS = 0.36; SPECULAR = 0.5;
	vec3 tv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(tn, 0.0)).xyz); mat3 iv = mat3(INV_VIEW_MATRIX); vec3 wn = iv * NORMAL; vec3 rad = vec3(0.0);
	for (int i = 0; i < 4; i++) rad += gi_reflect(iv * reflect(-VIEW, normalize(NORMAL + tv * (float(i) - 1.5) * 0.42)), 0.30);     // flanks of the spokes sweep past in both directions
	v_sun = sun_static(wp, wn); IRRADIANCE = vec4(gi_cube(wp, wn) * 0.8, gi_rp.w); RADIANCE = vec4(rad * 0.25 * 0.82, gi_rp.w);
	ALPHA = amount * clamp(COLOR.a, 0.0, 1.0);
}
