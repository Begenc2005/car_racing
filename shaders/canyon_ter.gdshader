shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define NO_CANOPY
#define CANYON
#define NO_TUNNEL
#define AIRY
#include "lit.gdshaderinc"
#include "land_ground.gdshaderinc"
// height field drawn as a quad tree of equal grids; every level melts into the next coarser one before it is swapped
varying vec3 wpos; uniform vec4 portal[14]; uniform vec4 portal_d[14]; uniform int portals = 0; uniform sampler2D carve : hint_default_black, filter_linear, repeat_disable; uniform float skin_r = 0.0; uniform vec2 wood_d = vec2(900.0, 1500.0);
float hgt(vec2 p) { return textureLod(land_h, (p + 4096.0) / 8192.0, 0.0).r * 1600.0 - 150.0; }
// a coarse grid would cut thin walls into saw teeth: far away every point takes the mean of the ground around it
float hfar(vec2 p, float r) { float h = hgt(p); if (r < 0.5) return h; float d = r * 0.72; float m = hgt(p + vec2(r, 0.0)) + hgt(p - vec2(r, 0.0)) + hgt(p + vec2(0.0, r)) + hgt(p - vec2(0.0, r)) + hgt(p + vec2(d, d)) + hgt(p - vec2(d, d)) + hgt(p + vec2(d, -d)) + hgt(p - vec2(d, -d)); return mix(m * 0.125, h, 0.24); }
void vertex() {
	float cell = INSTANCE_CUSTOM.x; vec2 org = MODEL_MATRIX[3].xz; vec2 g = VERTEX.xz; vec2 p = org + g * cell + 1.0; float y = hgt(p); float d = distance(vec3(p.x, y, p.y), CAMERA_POSITION_WORLD); float k = clamp((d - INSTANCE_CUSTOM.y) / max(INSTANCE_CUSTOM.z - INSTANCE_CUSTOM.y, 0.01), 0.0, 1.0);
	vec2 fr = fract(g * 0.5) * 2.0; g -= fr * k; p = org + g * cell + 1.0; y = hfar(p, 0.36 * max(cell * (1.0 + k) - 6.0, 0.0));      // + 1: corners sit exactly on the samples of the map, plants and roads use the same heights
	if (d < skin_r) y -= textureLod(carve, (p + 4096.0) / 8192.0, 0.0).r * 10.0 * (1.0 - smoothstep(skin_r * 0.80, skin_r * 0.97, d));      // the walls are a mesh of their own here
	wpos = vec3(p.x, y, p.y); VERTEX = wpos - MODEL_MATRIX[3].xyz; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float dist = length(VERTEX);
	if (dist < 420.0) for (int i = 0; i < portals; i++) { vec3 q = wpos - portal[i].xyz; float a = dot(q.xz, portal_d[i].xy); float s = abs(dot(q.xz, vec2(-portal_d[i].y, portal_d[i].x))); if (a < 1.2 && a > -14.0 && s < portal_d[i].z && q.y > -0.6 && q.y < portal_d[i].w) discard; }
	vec2 nx = texture(nrm_t, wpos.xz * 0.0001220703125 + 0.5).rg * 2.0 - 1.0; vec3 wn = normalize(vec3(nx.x, sqrt(max(1.0 - dot(nx, nx), 0.02)), nx.y));
	Ground g = ground(wpos, wn, dist); vec4 vs = textureLod(land_vis, wpos.xz * 0.0001220703125 + 0.5, 0.0);
	// seen from afar the woods are part of the ground: dark crowns with light between them
	float cf = vs.w * smoothstep(wood_d.x, wood_d.y, dist); if (cf > 0.01) { float t = texture(noise_tex, wpos.xz * 0.031).g; g.c = mix(g.c, mix(vec3(0.022, 0.036, 0.014), vec3(0.050, 0.070, 0.022), t), cf * 0.85); }
	float wt = wetness; ALBEDO = g.c * (1.0 - 0.45 * wt); ROUGHNESS = mix(g.rough, g.rough * 0.55, wt); SPECULAR = mix(0.22, 0.45, wt); METALLIC = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(g.n, 0.0)).xyz);
	vec3 e = land_amb(wpos, g.n) * gi_gain * g.ao; e *= 1.0 - 0.58 * vs.w * (1.0 - cf); IRRADIANCE = vec4(e, 1.0); RADIANCE = vec4(e * 0.30, 0.85); v_sun = sun_static(wpos, wn);
	HAZE
}
#include "light.gdshaderinc"
