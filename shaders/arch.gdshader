shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "common.gdshaderinc"
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform float scales[32];
varying vec3 wpos; varying flat float layer; varying float ny; varying vec2 muv;
void vertex() {
	wpos = VERTEX; layer = floor(UV2.x + 0.5); ny = NORMAL.y;
	float s = 1.0 / scales[int(layer)];
	if (abs(NORMAL.y) > 0.72) { muv = UV * s; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
	else { muv = vec2(UV.x, -UV.y) * s; TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = cross(NORMAL, TANGENT); }
}
void fragment() {
	float L = floor(layer + 0.5);
	if (L > 27.5) { ALBEDO = vec3(0.9); EMISSION = COLOR.rgb * 7.0; ROUGHNESS = 0.6; }
	else {
		vec3 c = texture(alb, vec3(muv, L)).rgb * COLOR.rgb;
		vec3 o = texture(orm, vec3(muv, L)).rgb;
		vec3 m = texture(noise_tex, wpos.xz * 0.017 + wpos.y * 0.021).rgb;
		float wall = 1.0 - smoothstep(0.3, 0.7, abs(ny));
		c *= mix(0.80, 1.14, m.r);
		float streak = texture(noise_tex, vec2((wpos.x + wpos.z) * 0.19, wpos.y * 0.016)).g;
		c *= 1.0 - wall * 0.30 * smoothstep(0.52, 0.85, streak);
		float ao = COLOR.a;
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.55, ao));
		float up = smoothstep(0.55, 0.9, ny);
		float wet = wetness * (0.35 + 0.65 * up);
		float pud = wetness * up * smoothstep(0.52, 0.70, m.g);
		ALBEDO = c * (1.0 - 0.45 * wet);
		NORMAL_MAP = vec3(texture(nrm, vec3(muv, L)).rg, 1.0);
		NORMAL_MAP_DEPTH = mix(1.0, 0.25, pud);
		ROUGHNESS = mix(mix(o.g, o.g * 0.45, wet), 0.06, pud);
		METALLIC = o.b; SPECULAR = 0.45;
		AO = min(o.r, 1.0) * ao; AO_LIGHT_AFFECT = 0.12;
		vec3 bounce = sun_color.rgb * (0.045 + 0.035 * (1.0 - ny)) * (0.35 + 0.65 * ao);
		float lamp = night > 0.01 ? lamp_at(groundmap, wpos + (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz * 1.5) : 0.0;
		EMISSION = c * (bounce + LAMP_COL * lamp * night * 0.85 * (0.5 + 0.5 * ao));
	}
}
