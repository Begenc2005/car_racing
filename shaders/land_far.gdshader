shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// the ranges beyond the map
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; varying vec3 wpos; varying vec3 wn; varying float sh;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; sh = COLOR.r; }
void fragment() {
	vec3 n = normalize(wn); vec3 n1 = texture(noise_tex, wpos.xz * 0.0019).rgb, n2 = texture(noise_tex, wpos.xz * 0.011).rgb; float sl = 1.0 - n.y;
	float rk = smoothstep(0.24, 0.40, sl + (n2.r - 0.5) * 0.22) ; rk = max(rk, smoothstep(700.0, 1050.0, wpos.y + (n1.g - 0.5) * 260.0)); vec3 c = mix(mix(vec3(0.030, 0.046, 0.016), vec3(0.085, 0.090, 0.034), smoothstep(0.48, 0.66, n1.r)), mix(vec3(0.120, 0.118, 0.114), vec3(0.205, 0.200, 0.192), n2.g), rk);
	float sn = smoothstep(720.0, 1180.0, wpos.y + (n1.b - 0.5) * 420.0 + (n2.b - 0.5) * 180.0 - sl * 620.0 - n.z * 170.0); c = mix(c, vec3(0.76, 0.78, 0.82), sn);
	ALBEDO = c; ROUGHNESS = 0.95; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); float k = 0.5 + 0.5 * n.y; IRRADIANCE = vec4((land_up * k * (1.0 + land_dir.w * dot(n, land_dir.xyz)) + land_gnd * (1.0 - k)) * gi_gain * 0.85, 1.0); RADIANCE = vec4(0.0, 0.0, 0.0, 1.0); v_sun = sh * cloud_shade(wpos);
	HAZE
}
#include "light.gdshaderinc"
