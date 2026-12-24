shader_type canvas_item;
// speed lines, vignette, impact flash (dry version: never touches the screen texture)
uniform float amount = 0.0; uniform vec4 col : source_color = vec4(0.75, 0.9, 1.0, 1.0); uniform float vig = 0.35; uniform float flash = 0.0; uniform vec4 fcol : source_color = vec4(1.0);
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 p = SCREEN_UV - 0.5; float r = length(p) * 1.414; vec4 o = vec4(0.0);
	float v = smoothstep(0.55, 1.25, r) * vig; o = mix(o, vec4(0.0, 0.0, 0.0, max(o.a, v)), v);
	if (amount > 0.01) { float a = atan(p.y, p.x) * 24.0; float k = floor(a); float n = h1(k + floor(TIME * 22.0 + h1(k) * 9.0) * 1.7); float w = smoothstep(0.5, 0.1, abs(fract(a) - 0.5)); float s = step(0.76, n) * w * smoothstep(0.55 + 0.3 * h1(k * 3.0), 1.15, r) * amount; o = mix(o, vec4(col.rgb, 1.0), s * 0.55); o.a = max(o.a, s * 0.45); }
	if (flash > 0.0) o = mix(o, vec4(fcol.rgb, 1.0), flash);
	COLOR = o;
}
