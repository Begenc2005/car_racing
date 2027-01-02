shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "front.gdshaderinc"
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying flat float layer; varying float flg; varying float ao; varying float wall; varying float ly;
void vertex() { layer = UV2.x; flg = UV2.y; ao = COLOR.r; wall = COLOR.g; ly = VERTEX.y; FRONT_VERTEX }
void fragment() {
	float L = floor(layer + 0.5); vec4 c = texture(alb, vec3(UV, L));
	if (c.a < 0.45) discard;
	vec3 n3 = unpack_n(texture(nrm, vec3(UV, L)).rg, 1.0); vec3 nv = normalize(TANGENT * n3.x + BINORMAL * n3.y + NORMAL * n3.z); vec3 nw = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 lx = normalize(cross(vec3(0.0, 1.0, 0.0), fn)); vec3 nl = vec3(dot(nw, lx), nw.y, dot(nw, fn));
	bool inner = flg > 0.5; vec3 irr = front_irr(nl); float a = inner ? ao : mix(ao, texture(b1, vec3(fuv, float(kind))).b, smoothstep(0.35, 0.85, on.z)); vec3 col = c.rgb;
	if (inner) {
		vec3 wn = normalize(fn + vec3(sin(wpos.y * 3.1 + mit.w * 40.0), 0.0, cos(wpos.x * 2.7)) * 0.006); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		vec3 r = reflect(normalize(wpos - CAMERA_POSITION_WORLD), wn); ALBEDO = col * (0.35 + 0.5 * a) * 0.8; EMISSION = window_glow(flg - 1.0, ly, col); ROUGHNESS = 0.04; SPECULAR = 0.62; METALLIC = 0.0;
		float open = smoothstep(-0.02, 0.45, r.y + (wpos.y - 14.0) * 0.007); RADIANCE = vec4(g_out * mix(0.32, 0.5, night), (1.0 - open) * 0.92); IRRADIANCE = vec4(g_out * a, 1.0);
	} else {
		vec3 m = texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 1.3) * 0.043).rgb; float st = texture(noise_tex, vec2((wpos.x + wpos.z) * 0.21, wpos.y * 0.017)).g;
		col *= mix(vec3(1.0), tint.rgb * mix(0.86, 1.12, m.r) * (1.0 - 0.28 * smoothstep(0.5, 0.85, st)), wall); col *= 1.0 - 0.35 * wall * exp(-ly * 1.6); float wet = wetness * (0.25 + 0.75 * max(nl.y, 0.0));
		bool metal = L == 24.0 || L == 30.0 || L == 34.0; bool slate = L > 8.5 && L < 11.5;
		ALBEDO = col * (1.0 - 0.4 * wet); NORMAL = nv; ROUGHNESS = mix(metal ? 0.42 : (slate ? 0.55 : 0.82), 0.2, wet * 0.7); METALLIC = 0.0; SPECULAR = metal ? 0.7 : 0.4;
		IRRADIANCE = vec4(irr * mix(0.10, 1.0, a) * AMB, 1.0); RADIANCE = vec4(irr * a * AMB, 0.72);
	}
	v_sun = sun_static(wpos + fn * 0.28, normalize(on.x * lx + on.y * vec3(0.0, 1.0, 0.0) + on.z * fn));   // the shadow map holds a coarser front: stay clear of it
	HAZE
}

#include "light.gdshaderinc"
