shader_type sky;
#include "skyknee.gdshaderinc"
global uniform vec3 sun_dir; global uniform sampler2D haze_tex : filter_linear_mipmap, repeat_enable; global uniform sampler2D storm_n : filter_linear_mipmap, repeat_enable;
#include "storm.gdshaderinc"
uniform sampler2D pano : filter_linear, repeat_enable; uniform float energy = 1.0; uniform float knee = 0.0;
uniform sampler2D pano2 : filter_linear, repeat_enable; uniform float energy2 = 1.0; uniform float knee2 = 0.0; uniform float mixk = 0.0; uniform float veil = 1.0;      // the sky that is just going; how much light a passing cloud lets through
void sky() { COLOR = sky_knee(textureLod(pano, SKY_COORDS, 0.0).rgb, knee) * energy; if (mixk > 0.001) COLOR = mix(COLOR, sky_knee(textureLod(pano2, SKY_COORDS, 0.0).rgb, knee2) * energy2, mixk); if (veil < 0.999) COLOR = mix(vec3(dot(COLOR, vec3(0.3, 0.6, 0.1))) * vec3(0.94, 0.98, 1.06), COLOR, 0.35 + 0.65 * veil) * veil;
	if (!AT_CUBEMAP_PASS && storm_q.x + fog_b.z > 0.00001) { vec3 hz = min(sky_knee((textureLod(haze_tex, vec2(SKY_COORDS.x - 0.021, 0.48), 6.0).rgb + textureLod(haze_tex, vec2(SKY_COORDS.x + 0.021, 0.48), 6.0).rgb + textureLod(haze_tex, vec2(SKY_COORDS.x, 0.47), 7.0).rgb) / 3.0, knee), vec3(2.2)) * energy * veil; vec4 v = veils(POSITION, EYEDIR, 6000.0, hz); COLOR = COLOR * v.a + v.rgb; } }
