shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A diffuser panel: even in the middle, falling off softly towards the frame, like a real studio light.
uniform vec3 col : source_color = vec3(1.0, 0.985, 0.96); uniform float lvl = 1.0; uniform float soft = 0.30;
void fragment() { vec2 q = min(UV, 1.0 - UV) * 2.0; vec2 e = smoothstep(vec2(0.0), vec2(soft), q); ALBEDO = col * lvl * (e.x * e.y * 0.92 + 0.03) * mix(0.75, 1.0, smoothstep(0.0, 1.0, q.y)); }
