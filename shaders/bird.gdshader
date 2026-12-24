shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
global uniform vec4 sun_color : source_color; global uniform float night;
varying float sh;
// x: wing side (-1..1), INSTANCE_CUSTOM: phase, flap rate, spread, tone
void vertex() { float w = VERTEX.x; float a = sin(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x) * 0.95 * INSTANCE_CUSTOM.z; float s = INSTANCE_CUSTOM.z; VERTEX.y += abs(w) * a; VERTEX.x *= mix(0.22, 1.0 - 0.35 * abs(a), s); sh = INSTANCE_CUSTOM.w * (0.75 + 0.35 * a * sign(1.0)); }
void fragment() { ALBEDO = vec3(sh) * mix(vec3(0.30, 0.31, 0.34), vec3(0.02), night); }
