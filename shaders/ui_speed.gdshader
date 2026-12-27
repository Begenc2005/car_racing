shader_type canvas_item;
// lens vignette (a little tighter under boost) and impact flash; no drawn speed lines: a real lens shows only blur (dry version: never touches the screen texture)
uniform float amount = 0.0; uniform vec4 col : source_color = vec4(0.75, 0.9, 1.0, 1.0); uniform float vig = 0.35; uniform float flash = 0.0; uniform vec4 fcol : source_color = vec4(1.0);
void fragment() {
	vec2 p = SCREEN_UV - 0.5; float r = length(p) * 1.414; vec4 o = vec4(0.0);
	float v = smoothstep(0.55 - 0.10 * min(amount, 1.0), 1.25, r) * (vig + 0.12 * min(amount, 1.0)); o = mix(o, vec4(0.0, 0.0, 0.0, max(o.a, v)), v);
	if (flash > 0.0) o = mix(o, vec4(fcol.rgb, 1.0), flash);
	COLOR = o;
}
