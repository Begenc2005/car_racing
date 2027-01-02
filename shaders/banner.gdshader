shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
varying vec3 wp; varying vec3 wn;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float f = UV.y; float t = TIME * 2.6 + o.x * 0.7 + o.z * 0.4; VERTEX.z += (sin(t + VERTEX.y * 2.4 + VERTEX.x * 3.0) * 0.07 + sin(t * 0.43) * 0.10) * f * (1.0 + abs(VERTEX.x)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV.x = (UV.x * 0.98 + 0.01 + floor(INSTANCE_CUSTOM.x + 0.5)) * 0.25; }
void fragment() { vec3 c = texture(tex, UV).rgb; ALBEDO = c; ROUGHNESS = 0.8; SPECULAR = 0.2; vec3 n = normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz); if (!FRONT_FACING) { NORMAL = -NORMAL; } IRRADIANCE = vec4(gi_cube(wp, n) * 1.05, 1.0); v_sun = sun_static(wp, vec3(0.0)); EMISSION = c * 0.10 * night; BACKLIGHT = c * 0.3;
	HAZE
}
#include "light.gdshaderinc"
