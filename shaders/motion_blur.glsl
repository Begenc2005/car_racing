#[versions]
blur = "#define FMT r11f_g11f_b10f";
copy = "#define FMT rgba16f";
#[compute]
#version 450
#VERSION_DEFINES
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D color_tex;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(FMT, set = 0, binding = 2) uniform restrict image2D out_img;
// everything is relative to the camera position of this frame, so the matrices keep their precision far from the origin
layout(set = 0, binding = 3, std140) uniform U {
	mat4 inv_vp; mat4 reproj; mat4 prev_vp; mat4 car_ndc;   // ndc -> camera relative ; ndc -> previous clip (static world) ; camera relative -> previous clip ; ndc -> box of the player's car
	vec4 car_ext; vec4 car_rect;                             // half size + on ; screen rectangle of the car (uv) grown by the longest streak
	vec4 par; vec4 par2;                                     // strength, samples, max length (uv), copy mode ; size.xy, rival count, frame jitter
	vec4 rc[6]; vec4 rx[6]; vec4 rz[6]; vec4 rd[6]; vec4 rr[6]; // rivals: centre + half length, axes, displacement this frame, screen rectangle
} u;
vec2 vel_at(vec2 uv, float d) { vec4 q = u.reproj * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0); return (uv - (q.xy / max(q.w, 1e-4) * 0.5 + 0.5)) * u.par.x; }
bool in_car(vec2 uv, float d) { vec4 q = u.car_ndc * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0); vec3 p = q.xyz / q.w; vec3 e = u.car_ext.xyz; return all(lessThan(abs(p), e)) && p.y + e.y > mix(0.04, 0.18, smoothstep(0.76, 0.90, abs(p.z) / e.z)); }   // a road that rises behind the bumper is not the car
bool in_rect(vec2 p, vec4 r) { return p.x > r.x && p.y > r.y && p.x < r.z && p.y < r.w; }
bool in_rival(int i, vec2 uv, float d) { vec4 w = u.inv_vp * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0); vec3 r = w.xyz / w.w - u.rc[i].xyz; return abs(dot(r, u.rx[i].xyz)) < 1.10 && abs(dot(r, u.rz[i].xyz)) < u.rc[i].w && r.y > -0.60 && r.y < 1.1; }
vec2 lim(vec2 v) { float l = length(v); return l > u.par.z ? v * (u.par.z / l) : v; }
void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy); ivec2 sz = ivec2(u.par2.xy); if (p.x >= sz.x || p.y >= sz.y) return;
	vec2 uv = (vec2(p) + 0.5) / vec2(sz); vec4 c0 = texelFetch(color_tex, p, 0);
	if (u.par.w > 0.5) { imageStore(out_img, p, vec4(c0.rgb, imageLoad(out_img, p).a)); return; }      // alpha tells the upscaler what is glass, smoke or spray: it has to stay as it was
	float d = texelFetch(depth_tex, p, 0).r;
	bool near_car = u.car_ext.w > 0.5 && in_rect(uv, u.car_rect); if (near_car && in_car(uv, d)) { imageStore(out_img, p, c0); return; }
	int ri = -1; for (int i = int(u.par2.z) - 1; i >= 0; i--) if (in_rect(uv, u.rr[i])) ri = i;   // sorted by distance: the nearest one wins
	bool on_riv = ri >= 0 && in_rival(ri, uv, d);
	vec2 v; if (on_riv) { vec4 w = u.inv_vp * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0); vec4 q = u.prev_vp * vec4(w.xyz / w.w - u.rd[ri].xyz, 1.0); v = (uv - (q.xy / max(q.w, 1e-4) * 0.5 + 0.5)) * u.par.x; } else v = vel_at(uv, d);
	// calm the middle of the picture, where the eye rests
	vec2 ce = (uv - vec2(0.5, 0.47)) * vec2(1.0, 0.75); float calm = mix(0.25, 1.0, smoothstep(0.06, 0.42, length(ce))); v = lim(v * calm); float lv = length(v);
	// search along the streak that something close to the camera would draw here: near things smear over what lies behind them
	vec2 s = v; if (!on_riv) { vec2 nv = lim(vel_at(uv, max(d, 0.0115)) * calm); if (length(nv) > lv) s = nv; }
	float ls = length(s); float px = float(sz.x); if (ls * px < 1.0) { imageStore(out_img, p, c0); return; }
	int n = int(u.par.y); float j = fract(52.9829189 * fract(dot(vec2(p), vec2(0.06711056, 0.00583715))) + u.par2.w);
	vec4 acc = c0; float ws = 1.0;
	for (int i = 0; i < n; i++) {
		float t = (float(i) + j) / float(n) - 0.5; vec2 o = s * t; vec2 q = uv + o; if (any(lessThan(q, vec2(0.0))) || any(greaterThan(q, vec2(1.0)))) continue;
		float ds = textureLod(depth_tex, q, 0.0).r; float r = abs(t) * ls;
		if (near_car && in_car(q, ds)) { q = uv - o; ds = textureLod(depth_tex, q, 0.0).r; if (any(lessThan(q, vec2(0.0))) || any(greaterThan(q, vec2(1.0))) || in_car(q, ds)) continue; }   // the car hides this half of the streak: the other half stands in for it
		float k;
		if (on_riv) k = in_rival(ri, q, ds) ? step(r, lv * 0.5) : 0.0;
		else {
			if (ri >= 0 && in_rival(ri, q, ds)) continue;
			float lq = min(length(vel_at(q, ds)) * calm, u.par.z); float front = clamp((ds - d) / (0.04 * d + 1e-5) + 0.5, 0.0, 1.0);   // 1 = the sample lies in front of this pixel
			float cq = clamp((lq * 0.5 - r) * px + 1.0, 0.0, 1.0); float cp = clamp((lv * 0.5 - r) * px + 1.0, 0.0, 1.0); k = mix(cp, cq, front);
		}
		acc += min(textureLod(color_tex, q, 0.0), vec4(24.0)) * k; ws += k;
	}
	imageStore(out_img, p, acc / ws);
}
