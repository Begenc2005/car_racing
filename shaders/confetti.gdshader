shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "lit.gdshaderinc"
// Foil confetti: small strips that tumble, each with its own colour, flashing when they catch the light.
varying vec3 c; varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float r = fract(INSTANCE_CUSTOM.x * 0.137 + float(INSTANCE_ID) * 0.6180339); float a = TIME * mix(4.0, 13.0, r) + r * 40.0; float b = TIME * mix(2.0, 6.0, fract(r * 7.7)) + r * 11.0;
	vec3 q = VERTEX * vec3(0.085, 0.16, 1.0); q = vec3(q.x, q.y * cos(a), q.y * sin(a)); q = vec3(q.x * cos(b) + q.z * sin(b), q.y, -q.x * sin(b) + q.z * cos(b)); vec3 n = vec3(0.0, -sin(a), cos(a)); n = vec3(n.x * cos(b) + n.z * sin(b), n.y, -n.x * sin(b) + n.z * cos(b));
	wp = o + q; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
	float k = floor(r * 6.0); c = k < 1.0 ? vec3(0.95, 0.24, 0.05) : (k < 2.0 ? vec3(0.95, 0.62, 0.05) : (k < 3.0 ? vec3(0.02, 0.42, 0.62) : (k < 4.0 ? vec3(0.85, 0.85, 0.88) : (k < 5.0 ? vec3(0.50, 0.03, 0.10) : vec3(0.05, 0.38, 0.12)))));
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = c * 0.8; METALLIC = 0.35; ROUGHNESS = 0.22; SPECULAR = 0.6; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); RADIANCE = vec4(gi_reflect(rd, 0.25), 1.0); v_sun = sun_static(wp, wn); EMISSION = c * mix(0.10, 0.35, night);
}
#include "light.gdshaderinc"
