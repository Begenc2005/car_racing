shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_lambert;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
// Sea and harbour: travelling waves, sky and skyline mirrored with a rough-sea Fresnel term, sun glitter, whitecaps.
uniform sampler2D wave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color = vec3(0.020, 0.105, 0.125);
uniform float calm = 1.0;   // 1 open sea, lower: sheltered lake
uniform vec3 shallow : source_color = vec3(0.07, 0.30, 0.30);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(VERTEX); vec2 p = wpos.xz; float t = TIME; float near = 1.0 - smoothstep(30.0, 220.0, d);
	// swell, wind waves and ripples; gusts darken whole patches of the surface
	vec3 s0 = texture(wave_tex, p / 173.0 + vec2(0.006, 0.004) * t).rgb; vec3 a = texture(wave_tex, p / 47.0 + vec2(0.014, 0.010) * t).rgb; vec3 b = texture(wave_tex, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p / 17.0 - vec2(0.028, -0.018) * t).rgb; vec3 c = texture(wave_tex, mat2(vec2(0.28, -0.96), vec2(0.96, 0.28)) * p / 5.3 + vec2(0.07, 0.045) * t).rgb;
	float gust = smoothstep(0.30, 0.75, texture(wave_tex, p / 610.0 + vec2(0.0016, 0.0011) * t).b * 0.6 + s0.b * 0.4); float amp = mix(0.62, 1.25, gust) * (1.0 + 0.5 * rain_amount) * calm;
	vec2 g = ((s0.xy - 0.5) * 0.36 + (a.xy - 0.5) * 0.50 + (b.xy - 0.5) * 0.52 + (c.xy - 0.5) * 0.42 * near) * amp; float h = s0.z * 0.25 + a.z * 0.45 + b.z * 0.30;
	g *= mix(0.55, 1.0, 1.0 / (1.0 + d * 0.004)); vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 V = normalize(CAMERA_POSITION_WORLD - wpos); float ct = max(dot(V, n), 0.0); float sig = clamp(0.10 + d * 0.0006, 0.10, 0.24) * mix(0.8, 1.15, gust) * mix(0.45, 1.0, calm);   // slope spread that is too fine to see
	float F = 0.02 + 0.98 * pow(1.0 - ct, 5.0 * exp(-2.69 * sig)) / (1.0 + 22.7 * pow(sig, 1.5));
	vec3 R = reflect(-V, n); R.y = max(abs(R.y), 0.02) + sig * 0.95 * (1.0 - V.y); R = normalize(R);
	vec3 sky = gi_rp.w > 0.5 ? gi_reflect(R, 0.12) : sun_color.rgb * 0.15;
	vec3 body = mix(deep, shallow, clamp((h - 0.45) * 1.3 + 0.12, 0.0, 1.0) * mix(1.0, 0.35, gust)); vec3 amb = gi_reflect(vec3(0.0, 1.0, 0.0), 0.9);
	float sunl = clamp(sun_dir.y, 0.0, 1.0); body *= amb * 0.75 + sun_color.rgb * sunl * 0.32;
	// light shining through the thin crest of a wave that stands against the sun
	float thru = pow(clamp(dot(-V, sun_dir), 0.0, 1.0), 3.0) * smoothstep(0.52, 0.75, h) * near; body += shallow * sun_color.rgb * thru * 0.22;
	float cap = smoothstep(0.70, 0.80, a.z * 0.55 + b.z * 0.45) * smoothstep(0.45, 0.65, gust) * smoothstep(0.35, 0.6, c.z) * (1.0 - smoothstep(60.0, 500.0, d));
	EMISSION = mix(mix(body, sky, clamp(F, 0.0, 1.0)), (amb + sun_color.rgb * sunl * 0.3) * 0.8, cap * 0.7 * smoothstep(0.6, 1.0, calm));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ALBEDO = vec3(0.0); METALLIC = 0.0; SPECULAR = 0.5; ROUGHNESS = clamp(0.16 + sig * 0.9, 0.16, 0.45); IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0); RADIANCE = vec4(0.0, 0.0, 0.0, 1.0); v_sun = 1.0;
	HAZE
}
#include "light.gdshaderinc"
