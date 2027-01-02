shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float amt = 1.0; varying float s;
void vertex() { s = COLOR.r; }
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float core = smoothstep(0.16 * (0.5 + s), 0.0, x), halo = pow(1.0 - x, 3.0); ALBEDO = (vec3(1.0, 0.97, 1.0) * core * 26.0 + vec3(0.45, 0.42, 1.0) * halo * 1.6) * s * amt; }
