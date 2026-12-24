shader_type spatial;
render_mode cull_disabled, diffuse_lambert, depth_prepass_alpha;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wind = 1.0;
varying float leaf; varying vec3 wp; varying float rnd;
void vertex() {
	leaf = COLOR.r; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * 0.37 + o.z * 0.61);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = COLOR.b * wind;
	float t = TIME * 1.3 + o.x * 0.13 + o.z * 0.09; VERTEX.x += (sin(t + w.y * 0.35) * 0.055 + sin(t * 2.9 + w.x * 1.7 + w.z) * 0.022 * leaf) * k; VERTEX.z += (cos(t * 0.83 + w.y * 0.3) * 0.045 + cos(t * 3.3 + w.z * 2.1) * 0.02 * leaf) * k;
	wp = w;
}
void fragment() {
	if (leaf > 0.5) {
		vec4 c = texture(tex, UV); vec3 a = c.rgb * tint; a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, 0.80) * mix(vec3(0.58, 0.64, 0.50), vec3(0.84, 0.80, 0.64), rnd); ALBEDO = a * mix(0.55, 1.1, COLOR.g);
		ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.38; ROUGHNESS = mix(0.62, 0.35, wetness); SPECULAR = 0.3; BACKLIGHT = a * vec3(0.42, 0.46, 0.16); AO = mix(0.35, 1.0, COLOR.g);
		NORMAL = normalize(NORMAL * (FRONT_FACING ? 1.0 : 1.0));
		EMISSION = a * (LAMP_COL * (night > 0.01 ? lamp_at(groundmap, wp) * night * 0.8 : 0.0) + sun_color.rgb * 0.03);
	} else { vec3 b = texture(bark, UV * vec2(1.0, 1.6)).rgb; b = mix(vec3(dot(b, vec3(0.33))), b, 0.55) * 0.62; ALBEDO = b; ROUGHNESS = 0.9; AO = COLOR.g; EMISSION = b * LAMP_COL * (night > 0.01 ? lamp_at(groundmap, wp) * night * 0.8 : 0.0); }
}
