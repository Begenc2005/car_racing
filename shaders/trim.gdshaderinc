uniform sampler2D trim : filter_linear_mipmap, repeat_disable, hint_default_black; uniform float trim_on = 0.0; uniform float roof_y = 9.0;   // body details painted in car space
vec3 trim_at(vec3 p, vec3 n) {
	vec3 t = vec3(0.0); if (trim_on > 0.5) { float wr = smoothstep(0.30, 0.50, n.z); float ws = smoothstep(0.40, 0.60, abs(n.x)) * (1.0 - wr); t = texture(trim, vec2(p.x / 2.2 + 0.5, 0.5 - p.y / 3.2)).rgb * wr + texture(trim, vec2(p.z / 5.0 + 0.5, 1.0 - p.y / 3.2)).rgb * ws; }
	t.r = max(t.r, smoothstep(roof_y, roof_y + 0.006, p.y) * smoothstep(0.35, 0.40, n.y)); return t; }
