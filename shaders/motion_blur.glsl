#[versions]
blur = "#define FMT r11f_g11f_b10f";
copy = "#define FMT rgba16f";
#[compute]
#version 450
#VERSION_DEFINES
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D color_tex;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(FMT, set = 0, binding = 2) uniform restrict writeonly image2D out_img;
layout(set = 0, binding = 3, std140) uniform U { mat4 inv_vp; mat4 prev_vp; mat4 car_inv; mat4 car_prev; vec4 car_ext; vec4 car_ctr; vec4 par; vec4 par2; vec4 rc[6]; vec4 rx[6]; vec4 rz[6]; vec4 rd[6]; } u;
// par: strength, samples, max length (uv), copy mode ; par2: size.xy, rival count, frame jitter
void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy); ivec2 sz = ivec2(u.par2.xy); if (p.x >= sz.x || p.y >= sz.y) return;
	vec2 uv = (vec2(p) + 0.5) / vec2(sz);
	vec4 c0 = textureLod(color_tex, uv, 0.0);
	if (u.par.w > 0.5) { imageStore(out_img, p, c0); return; }
	float d = textureLod(depth_tex, uv, 0.0).r;
	vec4 w = u.inv_vp * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0); w /= w.w;
	vec3 wl = (u.car_inv * vec4(w.xyz, 1.0)).xyz - u.car_ctr.xyz; if (u.car_ext.w > 0.5 && all(lessThan(abs(wl), u.car_ext.xyz))) { imageStore(out_img, p, c0); return; }
	bool car = false; vec3 mv = vec3(0.0);
	for (int i = 0; i < int(u.par2.z); i++) {   // rivals: rc = centre + half length, rx / rz = axes, rd = displacement this frame
		vec3 r = w.xyz - u.rc[i].xyz; if (dot(r, r) > 10.0) continue;
		if (abs(dot(r, u.rx[i].xyz)) < 1.15 && abs(dot(r, u.rz[i].xyz)) < u.rc[i].w && abs(r.y) < 1.1) { mv = u.rd[i].xyz; car = true; break; }
	}
	vec4 pc = u.prev_vp * vec4(w.xyz - mv, 1.0); vec2 puv = pc.xy / max(pc.w, 1e-4) * 0.5 + 0.5;
	vec2 ce = (uv - vec2(0.5, 0.47)) * vec2(1.0, 0.75); vec2 vel = (uv - puv) * u.par.x * mix(0.25, 1.0, smoothstep(0.06, 0.42, length(ce)));
	float l = length(vel); if (l > u.par.z) { vel *= u.par.z / l; l = u.par.z; }
	if (l * float(sz.x) < 1.0) { imageStore(out_img, p, c0); return; }
	int n = int(u.par.y); float j = 0.5 + 0.62 * (fract(52.9829189 * fract(dot(vec2(p), vec2(0.06711056, 0.00583715))) + u.par2.w) - 0.5); vec4 acc = c0; float ws = 1.0;
	for (int i = 0; i < n; i++) {
		float t = (float(i) + j) / float(n) - 0.5; vec2 q = uv - vel * t; if (any(lessThan(q, vec2(0.0))) || any(greaterThan(q, vec2(1.0)))) continue;
		float ds = textureLod(depth_tex, q, 0.0).r; float k = (!car && ds > d * 1.6 + 0.0005) ? 0.0 : 1.0;
		acc += min(textureLod(color_tex, q, 0.0), vec4(24.0)) * k; ws += k;
	}
	imageStore(out_img, p, acc / ws);
}
