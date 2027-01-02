// Lambert + GGX with the static sun shadow folded in
float d_ggx(float nh, float a) { float a2 = a * a; float d = nh * nh * (a2 - 1.0) + 1.0; return a2 / (3.14159265 * d * d + 1e-6); }
float v_ggx(float nl, float nv, float a) { return 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-4); }
void light() {
	float s = ATTENUATION; if (LIGHT_IS_DIRECTIONAL) s *= v_sun;
	float nl = dot(NORMAL, LIGHT); float d = max(nl, 0.0);
#ifdef LEAF_LIGHT
	float tr = max(-nl, 0.0) * 0.55 + pow(max(dot(-LIGHT, VIEW), 0.0), 4.0) * 0.45; DIFFUSE_LIGHT += LIGHT_COLOR * s * (0.16 + 0.44 * max(0.35 + 0.65 * nl, 0.0) + tr * BACKLIGHT * mix(2.4, 1.1, night)) * 0.31830989;
#else
	DIFFUSE_LIGHT += LIGHT_COLOR * (d * s * 0.31830989) * (1.0 - METALLIC);
#endif
#ifdef AIRY
	s *= v_air;      // thick air swallows the glint
#endif
	if (d * s > 0.0) {
		vec3 h = normalize(LIGHT + VIEW); float nv = max(dot(NORMAL, VIEW), 1e-3); float a = max(ROUGHNESS * ROUGHNESS, 0.002);
		vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC); float vh = pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0);
#ifdef PAINT
		float b2 = max(v_brough * v_brough, 0.02); SPECULAR_LIGHT += LIGHT_COLOR * (min(d_ggx(max(dot(NORMAL, h), 0.0), b2), 60.0) * v_ggx(d, nv, b2) * d * s * SPECULAR_AMOUNT) * v_base.rgb * v_base.a;
#endif
#ifdef LEAF_LIGHT
		s *= 0.22;
#else
		s *= mix(1.0, 0.12, smoothstep(0.86, 0.95, ROUGHNESS));   // grass and soil do not glare at low angles
#endif
		if (LIGHT_IS_DIRECTIONAL) s *= mix(1.0, 0.14, night);      // the moon is a small lamp: it glints, it does not bleach
		SPECULAR_LIGHT += LIGHT_COLOR * (min(d_ggx(max(dot(NORMAL, h), 0.0), a), 220.0) * v_ggx(d, nv, a) * d * s * SPECULAR_AMOUNT) * (f0 + (vec3(1.0) - f0) * vh);
	}
}
