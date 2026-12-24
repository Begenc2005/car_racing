shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
varying flat float kind;
void vertex() { kind = UV2.x; }
void fragment() {
	float px = fwidth(UV.x) + 1e-4;
	if (kind < 0.5) {
		float m = abs(fract(UV.x / 0.115) - 0.5) * 0.115; float a = clamp((0.009 - m) / px + 0.5, 0.0, 1.0); a = mix(a, 0.16, smoothstep(0.03, 0.08, px));
		float b = step(abs(UV.y - 0.08), 0.015); ALPHA = clamp(a + b, 0.0, 1.0) * 0.96; ALBEDO = vec3(0.02); ROUGHNESS = 0.45;
	} else { ALBEDO = vec3(0.10, 0.14, 0.14); ALPHA = 0.32; ROUGHNESS = 0.05; SPECULAR = 0.8; METALLIC = 0.1; }
}
