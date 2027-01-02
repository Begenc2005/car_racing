shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// rock that was cut by hand, and the timber that holds it: mine, hall and short tunnels of the old roads
uniform sampler2DArray ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray gn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform sampler2D alb : source_color, filter_linear_mipmap, repeat_disable; uniform int kind = 0;
uniform vec4 glow[12]; uniform vec3 glow_c[12]; uniform int glows = 0; uniform float pulse = 1.0;
varying vec3 wpos; varying vec3 wn; varying flat float mouth;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; mouth = UV2.y; }
vec3 gleam(vec3 p, vec3 n) { vec3 e = vec3(0.0); for (int i = 0; i < glows; i++) { vec3 d = glow[i].xyz - p; float r2 = dot(d, d); e += glow_c[i] * glow[i].w * (0.25 + 0.75 * max(dot(n, d * inversesqrt(r2 + 0.01)), 0.0)) / (1.0 + r2 * 0.055); } return mix(e, vec3(dot(e, vec3(0.333))) * vec3(1.05, 1.0, 0.92), 0.45) * pulse * 2.3; }
void fragment() {
	vec3 n = normalize(wn); vec3 vd = (INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz; if (dot(n, vd) > 0.0) n = -n; float tun = COLOR.g; vec3 g = n; float dist = length(VERTEX); vec3 n1 = texture(noise_tex, wpos.xz * 0.021 + wpos.y * 0.017).rgb; vec3 c; float r = 0.88, ao = 1.0;
	if (kind == 0) {
		vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z; vec3 col = vec3(0.0), rn = vec3(0.0); float o = 0.0; vec3 dx = dFdx(wpos), dy = dFdy(wpos); float nr = 1.0 - smoothstep(10.0, 45.0, dist);
		for (int ax = 0; ax < 3; ax++) { float ww = ax == 0 ? w.x : (ax == 1 ? w.z : w.y); if (ww < 0.05) continue; vec2 q, a, b; if (ax == 0) { q = vec2(wpos.z, -wpos.y); a = vec2(dx.z, -dx.y); b = vec2(dy.z, -dy.y); } else if (ax == 1) { q = vec2(wpos.x, -wpos.y); a = vec2(dx.x, -dx.y); b = vec2(dy.x, -dy.y); } else { q = wpos.xz; a = dx.xz; b = dy.xz; }
			vec4 e = textureGrad(ga, vec3(q * 0.13, 10.0), a * 0.13, b * 0.13), en = textureGrad(gn, vec3(q * 0.13, 10.0), a * 0.13, b * 0.13); vec3 cc = e.rgb; vec2 t = (en.rg * 2.0 - 1.0) * 1.1; float oo = en.a; if (nr > 0.01) { vec4 f = textureGrad(ga, vec3(q * 0.43, 4.0), a * 0.43, b * 0.43), fn = textureGrad(gn, vec3(q * 0.43, 4.0), a * 0.43, b * 0.43); cc *= mix(vec3(1.0), f.rgb * 5.0, nr); t += (fn.rg * 2.0 - 1.0) * 0.7 * nr; oo *= mix(1.0, fn.a, nr); }
			col += cc * ww; o += oo * ww; rn += (ax == 0 ? vec3(0.0, t.y, t.x) : (ax == 1 ? vec3(t.x, t.y, 0.0) : vec3(t.x, 0.0, -t.y))) * ww; }
		n = normalize(n + rn); ao = o; float bd = texture(noise_tex, vec2(0.3, wpos.y * 0.09 + n1.r * 0.06)).r; vec3 base = mix(vec3(0.255, 0.140, 0.092), vec3(0.330, 0.225, 0.160), smoothstep(0.35, 0.65, bd)); if (mouth > 1.5) base = textureLod(alb, wpos.xz * 0.0001220703125 + 0.5, 3.0).rgb * vec3(1.06, 0.93, 0.82); c = base * clamp(col * 5.0, 0.2, 2.6) * mix(0.75, 1.1, n1.g);
		float drip = smoothstep(0.58, 0.74, texture(noise_tex, vec2((wpos.x + wpos.z) * 0.13, wpos.y * 0.02)).g) * tun; c *= 1.0 - 0.45 * drip; r = mix(r, 0.35, drip); // mineral veins that answer the light
		float v = texture(noise_tex, wpos.xz * 0.071 + wpos.y * 0.093).b; float vein = smoothstep(0.018, 0.0, abs(v - 0.5)) * UV2.x; c = mix(c, vec3(0.45, 0.62, 0.30), vein * 0.5);
	} else { vec2 q = UV; float f = texture(noise_tex, q * vec2(0.35, 0.9) + mouth * 0.0 + UV2.x).r, k = texture(noise_tex, vec2(q.x * 0.5, q.y * 7.0) + UV2.x * 3.0).g; c = mix(vec3(0.105, 0.070, 0.045), vec3(0.235, 0.170, 0.115), k) * mix(0.7, 1.1, f); r = 0.9; c *= 1.0 - 0.5 * smoothstep(0.40, 0.34, k); tun = 1.0; }
	vec3 e = tun > 0.5 ? vec3(0.0) : land_amb(wpos, n) * gi_gain * ao; if (tun > 0.5) { e = land_amb(wpos + vec3(0.0, 0.0, 0.0), n) * 0.0 + vec3(0.0035, 0.0030, 0.0026) * gi_gain; } vec3 gl = gleam(wpos, n); if (kind == 0 && tun > 0.5) gl += UV2.x * mix(vec3(0.020, 0.075, 0.060), vec3(0.045, 0.030, 0.090), smoothstep(0.35, 0.65, n1.b)) * (0.7 + 0.5 * n.y * -1.0 + 0.5) * pulse * 1.6; c *= 1.0 - 0.25 * wetness * (1.0 - tun);
	ALBEDO = c; ROUGHNESS = r; METALLIC = 0.0; SPECULAR = 0.35; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); IRRADIANCE = vec4((e + gl) * ao, 1.0); RADIANCE = vec4((e + gl) * 0.5, 0.9); v_sun = tun > 0.5 ? 0.0 : sun_static(wpos + g * 0.4, g); EMISSION = c * headbeam(wpos);
	HAZE
}
#include "light.gdshaderinc"
