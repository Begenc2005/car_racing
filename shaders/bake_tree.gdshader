shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D ntex : filter_linear_mipmap; uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable; uniform int pass_ = 0;
varying float leaf; varying float ao; varying vec3 nn;
void vertex() { leaf = COLOR.r; ao = COLOR.g; nn = NORMAL; }
void fragment() {
	vec3 c; float a = 1.0; vec3 n = normalize(nn); float cv = 1.0;
	if (leaf > 0.5) { vec4 t = texture(tex, UV); c = t.rgb; a = t.a; cv = texture(ntex, UV).b; } else c = texture(bark, UV * vec2(1.0, 1.6)).rgb * 0.7;
	if (a < 0.4) discard;
	if (pass_ == 0) ALBEDO = c; else { vec3 v = (VIEW_MATRIX * vec4(n, 0.0)).xyz; ALBEDO = vec3(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, clamp(ao * mix(0.35, 1.0, cv), 0.0, 1.0)); }
}
