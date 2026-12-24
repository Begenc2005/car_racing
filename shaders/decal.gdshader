shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos;
void vertex() { wpos = VERTEX; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - 0.0035; v.xyz += normalize(-v.xyz) * 0.012; POSITION = PROJECTION_MATRIX * v; }
void fragment() {
	vec4 c = texture(tex, UV) * COLOR; ALBEDO = c.rgb * mix(1.0, 0.7, wetness); ALPHA = c.a * 0.94; ROUGHNESS = mix(0.92, 0.28, wetness); SPECULAR = mix(0.12, 0.45, wetness);
	EMISSION = c.rgb * (sun_color.rgb * 0.03 + LAMP_COL * (night > 0.01 ? lamp_at(groundmap, wpos) * night * 1.25 : 0.0));
}
