shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define NO_CANOPY
#define CANYON
#define NO_TUNNEL
#define AIRY
#include "lit.gdshaderinc"
#include "land_ground.gdshaderinc"
// loose stones: the shape is scanned, the colour belongs to the beds they fell from
uniform float reach = 60.0;
varying vec3 wp; varying vec3 wn; varying vec3 lp; varying vec3 ln; varying vec2 rnd; varying float up;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); float d = distance(o, CAMERA_POSITION_WORLD); float e = reach * clamp(0.22 + s * 4.5, 0.0, 1.0); float k = 1.0 - smoothstep(e * 0.75, e * 0.98, d);
	rnd = vec2(hash21(o.xz * 3.7), hash21(o.zx * 5.3 + 1.7)); lp = VERTEX * s + vec3(rnd, rnd.x + rnd.y) * 3.0; ln = NORMAL; up = VERTEX.y; VERTEX *= k; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float dist = length(VERTEX); vec3 n = normalize(wn); vec3 w = pow(abs(normalize(ln)), vec3(4.0)); w /= w.x + w.y + w.z; vec3 dx = dFdx(lp), dy = dFdy(lp); Tx t = tri(lp, w, rnd.x > 0.45 ? 3.0 : 5.0, 0.95, dx, dy, vec2(0.0), 1.0); vec2 uv = wp.xz * 0.0001220703125 + 0.5;
	vec3 m = warm(textureLod(alb, uv, 3.0).rgb); float lm = dot(m, vec3(0.3, 0.6, 0.1)); vec3 p = rnd.y < 0.42 ? vec3(0.300, 0.165, 0.110) : (rnd.y < 0.72 ? vec3(0.400, 0.285, 0.200) : (rnd.y < 0.90 ? vec3(0.175, 0.105, 0.080) : vec3(0.330, 0.300, 0.265))); vec3 c = mix(p, m, 0.38) * mix(0.75, 1.15, rnd.x) * mix(1.0, lm * 3.6, 0.35) * clamp(t.c * 5.0, 0.15, 2.8);
	float du = smoothstep(0.45, 0.95, n.y) * (1.0 - t.h) * 0.55 + (1.0 - smoothstep(-0.26, -0.02, up)) * 0.65; c = earthy(mix(c, m, clamp(du, 0.0, 0.8))); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.60, night)); float ao = mix(0.35, 1.0, smoothstep(-0.30, 0.16, up)) * t.ao;
	vec3 nn = normalize(n + t.n * 0.55); ALBEDO = c * (1.0 - 0.45 * wetness); ROUGHNESS = mix(clamp(t.r, 0.6, 0.95), 0.35, wetness); SPECULAR = mix(0.25, 0.45, wetness); METALLIC = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	vec3 e = land_amb(wp, nn) * gi_gain * ao; IRRADIANCE = vec4(e, 1.0); RADIANCE = vec4(e * 0.32, 0.85); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)); EMISSION = c * headbeam(wp);
	HAZE
}
#include "light.gdshaderinc"
