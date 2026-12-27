shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
// raindrops bursting on the road: every quad is one impact after another, scattered over the ground around the eye
#include "lit.gdshaderinc"
#include "mirror.gdshaderinc"
varying vec2 q; varying flat vec4 st; varying flat vec3 col;
void vertex() {
	float id = UV2.x; float h = hash21(vec2(id, 1.7)); float per = 0.15 + 0.11 * h; float tt = TIME / per + h * 17.0; float cy = mod(floor(tt), 977.0); float ph = fract(tt);
	vec2 rn = vec2(hash21(vec2(id * 1.13, cy * 0.73)), hash21(vec2(cy * 1.31 + 0.5, id * 0.77 + 3.1))) * 16.0; vec3 c = CAMERA_POSITION_WORLD; vec2 f = normalize(-INV_VIEW_MATRIX[2].xz + 1e-5);
	vec2 p = rn + 16.0 * floor((c.xz + f * 6.5 - rn) / 16.0 + 0.5); float y = (mir_p.w - mir_p.x * p.x - mir_p.z * p.y) / max(mir_p.y, 0.5); vec3 o = vec3(p.x, y + 0.004, p.y); float d = distance(o, c);
	float s = mix(0.016, 0.040, fract(h * 7.3)) * (1.0 + d * 0.035); q = UV * 2.0 - 1.0; float on = step(0.5, dot(mir_p.xyz, mir_p.xyz)) * rain_amount * step(in_tunnel(o), 0.5) * smoothstep(16.0, 11.0, d) * smoothstep(0.6, 1.6, d);
	vec3 rt = INV_VIEW_MATRIX[0].xyz; VERTEX = on > 0.01 ? o + rt * q.x * s + vec3(0.0, (q.y * 0.5 + 0.5) * s * 1.5, 0.0) : vec3(0.0, -500.0, 0.0); st = vec4(ph, h, on, 0.0);
	col = gi_ground_lod(o, 1.0) * 0.34 + headbeam(o) * 0.08 + vec3(0.002);
}
void fragment() {
	float t = st.x; float a = 0.0; vec2 p = vec2(q.x, q.y * 0.5 + 0.5);
	for (int i = 0; i < 5; i++) { float k = (float(i) - 2.0) * 0.36 + (fract(st.y * (13.1 + float(i) * 7.7)) - 0.5) * 0.25; float v = 2.3 + fract(st.y * (5.3 + float(i) * 3.1)) * 1.3; vec2 e = p - vec2(k * (0.25 + t * 1.5), max(v * t - 3.4 * t * t, 0.0) * 0.9 + 0.05); a += smoothstep(0.17, 0.05, length(e * vec2(1.0, 0.8))) * (1.0 - t); }
	a += smoothstep(0.22, 0.0, abs(p.y - 0.06)) * smoothstep(0.75, 0.2, abs(p.x) / (0.3 + t)) * (1.0 - t) * 0.4;   // the ring at its foot
	ALBEDO = col; ALPHA = clamp(a, 0.0, 1.0) * 0.50 * st.z;
}
