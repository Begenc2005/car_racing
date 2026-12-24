#[compute]
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D src;
layout(r32f, set = 0, binding = 1) uniform restrict writeonly image2D dst;
layout(push_constant, std430) uniform P { ivec2 off; ivec2 size; } p;
void main() { ivec2 q = ivec2(gl_GlobalInvocationID.xy); if (any(greaterThanEqual(q, p.size))) return; imageStore(dst, q + p.off, vec4(1.0 - texelFetch(src, q, 0).r)); }
