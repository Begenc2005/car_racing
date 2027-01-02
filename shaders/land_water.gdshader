shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_lambert;
#define SNOWK 0.0
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// sea and lake of the highlands: colour follows the real depth, surf runs up the beach, gusts and swell never repeat visibly
uniform sampler2D wave_tex : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float calm = 1.0; uniform float silt = 0.0; uniform float level = 0.0; uniform vec3 deep = vec3(0.0040, 0.0235, 0.0330); uniform vec3 mid = vec3(0.012, 0.085, 0.090); uniform vec3 sand = vec3(0.30, 0.265, 0.20);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 oct(vec2 p, float a, float s, vec2 v, float t) { float c = cos(a), d = sin(a); vec2 q = vec2(c * p.x - d * p.y, d * p.x + c * p.y) / s + v * t; vec3 w = texture(wave_tex, q).rgb; vec2 n = w.xy * 2.0 - 1.0; return vec3(c * n.x + d * n.y, -d * n.x + c * n.y, w.z * 2.0 - 1.0); }
void fragment() {
	float d = length(VERTEX); vec2 p = wpos.xz; float t = TIME; vec3 V = normalize(CAMERA_POSITION_WORLD - wpos);
	vec2 uv = p * 0.0001220703125 + 0.5; float in_ = step(0.001, min(min(uv.x, uv.y), 1.0 - max(uv.x, uv.y))); float bed = mix(-60.0, textureLod(land_h, uv, 0.0).r * 1600.0 - 150.0, in_); float dep = max(wpos.y - bed, 0.0);
	vec3 g0 = texture(noise_tex, p * 0.00043 + vec2(0.0011, 0.0007) * t * 0.3).rgb, g1 = texture(noise_tex, p * 0.0031 - vec2(0.0021, 0.0033) * t * 0.5).rgb; float gust = smoothstep(0.30, 0.68, g0.r * 0.6 + g1.g * 0.4);
	float px = max(fwidth(p.x), fwidth(p.y)); vec4 k = clamp(vec4(1.0) - vec4(px) / vec4(46.0, 16.0, 5.5, 1.7), 0.0, 1.0);   // waves finer than a pixel turn into roughness
	vec3 a = oct(p, 0.35, 211.0, vec2(0.0125, 0.0080), t), b = oct(p, 1.42, 67.0, vec2(0.021, 0.009), t), c = oct(p, 2.55, 19.3, vec2(0.040, -0.022), t), e = oct(p, 0.86, 5.1, vec2(0.10, 0.065), t), f = oct(p, 1.95, 1.63, vec2(-0.17, 0.13), t);
	float amp = mix(0.55, 1.15, gust) * calm * (1.0 + 0.6 * rain_amount) * smoothstep(0.0, 2.5, dep + 0.35); vec2 g = (a.xy * 0.10 * calm * k.x + b.xy * 0.15 * k.y + c.xy * 0.19 * k.z + e.xy * 0.16 * k.w + f.xy * 0.12 * k.w * k.w) * amp; float h = a.z * 0.35 * k.x + b.z * 0.35 * k.y + c.z * 0.30 * k.z;
	float lost = (0.010 * (1.0 - k.x) + 0.018 * (1.0 - k.y) + 0.026 * (1.0 - k.z) + 0.020 * (1.0 - k.w)) * amp * amp; vec3 n = normalize(vec3(-g.x, 1.0, -g.y)); float ct = max(dot(V, n), 0.0); float sig = sqrt(0.0018 * calm + lost);
	float F = 0.02 + 0.98 * pow(1.0 - ct, 5.0 * exp(-2.69 * sig)) / (1.0 + 22.7 * pow(sig, 1.5)); vec3 R = reflect(-V, n); R.y = abs(R.y) + sig * 1.2 * (1.0 - V.y); R = normalize(R); vec3 sky = gi_reflect(R, clamp(0.06 + sig * 1.4, 0.0, 0.5));
	vec3 amb = land_up * gi_gain; float sv = sun_static(wpos, vec3(0.0)); vec3 lit = amb * 0.85 + sun_color.rgb * max(sun_dir.y, 0.0) * sv * 0.32;
	float path = dep * (1.0 + 0.6 / max(V.y, 0.25)); vec3 tr = exp(-path * mix(vec3(0.42, 0.075, 0.060), vec3(1.15, 1.35, 1.9), silt)); vec3 body = mix(deep, mid, exp(-dep * 0.10) * 0.85 + 0.15 * clamp(h + 0.5, 0.0, 1.0)); body = mix(body, sand * mix(0.75, 1.1, g1.b), tr); body *= lit;
	float thru = pow(clamp(dot(-V, sun_dir), 0.0, 1.0), 3.0) * smoothstep(0.1, 0.7, h) * k.y; body += mid * sun_color.rgb * thru * sv * 0.30;
	// surf: lines that come in with the swell and dissolve on the sand, whitecaps outside
	float nz = texture(noise_tex, p * 0.09 + vec2(0.01, 0.02) * t).r * 0.6 + texture(noise_tex, p * 0.37 - vec2(0.02, 0.01) * t).g * 0.4; float ph = dep * mix(3.2, 7.0, 1.0 - calm) + t * 0.55 + g1.r * 4.0; float ln = smoothstep(0.70, 0.98, sin(ph) * 0.5 + 0.5) * (1.0 - smoothstep(0.3, 1.9 * calm + 0.15, dep)); float edge = 1.0 - smoothstep(0.02, 0.26 + 0.18 * sin(t * 0.55 + g1.r * 9.0), dep); float foam = clamp((ln * 1.1 + edge * 0.9) * smoothstep(0.34, 0.62, nz + 0.10 * ln) * in_, 0.0, 1.0) * mix(0.0, 1.0, smoothstep(0.5, 1.0, calm));
	float cap = smoothstep(0.55, 0.95, b.z * 0.5 + c.z * 0.5 + 0.25 * gust) * smoothstep(0.55, 0.9, gust) * smoothstep(0.42, 0.6, nz) * smoothstep(0.8, 1.0, calm) * (1.0 - smoothstep(100.0, 900.0, d)) * smoothstep(3.0, 8.0, dep); foam = max(foam, cap * 0.75);
	EMISSION = mix(mix(body, sky, clamp(F, 0.0, 1.0)), lit * 0.80, foam); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ALBEDO = vec3(0.0); METALLIC = 0.0; SPECULAR = 0.5 * (1.0 - foam); ROUGHNESS = clamp(0.10 + sig * 1.6, 0.10, 0.5); IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0); RADIANCE = vec4(0.0, 0.0, 0.0, 1.0); v_sun = sv;
	HAZE
}
#include "light.gdshaderinc"
