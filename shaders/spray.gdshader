shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "lit.gdshaderinc"
// Road spray: fine mist and flying drops, drawn as long as they travel through the picture; lit by street light, sky, the head lamps behind and the tail lamps in front.
uniform sampler2D tex : filter_linear_mipmap, repeat_enable; uniform float dens = 0.34;
instance uniform float gy = -100.0; instance uniform vec3 cv = vec3(0.0); instance uniform vec4 tl = vec4(0.0);
varying flat vec3 amb; varying flat vec4 k; varying flat vec2 ls; varying vec3 wp;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz, vel = MODEL_MATRIX[0].xyz - cv; vec3 V = normalize(CAMERA_POSITION_WORLD - c); float age = INSTANCE_CUSTOM.x;
	vec3 p = vel - V * dot(vel, V); float sp = length(p); vec3 a = sp > 0.3 ? p / sp : normalize(cross(V, vec3(0.0, 1.0, 0.0))); vec3 b = cross(V, a);
	float s = INSTANCE_CUSTOM.z * (0.16 + 0.84 * (1.0 - exp(-3.2 * age))) * 0.5; float l = s * 1.25 + min(sp * 0.010, 1.1); vec2 q = UV * 2.0 - 1.0;
	wp = c + a * q.x * l + b * q.y * s; VERTEX = wp; NORMAL = V; ls = vec2(l, s);
	amb = mix(gi_cube(c, vec3(0.0, 1.0, 0.0)), gi_cube(c, V), 0.35) + sun_color.rgb * sun_static(c + vec3(0.0, 0.3, 0.0), vec3(0.0)) * (0.05 + 0.55 * pow(max(dot(-V, sun_dir), 0.0), 6.0));
	k = vec4(COLOR.a * smoothstep(0.0, 0.05, age) * pow(1.0 - age, 1.5), INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.w * pow(1.0 - age, 2.5), age);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float m = max(1.0 - dot(q, q), 0.0); m *= m; vec2 o = vec2(k.y * 7.31, k.y * 3.77 + k.y * k.y);
	vec2 u = q * ls; vec3 t = texture(tex, u * vec2(0.30, 0.42) + o).rgb; float dr = texture(tex, u * vec2(0.55, 0.9) + o.yx).g;
	float mist = m * smoothstep(0.10, 0.95, t.b * 0.6 + t.r * 0.55); float drops = min(m * 2.0, 1.0) * dr * k.z;
	vec3 L = amb * 1.08 + headbeam(wp) * 0.16; vec3 r = wp - tl.xyz; L += vec3(1.0, 0.06, 0.03) * tl.w / (0.9 + dot(r, r));
	ALBEDO = L * (1.0 + 0.8 * drops);
	ALPHA = clamp((mist * dens + drops * 0.42) * k.x, 0.0, 1.0) * smoothstep(gy - 0.02, gy + 0.14, wp.y) * smoothstep(0.6, 3.2, length(VERTEX));
}
