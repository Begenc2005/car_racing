uniform vec4 col : source_color = vec4(1.0); uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, hint_default_white; uniform float metal = 0.0; uniform float rough = 0.5; uniform float spec = 0.5;
uniform sampler2D orm : filter_linear_mipmap, hint_default_white; uniform sampler2D nrm : filter_linear_mipmap, hint_normal; uniform float nscale = 0.0; uniform vec3 uvs = vec3(1.0);
uniform vec4 em_col : source_color = vec4(0.0); uniform sampler2D em_tex : source_color, filter_linear_mipmap, hint_default_white; uniform float em_e = 0.0; uniform float use_orm = 0.0; uniform float vao = 0.0;
uniform float led = 0.0;
#ifndef TRANS
instance uniform vec2 brk = vec2(0.0);   // y: a turning wheel smears its lettering
instance uniform float spin = 0.0;       // a fast wheel turns in here and not by its node: the upscaler would take the spin for movement and leave the wheel jagged
#endif
#ifdef TRANS
instance uniform vec4 crack = vec4(0.0);   // cracked glass: where the blow landed (car space) and how far the cracks run
float cracks(vec3 p) {
	vec3 d = p - crack.xyz; vec2 q = vec2(d.x, length(d.yz) * (d.y < 0.0 ? -1.0 : 1.0)); float r = length(q); if (r > crack.w) return 0.0;
	float a = atan(q.y, q.x) / 6.2831853; float w = max((abs(dFdx(q.x)) + abs(dFdy(q.x)) + abs(dFdx(q.y)) + abs(dFdy(q.y))) * 0.45, 0.0011); float vis = clamp(0.0022 / w, 0.25, 1.0);
	float k = a * 17.0 + sin(r * 13.0 + a * 5.0) * 0.045 + (hash21(vec2(floor(r * 24.0), 3.0)) - 0.5) * 0.06; float id = floor(k); float h = hash21(vec2(id, floor(crack.x * 91.0))); float line = (1.0 - smoothstep(w * 0.6, w * 1.6, abs(fract(k) - 0.5) * 0.3696 * r)) * step(r, crack.w * (0.30 + 0.70 * h));
	float rr = r * (1.0 + 0.07 * sin(a * 47.0 + h * 9.0)); float ring = 0.0; for (int i = 1; i < 5; i++) { float ri = 0.028 * float(i * i) * 0.55 + 0.012; ring = max(ring, (1.0 - smoothstep(w * 0.6, w * 1.5, abs(rr - ri))) * step(0.50 + 0.08 * float(i), hash21(vec2(id * 3.1, float(i)))) * step(ri, crack.w * 0.75)); }
	return clamp(max(line, ring) * vis + (1.0 - smoothstep(0.004, 0.030, r)) * 0.85, 0.0, 1.0);
}
#endif
varying vec3 wp; varying vec3 lp;
#ifdef SUSP
uniform vec4 trv = vec4(0.0); uniform vec2 trx = vec2(0.50, 0.95);   // wheel travel; the arms turn with it, held at the frame, moved at the hub
#endif
void vertex() { lp = VERTEX;
#ifndef TRANS
	if (spin != 0.0) { mat2 q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))); VERTEX.yz = q * VERTEX.yz; NORMAL.yz = q * NORMAL.yz; TANGENT.yz = q * TANGENT.yz; BINORMAL.yz = q * BINORMAL.yz; }
#endif
#ifdef SUSP
	{ float t = clamp((abs(VERTEX.x) - trx.x) / (trx.y - trx.x), 0.0, 1.0); float r = step(0.0, VERTEX.x); VERTEX.y += t * mix(mix(trv.x, trv.y, r), mix(trv.z, trv.w, r), step(0.0, VERTEX.z)); }
#endif
	 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV *= uvs.xy; }
void fragment() {
	vec4 c = texture(alb, UV) * col; vec3 o = texture(orm, UV).rgb; ALBEDO = c.rgb; METALLIC = metal * mix(1.0, o.b, use_orm); ROUGHNESS = clamp(rough * mix(1.0, o.g, use_orm), 0.02, 1.0); SPECULAR = spec;
	if (nscale > 0.0) { NORMAL_MAP = texture(nrm, UV).xyz; NORMAL_MAP_DEPTH = nscale;
		#ifndef TRANS
		NORMAL_MAP_DEPTH *= 1.0 - 0.8 * brk.y;
		#endif
	}
	{ vec3 dn1 = dFdx(NORMAL), dn2 = dFdy(NORMAL); ROUGHNESS = sqrt(ROUGHNESS * ROUGHNESS + min((dot(dn1, dn1) + dot(dn2, dn2)) * 0.6, 0.20)); }
	EMISSION = em_col.rgb * texture(em_tex, UV).rgb * em_e;
	if (led > 0.0) {   // lamps: rows of light-emitting modules behind the lens, brightest when looked at straight on
		float k = lp.x * led; float w = clamp(1.0 - fwidth(k) * 1.6, 0.0, 1.0); float cell = smoothstep(0.50, 0.24, abs(fract(k) - 0.5)); float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		EMISSION *= mix(0.72, 0.16 + 1.15 * cell, w) * (0.35 + 0.75 * f * f);
	}
	#ifdef TRANS
	if (wetness > 0.01) {   // drops on the windows
		float nk = (1.0 - smoothstep(4.5, 12.0, length(VERTEX))) * wetness; vec2 g = vec2(lp.x + lp.z * 0.21, lp.y * 0.8 + lp.z) * 44.0; vec2 ci = floor(g); float h = hash21(ci); vec2 f2 = fract(g) - 0.5 - (vec2(h, fract(h * 37.7)) - 0.5) * 0.55; float rr = mix(0.10, 0.36, fract(h * 91.3)); vec2 bn = step(0.35, h) * (1.0 - smoothstep(rr * 0.7, rr, length(f2))) * f2 / rr;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(bn.x, bn.y * 0.7, bn.y * 0.7, 0.0)).xyz * 1.1 * nk);
	}
	#endif
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float ao = mix(1.0, COLOR.r, vao);
	v_sun = sun_static(wp, wn); IRRADIANCE = vec4(gi_cube(wp, wn) * ao, gi_rp.w); RADIANCE = vec4(gi_reflect(rd, ROUGHNESS) * mix(0.35, 1.0, ao), gi_rp.w);
	#ifdef TRANS
	ALPHA = c.a; if (crack.w > 0.01) { float ck = cracks(lp); ALPHA = max(ALPHA, ck * 0.85); ALBEDO = mix(ALBEDO, vec3(0.62, 0.68, 0.68), ck); ROUGHNESS = mix(ROUGHNESS, 0.45, ck); }
	#endif
	HAZE
}
