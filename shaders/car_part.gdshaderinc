uniform vec4 col : source_color = vec4(1.0); uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, hint_default_white; uniform float metal = 0.0; uniform float rough = 0.5; uniform float spec = 0.5;
uniform sampler2D orm : filter_linear_mipmap, hint_default_white; uniform sampler2D nrm : filter_linear_mipmap, hint_normal; uniform float nscale = 0.0; uniform vec3 uvs = vec3(1.0);
uniform vec4 em_col : source_color = vec4(0.0); uniform sampler2D em_tex : source_color, filter_linear_mipmap, hint_default_white; uniform float em_e = 0.0; uniform float use_orm = 0.0; uniform float vao = 0.0;
uniform float led = 0.0;
varying vec3 wp; varying vec3 lp;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV *= uvs.xy; }
void fragment() {
	vec4 c = texture(alb, UV) * col; vec3 o = texture(orm, UV).rgb; ALBEDO = c.rgb; METALLIC = metal * mix(1.0, o.b, use_orm); ROUGHNESS = clamp(rough * mix(1.0, o.g, use_orm), 0.02, 1.0); SPECULAR = spec;
	if (nscale > 0.0) { NORMAL_MAP = texture(nrm, UV).xyz; NORMAL_MAP_DEPTH = nscale; }
	{ vec3 dn1 = dFdx(NORMAL), dn2 = dFdy(NORMAL); ROUGHNESS = sqrt(ROUGHNESS * ROUGHNESS + min((dot(dn1, dn1) + dot(dn2, dn2)) * 0.6, 0.20)); }
	EMISSION = em_col.rgb * texture(em_tex, UV).rgb * em_e;
	if (led > 0.0) {   // lamps: rows of light-emitting modules behind the lens, brightest when looked at straight on
		float k = lp.x * led; float w = clamp(1.0 - fwidth(k) * 1.6, 0.0, 1.0); float cell = smoothstep(0.50, 0.24, abs(fract(k) - 0.5)); float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		EMISSION *= mix(0.72, 0.16 + 1.15 * cell, w) * (0.35 + 0.75 * f * f);
	}
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float ao = mix(1.0, COLOR.r, vao);
	v_sun = sun_static(wp, wn); IRRADIANCE = vec4(gi_cube(wp, wn) * ao, gi_rp.w); RADIANCE = vec4(gi_reflect(rd, ROUGHNESS) * mix(0.35, 1.0, ao), gi_rp.w);
	#ifdef TRANS
	ALPHA = c.a;
	#endif
}
