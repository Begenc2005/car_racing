shader_type spatial;
// Bits of plastic, paint and safety glass that fly off in a crash.
render_mode cull_disabled, diffuse_lambert;
#include "lit.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.1); uniform float glass = 0.0; varying vec3 c; varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float r = INSTANCE_CUSTOM.z; float a = INSTANCE_CUSTOM.x * mix(20.0, 60.0, r) + r * 40.0; float s = mix(0.012, 0.055, r * r) * mix(1.0, 0.28, glass) * step(INSTANCE_CUSTOM.x, 0.97) * smoothstep(0.7, 2.2, distance(o, CAMERA_POSITION_WORLD));
	vec3 k = normalize(vec3(sin(r * 91.0), cos(r * 57.0), sin(r * 33.0 + 1.0))); vec3 q = VERTEX * vec3(1.0, 0.18, mix(0.5, 1.6, fract(r * 7.0))) * s;
	float ca = cos(a), sa = sin(a); q = q * ca + cross(k, q) * sa + k * dot(k, q) * (1.0 - ca); vec3 n = NORMAL; n = n * ca + cross(k, n) * sa + k * dot(k, n) * (1.0 - ca);
	wp = o + q; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n); c = glass > 0.5 ? vec3(0.45, 0.55, 0.52) : (fract(r * 13.0) < 0.45 ? paint : vec3(0.012) + 0.02 * r);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = c; ROUGHNESS = mix(0.45, 0.08, glass); SPECULAR = 0.6; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); RADIANCE = vec4(gi_reflect(rd, ROUGHNESS), 1.0); v_sun = sun_static(wp, wn); EMISSION = glass * gi_reflect(rd, 0.1) * 0.35;
}
#include "light.gdshaderinc"
