shader_type spatial;
render_mode cull_back, diffuse_lambert;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); v_sun = sun_static(wp, wn); vec4 c = texture(tex, UV); ALBEDO = c.rgb * 0.6; ROUGHNESS = 0.35; EMISSION = c.rgb * mix(0.10, 2.4, night) * (0.35 + c.a);
	HAZE
}

#include "light.gdshaderinc"
