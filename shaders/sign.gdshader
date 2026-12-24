shader_type spatial;
render_mode cull_back, diffuse_lambert;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
void fragment() { vec4 c = texture(tex, UV); ALBEDO = c.rgb * 0.6; ROUGHNESS = 0.35; EMISSION = c.rgb * mix(0.10, 2.4, night) * (0.35 + c.a); }
