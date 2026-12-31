shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "lit.gdshaderinc"
// contact shadow of a car: how much of the sky the car hides from each point of the road (baked from its real shape)
uniform sampler2D occ : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec3 box = vec3(0.9, 1.3, 2.2);   // half width, height, half length
instance uniform float fade = 1.0;
varying flat float below; varying vec3 wpos; varying vec3 lp; varying flat vec3 ls; varying flat float share;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lp = VERTEX; ls = normalize(sun_dir * mat3(MODEL_MATRIX));
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - (0.016 + 0.085 * smoothstep(0.55, 1.25, abs(VERTEX.z) / box.z)) / max(INV_VIEW_MATRIX[3].y - wpos.y, 0.35);   // lifted towards the eye, more so beyond the wheels: never cut by a road that is not flat
	below = (CAMERA_VISIBLE_LAYERS & 1u) == 0u ? 1.0 : 0.0; if (below > 0.5) v = MODELVIEW_MATRIX * vec4(VERTEX + vec3(0.0, 0.17, 0.0), 1.0);   // seen from below the road (road_mirror.gd): the dark underside of the car
	POSITION = PROJECTION_MATRIX * v;
	vec3 o = MODEL_MATRIX[3].xyz; float s = dot(sun_color.rgb, vec3(0.3, 0.5, 0.2)) * max(sun_dir.y, 0.0); float a = dot(gi_ground_lod(o, 1.0), vec3(0.3, 0.5, 0.2)); share = gi_rp.w > 0.5 && sun_par.x > 0.5 ? s / (s + a + 1e-4) : 0.0;
}
void fragment() {
	if (below > 0.5) { vec2 e = smoothstep(vec2(0.04), vec2(-0.10), abs(lp.xz) - box.xz * vec2(0.90, 0.93)); ALBEDO = vec3(0.004); ALPHA = e.x * e.y * step(0.98, fade); }
	else {
	float a = texture(occ, UV).r * fade;
	if (share > 0.05) {   // the sun is not dimmed by a car standing beside the point, only by one in front of it
		float sh = 0.0; vec2 k = ls.xz / max(ls.y, 0.05);
		for (int i = 0; i < 5; i++) { float t = (float(i) + 0.6) / 5.0; vec2 q = abs(lp.xz + k * box.y * t); vec2 hs = box.xz * mix(vec2(1.0), vec2(0.72, 0.42), smoothstep(0.45, 0.95, t)); vec2 e = smoothstep(vec2(0.10), vec2(-0.10), q - hs); sh = max(sh, e.x * e.y); }
		a *= 1.0 - share * sun_static(wpos, vec3(0.0, 1.0, 0.0)) * (1.0 - sh);
	}
	ALBEDO = vec3(0.0); ALPHA = a * 0.985 * haze(VERTEX, INV_VIEW_MATRIX).w;
	}
}
