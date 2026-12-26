shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "lit.gdshaderinc"
#include "paving.gdshaderinc"
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform float scales[32];
varying vec3 wpos; varying flat float layer; varying float ny; varying vec2 muv; varying vec3 gi; varying flat vec3 gn;
instance uniform int gi_off = 0;
void vertex() {
	gi = gi_vertex(gi_off, VERTEX_ID); gn = NORMAL;
	wpos = VERTEX; layer = floor(UV2.x + 0.5); ny = NORMAL.y;
	float s = 1.0 / scales[int(layer)];
	if (abs(NORMAL.y) > 0.72) { muv = UV * s; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
	else { muv = vec2(UV.x, -UV.y) * s; TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = cross(NORMAL, TANGENT); }
}
void fragment() {
	float L = floor(layer + 0.5);
	if (L > 27.5) { ALBEDO = vec3(0.9); EMISSION = COLOR.rgb * mix(3.0, 7.0, night); IRRADIANCE = vec4(gi, 1.0); v_sun = sun_static(wpos, gn); ROUGHNESS = 0.6; }
	else {
		vec3 c = texture(alb, vec3(muv, L)).rgb * COLOR.rgb; if (L > 20.5 && L < 21.5) c = mix(vec3(dot(c, vec3(0.333))), c, 0.78) * vec3(0.72, 0.86, 0.80);
		vec3 o = texture(orm, vec3(muv, L)).rgb;
		vec3 m = texture(noise_tex, wpos.xz * 0.017 + wpos.y * 0.021).rgb;
		float wall = 1.0 - smoothstep(0.3, 0.7, abs(ny));
		c *= mix(0.80, 1.14, m.r);
		float streak = texture(noise_tex, vec2((wpos.x + wpos.z) * 0.19, wpos.y * 0.016)).g;
		c *= 1.0 - wall * 0.30 * smoothstep(0.52, 0.85, streak);
		if (L == 17.0 && ny > 0.72) { float jn; c = paving(c, wpos.xz, texture(noise_tex, wpos.xz * 0.043).rgb, jn); }
		float ao = COLOR.a;
		c *= mix(0.80, 1.0, smoothstep(0.0, 0.55, ao));
		if (L == 21.0) { vec3 g2 = texture(noise_tex, wpos.xz * 0.071).rgb; vec3 g3 = texture(alb, vec3(muv.yx * 0.37 + 0.21, L)).rgb; float stripe = smoothstep(-0.25, 0.25, sin((wpos.x * 0.8 + wpos.z * 0.6) * 1.35)); c = mix(c, g3, 0.4) * mix(vec3(0.78, 0.70, 0.52), vec3(0.50, 0.62, 0.42), smoothstep(0.25, 0.7, m.b)) * mix(0.72, 1.12, g2.g) * mix(0.90, 1.06, stripe) * vec3(0.60, 0.62, 0.55); }
		float up = smoothstep(0.55, 0.9, ny);
		float wet = wetness * (0.35 + 0.65 * up);
		float pud = wetness * up * smoothstep(0.52, 0.70, m.g);
		ALBEDO = c * (1.0 - 0.45 * wet);
		NORMAL_MAP = vec3(texture(nrm, vec3(muv, L)).rg, 1.0);
		NORMAL_MAP_DEPTH = mix(1.0, 0.25, pud);
		ROUGHNESS = mix(mix(o.g, o.g * 0.45, wet), 0.06, pud);
		METALLIC = o.b; SPECULAR = 0.45;
		v_sun = sun_static(wpos, gn); IRRADIANCE = vec4(gi * mix(0.55, 1.0, min(o.r, 1.0)), 1.0); RADIANCE = vec4(gi * 0.7, 0.75 - 0.6 * wet); if (L == 21.0) { SPECULAR = 0.04; RADIANCE = vec4(gi * 0.15, 0.95); }
	}
}

#include "light.gdshaderinc"
