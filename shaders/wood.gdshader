shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#define LEAF_LIGHT
#define TREE_LIT
#define NO_TUNNEL
#define AIRY
#include "lit.gdshaderinc"
#include "wood.gdshaderinc"
// trees of the highlands: every tuft is a photograph of that very tuft on a fully modelled tree, sunlight through the crown is known in five directions
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ntex : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0); uniform float sat = 0.8; uniform float vary = 0.6; uniform float thin = 0.5; uniform float top = 14.0; uniform vec3 btint = vec3(1.0); uniform float bscale = 0.55;
varying vec3 lpos; varying vec3 lnrm; varying vec3 vn; varying float leaf; varying float rnd; varying float v_can; varying float v_self; varying vec3 wp;
void vertex() {
	leaf = COLOR.r; lpos = VERTEX; lnrm = NORMAL; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * 0.37 + o.z * 0.61); float k = COLOR.b;
	vec3 sd = -normalize(vec3(sun_mat[0].z, sun_mat[1].z, sun_mat[2].z)); vec3 od = normalize(sd * mat3(MODEL_MATRIX)); vec3 q2 = od * od; v_self = dot(q2, vec3(od.x > 0.0 ? CUSTOM0.r : CUSTOM0.g, od.y > 0.0 ? UV2.x : UV2.x * 0.3, od.z > 0.0 ? CUSTOM0.b : CUSTOM0.a));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME * 1.3 + o.x * 0.13 + o.z * 0.09; float gust = 0.65 + 0.35 * sin(TIME * 0.31 + o.x * 0.011 + o.z * 0.017);
	VERTEX.x += (sin(t + w.y * 0.35) * 0.060 + sin(t * 2.9 + w.x * 1.7 + w.z) * 0.020 * leaf) * k * gust; VERTEX.z += (cos(t * 0.83 + w.y * 0.3) * 0.050 + cos(t * 3.3 + w.z * 2.1) * 0.018 * leaf) * k * gust;
	wp = w; float cn = land_on > 0.5 ? textureLod(land_vis, o.xz * 0.0001220703125 + 0.5, 0.0).w : 0.0; v_can = mix(1.0, smoothstep(0.05, 0.85, (w.y - o.y) / max(top * length(MODEL_MATRIX[1].xyz), 0.1)), cn * 0.80); vn = (VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * NORMAL, 0.0)).xyz;
}
void fragment() {
	float self = v_self;
	if (leaf > 0.5) {
		vec2 sz = vec2(textureSize(tex, 0)); vec2 du1 = dFdx(UV), du2 = dFdy(UV); float f1 = dot(du1 * sz, du1 * sz), f2 = dot(du2 * sz, du2 * sz); float mip = clamp(0.5 * log2(max(max(min(f1, f2), max(f1, f2) * 0.12), 1e-6)) - 0.55, 0.0, 5.0);
		vec4 c = textureLod(tex, UV, mip); vec3 nt = textureLod(ntex, UV, max(mip - 1.0, 0.0)).rgb; vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); float gz = abs(dot(normalize(cross(dp1, dp2)), VIEW));
		ALPHA = clamp(c.a * (1.0 + mip * 0.20), 0.0, 1.0) * smoothstep(0.05, 0.28, gz); ALPHA_SCISSOR_THRESHOLD = 0.42;
		float dt = du1.x * du2.y - du2.x * du1.y; vec3 T = normalize((dp1 * du2.y - dp2 * du1.y) * sign(dt) + 1e-6); vec3 B = normalize((dp2 * du1.x - dp1 * du2.x) * -sign(dt) + 1e-6); vec2 nd = nt.rg * 2.0 - 1.0; vec3 n = normalize(normalize(vn) + (T * nd.x + B * nd.y) * 0.85); NORMAL = n;
		// leaves right in front of the lens dissolve, so the road and the car stay in view
		float nz = -VERTEX.z; if (nz < 3.4 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > smoothstep(0.9, 3.4, nz)) discard;
		float cl = texture(noise_tex, lpos.xz * 0.043 + lpos.y * vec2(0.031, 0.017) + rnd * 7.0).r; vec3 a = leaf_tone(c.rgb, rnd, cl, sat, tint, vary, night); float ao = clamp(mix(COLOR.g, nt.b, 0.75), 0.0, 1.0); vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		CROWN_LIGHT(a, ao, self, v_can, wn, wp, thin)
	} else {
		vec3 n = normalize(vn); vec2 w2 = lnrm.xz * lnrm.xz; w2 *= w2; w2 /= w2.x + w2.y + 1e-4; vec3 b = texture(bark, vec2(lpos.z, -lpos.y) * bscale).rgb * w2.x + texture(bark, vec2(lpos.x, -lpos.y) * bscale + 0.37).rgb * w2.y; float bl = dot(b, vec3(0.33)); b = mix(vec3(bl) * vec3(1.0, 0.985, 0.95), b, 0.75) * btint; float ms = texture(noise_tex, vec2(lpos.x + lpos.z, lpos.y) * 0.21 + rnd).g; b = mix(b, vec3(0.040, 0.052, 0.018) * (0.5 + bl * 5.0), 0.75 * smoothstep(3.4, 0.0, lpos.y + ms * 2.2) * smoothstep(0.35, 0.7, ms));   // moss where it stays damp
		float bh = bl * 0.20 * clamp(1.0 + VERTEX.z * 0.03, 0.0, 1.0); vec3 sx = dFdx(VERTEX), sy = dFdy(VERTEX); vec3 r1 = cross(sy, n), r2 = cross(n, sx); float dt = dot(sx, r1); n = normalize(abs(dt) * n - sign(dt) * (dFdx(bh) * r1 + dFdy(bh) * r2) + 1e-9); NORMAL = n;     // furrows
		float ao = clamp(COLOR.g * 1.1, 0.0, 1.0); ALBEDO = b * mix(1.0, 0.6, wetness); ROUGHNESS = mix(0.9, 0.55, wetness); SPECULAR = 0.3; IRRADIANCE = vec4(gi_cube(wp, (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz) * mix(0.15, 1.0, ao) * mix(0.45, 1.0, v_can), 1.0); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * mix(0.05, 1.0, smoothstep(0.02, 0.9, self)) * mix(0.25, 1.0, v_can); BACKLIGHT = vec3(0.0);
	}
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
