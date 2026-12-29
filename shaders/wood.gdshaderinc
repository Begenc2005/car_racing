// how a crown takes the light: the same for the model beside the road and for its picture on the far slope
// a leaf colour, ao open sky (0..1), sf how much sun gets through the crown to here, can closed canopy (0 dark forest floor .. 1 free), wn world normal, wp place
vec3 leaf_tone(vec3 c, float rnd, float cl, float sat, vec3 tint, float vary, float ngt) {
	float l = dot(c, vec3(0.3, 0.6, 0.1)); vec3 a = max(mix(vec3(l), c, sat), 0.0) * tint; a *= mix(vec3(1.0), mix(mix(vec3(0.80, 0.90, 0.86), vec3(1.22, 1.10, 0.92), rnd), vec3(1.08, 1.0, 0.86), cl * 0.6), vary);
	return mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))) * vec3(1.02, 1.0, 0.94), a, mix(1.0, 0.62, ngt));
}
#define CROWN_LIGHT(a, ao, sf, can, wn, wp, thin) ALBEDO = (a); ROUGHNESS = mix(0.60, 0.36, wetness); SPECULAR = 0.14 * smoothstep(0.1, 0.8, ao); BACKLIGHT = (a) * vec3(1.05, 1.10, 0.32) * (thin); { vec3 gE_ = gi_cube(wp, normalize((wn) * 0.75 + vec3(0.0, 0.40, 0.0))); IRRADIANCE = vec4(gE_ * mix(0.16, 1.12, ao) * mix(0.42, 1.0, can), 1.0); RADIANCE = vec4(gE_ * 0.22 * ao, 0.92); } v_sun = sun_static(wp, vec3(0.0)) * mix(0.06, 1.18, smoothstep(0.02, 0.92, sf)) * mix(0.55, 1.0, ao) * mix(0.22, 1.0, can);
