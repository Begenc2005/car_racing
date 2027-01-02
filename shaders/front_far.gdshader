shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "front.gdshaderinc"
// the same houses further away: relief mesh with the whole front baked into two texture layers
uniform sampler2DArray b0 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying flat float layer; varying float cap; varying float ly;
void vertex() { layer = UV2.x; cap = UV2.y; ly = VERTEX.y; FRONT_VERTEX }
void fragment() {
	vec3 uv = vec3(UV, floor(layer + 0.5)); vec4 c = texture(b0, uv); vec4 d = texture(b1, uv);
	vec3 nl = unpack_n(d.rg, 1.0); if (abs(cap) > 0.5) nl = vec3(sign(cap), 0.0, 0.0);
	vec3 lx = normalize(cross(vec3(0.0, 1.0, 0.0), fn)); vec3 nw = normalize(nl.x * lx + nl.y * vec3(0.0, 1.0, 0.0) + nl.z * fn); float win = smoothstep(0.7, 0.95, c.a); float wall = clamp(c.a * 2.0, 0.0, 1.0) * (1.0 - win);
	float m = texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 1.3) * 0.043).r; float st = texture(noise_tex, vec2((wpos.x + wpos.z) * 0.21, wpos.y * 0.017)).g;
	vec3 col = c.rgb * mix(vec3(1.0), tint.rgb * mix(0.86, 1.12, m) * (1.0 - 0.28 * smoothstep(0.5, 0.85, st)), wall) * (1.0 - 0.35 * wall * exp(-ly * 1.6)); vec3 irr = front_irr(nl); float a = d.b;
	ALBEDO = col * mix(1.0, 0.7, win) * (1.0 - 0.3 * wetness); NORMAL = normalize((VIEW_MATRIX * vec4(mix(nw, fn, win), 0.0)).xyz); ROUGHNESS = mix(0.8, 0.08, win); SPECULAR = mix(0.4, 0.62, win);
	vec3 r = reflect(normalize(wpos - CAMERA_POSITION_WORLD), fn); float open = smoothstep(-0.02, 0.45, r.y + (wpos.y - 14.0) * 0.007);
	IRRADIANCE = vec4(irr * mix(0.10, 1.0, a) * AMB, 1.0); RADIANCE = vec4(mix(irr * a * AMB, g_out * mix(0.32, 0.5, night), win), mix(0.72, (1.0 - open) * 0.92, win)); EMISSION = window_glow(d.a, ly, col) * win;
	v_sun = sun_static(wpos + fn * 0.28, nw);
	HAZE
}

#include "light.gdshaderinc"
