#[versions]
stat = "#define STAT";
apply = "#define APPLY";
#[compute]
#version 450
#VERSION_DEFINES
// Carries the brightness and colour of the scene over the moment in which one light of the day hands over to the next.
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2, std430) restrict buffer B { vec4 old; vec4 tint; } b;
layout(push_constant, std430) uniform P { ivec2 size; float mode; float k; float fresh; float p0; float p1; float p2; } p;
#ifdef STAT
layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D color_tex;
void main() {
	vec3 s = vec3(0.0); float n = 0.0;
	for (int y = 0; y < 36; y++) for (int x = 0; x < 64; x++) {
		vec2 uv = (vec2(x, y) + 0.5) / vec2(64.0, 36.0);
		if (textureLod(depth_tex, uv, 0.0).r <= 0.0) continue;
		s += log(max(textureLod(color_tex, uv, 0.0).rgb, vec3(0.0)) + 0.0004); n += 1.0;
	}
	if (n < 60.0) return;
	s /= n;
	if (p.mode < 1.5) { b.old = vec4(p.fresh > 0.5 ? s : mix(b.old.rgb, s, 0.35), 1.0); return; }
	vec3 t = clamp(b.old.rgb - s, vec3(-2.0), vec3(2.0)) * b.old.a;
	b.tint = vec4(p.fresh > 0.5 ? t : mix(b.tint.rgb, t, 0.5), 1.0);
}
#endif
#ifdef APPLY
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict image2D img;
void main() {
	ivec2 q = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(q, p.size)) || texelFetch(depth_tex, q, 0).r <= 0.0) return;
	vec4 c = imageLoad(img, q); imageStore(img, q, vec4(c.rgb * exp(b.tint.rgb * p.k), c.a));
}
#endif
