shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, depth_draw_never;
#define AIRY
#include "lit.gdshaderinc"
#include "mirror.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos;
void vertex() { wpos = VERTEX; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - 0.0035; v.xyz += normalize(-v.xyz) * 0.012; POSITION = PROJECTION_MATRIX * v; }
void fragment() {
	vec2 q4 = UV * 4.0; vec2 c4 = floor(q4); vec2 m4 = clamp(fwidth(q4) * 0.8, vec2(0.006), vec2(0.5));   // stay inside the own field of the sheet, no white from the neighbour at the rim
	vec4 c = textureGrad(tex, (c4 + clamp(q4 - c4, m4, 1.0 - m4)) * 0.25, dFdx(UV), dFdy(UV)) * COLOR; if (UV.x > 0.25 && UV.y > 0.25 && UV.y < 0.5) c.rgb *= 0.30; ALBEDO = c.rgb * mix(1.0, 0.7, wetness); ALPHA = c.a * 0.94; ROUGHNESS = mix(0.92, 0.28, wetness); SPECULAR = mix(0.12, 0.45, wetness);
	v_sun = sun_static(wpos, vec3(0.0, 1.0, 0.0)); IRRADIANCE = vec4(gi_ground_at(wpos), 1.0);
	if (wetness > 0.01) { vec4 cm = car_mirror(wpos, SCREEN_UV, vec2(0.0), 0.070, FRAGCOORD.xy); float gz = pow(1.0 - clamp(dot(VIEW, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.0, 1.0), 5.0); EMISSION = cm.rgb * wetness * mix(0.30, 0.80, gz); ALBEDO *= 1.0 - 0.45 * cm.a * wetness; RADIANCE = vec4(0.0, 0.0, 0.0, cm.a * wetness); }
	HAZE
}

#include "light.gdshaderinc"
