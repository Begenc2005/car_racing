shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, depth_draw_never;
#include "lit.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos;
void vertex() { wpos = VERTEX; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - 0.0035; v.xyz += normalize(-v.xyz) * 0.012; POSITION = PROJECTION_MATRIX * v; }
void fragment() {
	vec4 c = texture(tex, UV) * COLOR; if (UV.x > 0.25 && UV.y > 0.25 && UV.y < 0.5) c.rgb *= 0.30; ALBEDO = c.rgb * mix(1.0, 0.7, wetness); ALPHA = c.a * 0.94; ROUGHNESS = mix(0.92, 0.28, wetness); SPECULAR = mix(0.12, 0.45, wetness);
	v_sun = sun_static(wpos, vec3(0.0, 1.0, 0.0)); IRRADIANCE = vec4(gi_ground_at(wpos), 1.0);
	HAZE
}

#include "light.gdshaderinc"
