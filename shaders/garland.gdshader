shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "lit.gdshaderinc"
// festoon lights: every vertex sits on the wire and is pushed out here, never thinner than about a pixel, so the string does not crumble in the distance
varying flat vec3 tint; varying float lampv;
void vertex() {
	float u = UV.x, ph = UV.y, sag = UV2.y; vec3 c = VERTEX; float s = 4.0 * u * (1.0 - u); c += vec3(CUSTOM0.x, 0.0, CUSTOM0.y) * s * sag * (0.22 * sin(TIME * 1.1 + ph * 6.28) + 0.10 * sin(TIME * 2.7 + ph * 17.0 + u * 3.0)); c.y += s * sag * 0.05 * sin(TIME * 1.7 + ph * 9.0);
	float d = length(c - CAMERA_POSITION_WORLD); lampv = UV2.x; float r = lampv > 0.5 ? max(0.055, d * 0.0021) : max(0.011, d * 0.00055); VERTEX = c + NORMAL * r; float k = lampv > 0.5 ? 0.055 / r : 0.011 / r; tint = vec3(k * k, k, fract(ph * 7.3 + floor(u * 60.0) * 0.618));
}
void fragment() {
	float on = smoothstep(0.10, 0.60, night); vec3 c;
	if (lampv > 0.5) c = mix(vec3(0.42, 0.40, 0.36), vec3(1.0, 0.56, 0.20) * (7.0 + 3.0 * tint.z) * mix(0.35, 1.0, tint.x), on); else c = vec3(0.012);
	vec4 h = haze(VERTEX, INV_VIEW_MATRIX); ALBEDO = c * h.w + h.rgb;
}
