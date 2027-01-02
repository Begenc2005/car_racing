shader_type spatial;
render_mode cull_disabled;
#define SNOWK 0.0
#define LEAF_LIGHT
#define AIRY
#include "lit.gdshaderinc"
// Dune grass: stiff, sun-bleached blades that lean with the sea breeze.
varying vec3 wp; varying float hh; varying vec3 tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; hh = UV.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float w = sin(TIME * 1.9 + o.x * 0.30 + o.z * 0.23) * 0.5 + sin(TIME * 4.7 + o.x * 1.3) * 0.2 + 0.5; vec3 d = vec3(0.10, 0.0, -0.13) * w * hh * hh;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(d, 0.0)).xyz; float r = hash21(o.xz * 3.7); tint = mix(vec3(0.13, 0.16, 0.055), vec3(0.34, 0.29, 0.13), r) * mix(0.8, 1.2, hash21(o.zx * 1.3));
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * normalize(vec3(0.0, 1.0, 0.0) + (wp - o) * 0.35));
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6)); vec3 c = tint * mix(0.45, 1.25, hh); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.62, night)); ALBEDO = c; ROUGHNESS = 0.7; SPECULAR = 0.10; BACKLIGHT = c * 0.6;
	vec3 gE = gi_cube(wp, vec3(0.0, 1.0, 0.0)); IRRADIANCE = vec4(gE * mix(0.45, 1.0, hh), 1.0); RADIANCE = vec4(gE * 0.25 * hh, 1.0); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0));
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
