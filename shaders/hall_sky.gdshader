shader_type sky;
// the circuit outside the garage windows: a touch darker and warmer than the light it gives, as a camera set for the room would show it
uniform sampler2D pano : filter_linear_mipmap, repeat_enable; uniform vec3 tint = vec3(0.62, 0.50, 0.38);
void sky() { vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) * 0.15915494, acos(clamp(EYEDIR.y, -1.0, 1.0)) * 0.31830989); vec3 c = textureLod(pano, uv, 0.0).rgb; float h = smoothstep(0.62, 0.05, EYEDIR.y); COLOR = c * tint * mix(vec3(0.92, 0.88, 0.82), vec3(1.12, 0.92, 0.70), h); }
