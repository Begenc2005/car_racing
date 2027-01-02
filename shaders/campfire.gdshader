shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float power = 1.0; varying vec2 q;
void vertex() { q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); vec3 o = MODEL_MATRIX[3].xyz; vec3 r = INV_VIEW_MATRIX[0].xyz; VERTEX = (inverse(MODEL_MATRIX) * vec4(o + r * q.x * 0.75 + vec3(0.0, 1.5 * q.y, 0.0), 1.0)).xyz; }
void fragment() { float n = texture(noise_tex, vec2(q.x * 0.35, q.y * 0.45 - TIME * 0.9)).r, n2 = texture(noise_tex, vec2(q.x * 0.9 + 0.3, q.y * 0.8 - TIME * 1.6)).g; float w = mix(0.85, 0.10, q.y); float b = 1.0 - smoothstep(0.1, 1.0, abs(q.x + (n - 0.5) * 0.7 * q.y) / w + (n2 - 0.35) * 1.2 * q.y); b *= smoothstep(0.0, 0.10, q.y) * (1.0 - smoothstep(0.55, 1.0, q.y + (n2 - 0.5) * 0.5)); ALBEDO = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.78, 0.35), b * b) * b * 3.2 * power; }
