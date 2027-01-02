shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx, shadows_disabled;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
uniform float gain = 1.0;
varying vec3 wpos; varying flat vec2 par;   // seed and kind, half width (0: the cabinet)
varying flat vec2 hs;
void vertex() { wpos = VERTEX; par = UV2; hs = CUSTOM0.xy; }
void fragment() {
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (par.y < 0.5) { ALBEDO = vec3(0.022, 0.023, 0.026); ROUGHNESS = 0.55; SPECULAR = 0.4; METALLIC = 0.0; }
	else {
		bool tall = mod(floor(par.x * 0.5), 2.0) > 0.5; vec3 st = scr_now(fract(par.x), tall); float el = st.z; vec2 uv = UV; vec2 px = fwidth(uv) * (tall ? vec2(240.0, 480.0) : vec2(640.0, 360.0)); float lod = max(log2(max(px.x, px.y)), 0.0);
		vec2 z = (uv - 0.5) / (1.0 + 0.010 * el) + 0.5;   // a slow push in
		float ed = uv.x + (uv.y - 0.5) * 0.25 - (smoothstep(0.0, 0.9, el) * 1.5 - 0.25); vec3 c = scr_pix(z, int(st.x), tall, lod); if (ed > 0.0) c = scr_pix((uv - 0.5) / 1.07 + 0.5, int(st.y), tall, lod); c += vec3(1.0, 0.9, 0.8) * exp(-abs(ed) * 46.0) * step(el, 0.95) * 0.9;
		// diodes: a black grid that shows from near by
		vec2 g = uv * hs * 2.0 / 0.05; vec2 gw = fwidth(g); float k = 1.0 - smoothstep(0.25, 0.7, max(gw.x, gw.y)); vec2 q = abs(fract(g) - 0.5); float dot_ = 1.0 - smoothstep(0.26, 0.42, length(q)); c *= mix(1.0, dot_ * 2.1, k);
		vec2 pn = uv * hs * 2.0 / 0.96; vec2 pw = fwidth(pn) * 1.2 + 0.006; vec2 pj = smoothstep(vec2(0.0), pw, abs(fract(pn - 0.5) - 0.5)); c *= mix(0.93, 1.0, pj.x * pj.y);   // joints of the panels
		c *= c * 0.35 + 0.65; float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); ALBEDO = vec3(0.018); ROUGHNESS = 0.5; SPECULAR = 0.12; EMISSION = c * gain * mix(0.55, 1.0, smoothstep(0.05, 0.6, ndv));
	}
	IRRADIANCE = vec4(gi_cube(wpos, wn), 1.0); v_sun = sun_static(wpos, wn);
	HAZE
}
#include "light.gdshaderinc"
