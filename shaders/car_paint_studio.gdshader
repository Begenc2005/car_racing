shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Three-layer automotive paint: pigment + metallic flakes + clearcoat, with rain beading and road dirt.
uniform vec3 base_color : source_color = vec3(0.5, 0.0, 0.0);
uniform vec3 edge_color : source_color = vec3(0.1, 0.0, 0.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.55;
uniform float roughness : hint_range(0.0, 1.0) = 0.38;
uniform float coat : hint_range(0.0, 1.0) = 1.0;
uniform float coat_rough : hint_range(0.0, 1.0) = 0.03;
uniform float flakes : hint_range(0.0, 1.0) = 0.6;
uniform float dirt : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D flake_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform float wetness;
varying vec3 opos;
varying vec3 onrm;
#include "trim.gdshaderinc"
void vertex() { opos = VERTEX; onrm = NORMAL; }
void fragment() {
	float ao = COLOR.r;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fr = pow(1.0 - ndv, 2.5);
	vec3 a = abs(onrm); vec2 fuv = a.x > a.y && a.x > a.z ? opos.zy : (a.y > a.z ? opos.xz : opos.xy);
	float fade = clamp(1.0 - length(VERTEX) * 0.12, 0.0, 1.0);
	vec3 fl = texture(flake_tex, fuv * 9.0).xyz * 2.0 - 1.0;
	float spark = pow(clamp(dot(normalize(fl + vec3(0.0, 0.0, 0.35)), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 6.0);
	vec3 col = mix(base_color, edge_color, fr * 0.8);
	col *= mix(1.0, 0.75 + 0.6 * spark, flakes * fade);
	float grime = 0.0;
	if (dirt > 0.001) {
		float n = texture(noise_tex, fuv * 0.6).r;
		grime = dirt * smoothstep(0.75, 0.05, opos.y) * smoothstep(0.25, 0.7, n + 0.2);
	}
	col = mix(col, vec3(0.12, 0.105, 0.09), grime * 0.7);
	vec3 tr = trim_at(opos, onrm); col = mix(col, vec3(0.007), tr.r); col = mix(col, vec3(0.42, 0.008, 0.006), tr.b); col *= 1.0 - 0.9 * tr.g;
	ALBEDO = col;
	METALLIC = metallic * (1.0 - grime) * (1.0 - max(tr.r, tr.b)) * (1.0 - tr.g);
	ROUGHNESS = mix(roughness, 0.85, grime);
	SPECULAR = 0.5;
	vec3 n2 = vec3(fl.xy * 0.10 * flakes * fade, 1.0);
	NORMAL = normalize(NORMAL + (TANGENT * n2.x + BINORMAL * n2.y) * step(0.001, dot(TANGENT, TANGENT)));
	CLEARCOAT = coat * (1.0 - grime) * (1.0 - tr.g);
	vec3 dn1 = dFdx(NORMAL), dn2 = dFdy(NORMAL); float sv = min((dot(dn1, dn1) + dot(dn2, dn2)) * 0.6, 0.25); ROUGHNESS = sqrt(ROUGHNESS * ROUGHNESS + sv);   // no glitter along panel gaps
	CLEARCOAT_ROUGHNESS = sqrt(pow(mix(coat_rough, 0.35, grime), 2.0) + sv);
	AO = ao * (1.0 - 0.8 * tr.g);
	AO_LIGHT_AFFECT = 0.35;
}
