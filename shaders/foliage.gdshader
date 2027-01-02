shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#define LEAF_LIGHT
#define TREE_LIT
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ntex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0); uniform float vary = 1.0; uniform float sat = 0.98;
uniform float wind = 1.0; uniform float near_cut = 0.0; uniform float mip_bias = -0.7; uniform vec3 crown = vec3(5.2, 2.9, 2.7);   // crown centre height, radius, half height
uniform float bark_tri = 0.0; varying vec3 lpos; varying vec3 lnrm; varying float v_thru; varying vec3 wps; varying float v_can;
varying float leaf; varying vec3 wp; varying float rnd;
void vertex() {
	leaf = COLOR.r; lpos = VERTEX; lnrm = NORMAL; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * 0.37 + o.z * 0.61);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = COLOR.b * wind;
	float t = TIME * 1.3 + o.x * 0.13 + o.z * 0.09; VERTEX.x += (sin(t + w.y * 0.35) * 0.055 + sin(t * 2.9 + w.x * 1.7 + w.z) * 0.022 * leaf) * k; VERTEX.z += (cos(t * 0.83 + w.y * 0.3) * 0.045 + cos(t * 3.3 + w.z * 2.1) * 0.02 * leaf) * k;
	wp = w; vec3 sd = -normalize(vec3(sun_mat[0].z, sun_mat[1].z, sun_mat[2].z)); vec3 od = normalize(sd * mat3(MODEL_MATRIX)); vec3 q = (VERTEX - vec3(0.0, crown.x, 0.0)) / crown.yzy; vec3 dq = od / crown.yzy;
	float qa = dot(dq, dq), qb = dot(q, dq), qc = dot(q, q) - 1.0; float th = qc < 0.0 ? (-qb + sqrt(max(qb * qb - qa * qc, 0.0))) / qa : 0.0; v_thru = exp(-th * 0.45);
	wps = wp; v_can = 1.0; if (land_on > 0.5) { float cn = textureLod(land_vis, o.xz * 0.0001220703125 + 0.5, 0.0).w; v_can = mix(1.0, smoothstep(0.05, 0.85, (w.y - o.y) / max((crown.x + crown.z) * length(MODEL_MATRIX[1].xyz), 0.1)), cn * 0.85); }
	if (near_cut > 0.0) {   // distant tree: one photograph that turns towards the viewer, lit like a round crown
		if (distance(INSTANCE_CUSTOM.xyz, CAMERA_POSITION_WORLD) < near_cut || UV2.y > 0.5) VERTEX = vec3(0.0, -400.0, 0.0);
		else {
			float sc = length(MODEL_MATRIX[0].xyz); vec3 tc = CAMERA_POSITION_WORLD - o; tc.y = 0.0; tc = normalize(tc + vec3(1e-4)); vec3 rt = vec3(tc.z, 0.0, -tc.x); float x = UV2.x * (fract(rnd * 7.3) > 0.5 ? 1.0 : -1.0); float y = VERTEX.y;
			vec3 ws = o + (rt * x + vec3(0.0, y, 0.0)) * sc; vec3 c2 = vec3(x / crown.y, (y - crown.x) / crown.z, 0.0); c2.z = sqrt(max(1.0 - dot(c2.xy, c2.xy), 0.04)); vec3 n = normalize(rt * c2.x + vec3(0.0, c2.y * 0.9 + 0.12, 0.0) + tc * c2.z * 0.8);
			wp = o + vec3(0.0, crown.x * sc, 0.0); wps = wp + sd * (max(crown.y, crown.z) + 0.6) * sc; vec3 lq = vec3(dot(sd, rt) / crown.y, sd.y / crown.z, dot(sd, tc) / crown.y); float la = dot(lq, lq), lb = dot(c2 * 0.92, lq), lc = dot(c2, c2) * 0.85 - 1.0; v_thru = exp(-max((-lb + sqrt(max(lb * lb - la * lc, 0.0))) / la, 0.0) * 0.45);
			NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n); VERTEX = (inverse(MODEL_MATRIX) * vec4(ws, 1.0)).xyz; if (rnd > 0.5) UV.y += 0.5;
		}
	}
}
void fragment() {
	if (leaf > 0.5) {
		// sharp mip choice: follow the shorter footprint axis, the temporal filter cleans up the rest (no smeared "paint stroke" cards)
		vec2 sz = vec2(textureSize(tex, 0)); vec2 du1 = dFdx(UV), du2 = dFdy(UV); float f1 = dot(du1 * sz, du1 * sz), f2 = dot(du2 * sz, du2 * sz); float mip = clamp(0.5 * log2(max(max(min(f1, f2), max(f1, f2) * 0.10), 1e-6)) + mip_bias, 0.0, 6.0);
		vec4 c = textureLod(tex, UV, mip); vec3 nt = textureLod(ntex, UV, mip).rgb;
		vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); float dt = du1.x * du2.y - du2.x * du1.y; vec3 T = normalize((dp1 * du2.y - dp2 * du1.y) * sign(dt) + 1e-6); vec3 B = normalize((dp2 * du1.x - dp1 * du2.x) * -sign(dt) + 1e-6);
		vec2 nd = (nt.rg * 2.0 - 1.0); NORMAL = normalize(NORMAL + (T * nd.x + B * nd.y) * 0.9);
		// leaves right in front of the lens dissolve, so the street and the car stay in view
		float nz = -VERTEX.z; if (nz < 3.4 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > smoothstep(0.9, 3.4, nz)) discard;
		float lum = dot(c.rgb, vec3(0.3, 0.6, 0.1)); float dead = clamp((c.r - c.g * 1.04) / max(c.r, 1e-3) * 5.0, 0.0, 1.0); c.rgb = mix(c.rgb, vec3(lum) * vec3(1.00, 0.86, 0.66) * 0.62, dead * 0.8); vec3 a = max(mix(vec3(lum), c.rgb, sat), 0.0) * tint * mix(vec3(1.0), mix(vec3(0.92, 1.00, 0.80), vec3(1.30, 1.16, 0.88), rnd), vary);
		a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))) * vec3(1.02, 1.0, 0.94), a, mix(1.0, 0.62, night));   // lamp light has little green in it
		float ao = COLOR.g * mix(0.25, 1.0, smoothstep(0.15, 0.95, nt.b)); ALBEDO = a * mix(0.55, 0.95, COLOR.g);
		float gz = abs(dot(normalize(cross(dp1, dp2)), VIEW)); ALPHA = clamp(c.a * (1.0 + mip * 0.16), 0.0, 1.0) * smoothstep(0.12, 0.45, gz); ALPHA_SCISSOR_THRESHOLD = 0.45; ROUGHNESS = mix(0.62, 0.35, wetness); SPECULAR = 0.12; BACKLIGHT = a * vec3(0.90, 1.0, 0.22) * 0.55;
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 gE = gi_cube(wp, normalize(wn * 0.8 + vec3(0.0, 0.35, 0.0))); IRRADIANCE = vec4(gE * mix(0.30, 1.15, ao) * mix(0.45, 1.0, v_can), 1.0); RADIANCE = vec4(gE * 0.25 * ao, 0.92);
		// light that has to cross the crown: distance to the leaf shell towards the sun
		v_sun = mix(0.10, 1.0, sun_static(wps, vec3(0.0))) * mix(0.30, 1.0, ao) * mix(0.45, 1.0, v_thru) * mix(0.18, 1.0, v_can);
	} else { vec3 b; if (bark_tri > 0.5) { vec2 w2 = lnrm.xz * lnrm.xz; w2 *= w2; w2 /= w2.x + w2.y + 1e-4; b = texture(bark, vec2(lpos.z, -lpos.y) * 0.85).rgb * w2.x + texture(bark, vec2(lpos.x, -lpos.y) * 0.85 + 0.37).rgb * w2.y; } else b = texture(bark, UV * vec2(1.0, 1.6)).rgb; b = mix(vec3(dot(b, vec3(0.33))) * vec3(1.0, 0.985, 0.95), b, 0.45) * 0.50; b = mix(b, b * vec3(0.80, 1.02, 0.62), 0.55 * smoothstep(2.6, 0.1, lpos.y) * smoothstep(0.02, 0.14, b.g));      // a little moss near the ground
		 { float bh = dot(b, vec3(0.33)) * 0.16 * clamp(1.0 + VERTEX.z * 0.045, 0.0, 1.0); vec3 sx = dFdx(VERTEX), sy = dFdy(VERTEX); vec3 r1 = cross(sy, NORMAL), r2 = cross(NORMAL, sx); float dt = dot(sx, r1); NORMAL = normalize(abs(dt) * NORMAL - sign(dt) * (dFdx(bh) * r1 + dFdy(bh) * r2) + 1e-9); }     // furrows in the bark
		ALBEDO = b; ROUGHNESS = 0.9; IRRADIANCE = vec4(gi_cube(wp, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) * COLOR.g, 1.0); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * mix(0.1, 1.0, v_can); BACKLIGHT = vec3(0.0); }
	HAZE BACKLIGHT *= hz_.w;
}

#include "light.gdshaderinc"
