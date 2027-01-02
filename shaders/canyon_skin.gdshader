shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define NO_CANOPY
#define CANYON
#define NO_TUNNEL
#define AIRY
#include "lit.gdshaderinc"
#include "land_ground.gdshaderinc"
// the walls beside the road: the mesh carries beds, joints and blocks, real photographs of sandstone carry everything smaller
uniform int tod = 0; uniform vec4 portal[14]; uniform vec4 portal_d[14]; uniform int portals = 0;
varying vec3 wpos; varying vec3 gn0; varying float gao; varying float gsun;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; gn0 = normalize(CUSTOM0.xyz * 255.0 - 127.5); gao = CUSTOM0.w; gsun = tod == 0 ? COLOR.r : (tod == 1 ? COLOR.g : (tod == 2 ? COLOR.b : COLOR.a)); NORMAL = gn0; }
void fragment() {
	float dist = length(VERTEX); if (dist < 420.0) for (int i = 0; i < portals; i++) { vec3 q = wpos - portal[i].xyz; float a = dot(q.xz, portal_d[i].xy); float s = abs(dot(q.xz, vec2(-portal_d[i].y, portal_d[i].x))); if (a < 3.5 && a > -14.0 && s < portal_d[i].z && q.y > -0.6 && q.y < portal_d[i].w) discard; }
	vec3 n = normalize(gn0); Ground g = wall(wpos, n, n, dist, gao, dFdx(wpos), dFdy(wpos)); vec3 c = mix(vec3(dot(g.c, vec3(0.3, 0.6, 0.1))), g.c, mix(1.0, 0.60, night)); vec3 wn = g.n; float cav = g.ao;
	float wt = wetness * (0.35 + 0.65 * smoothstep(0.1, 0.5, n.y)); ALBEDO = c * (1.0 - 0.45 * wt); ROUGHNESS = mix(g.rough, 0.34, wt); SPECULAR = mix(0.26, 0.45, wt); METALLIC = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 e = land_amb(wpos + n * 1.5, wn) * gi_gain * cav; e *= mix(vec3(1.0), vec3(1.10, 0.96, 0.86), 1.0 - gao); IRRADIANCE = vec4(e, 1.0); RADIANCE = vec4(e * 0.32, 0.85); v_sun = gsun * cloud_shade(wpos) * mix(0.6, 1.0, cav / max(gao, 0.05)); EMISSION = c * headbeam(wpos);
	HAZE
}
#include "light.gdshaderinc"
