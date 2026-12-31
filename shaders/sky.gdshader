shader_type sky;
#include "skyknee.gdshaderinc"
uniform sampler2D pano : filter_linear, repeat_enable; uniform float energy = 1.0; uniform float knee = 0.0;
uniform sampler2D pano2 : filter_linear, repeat_enable; uniform float energy2 = 1.0; uniform float knee2 = 0.0; uniform float mixk = 0.0; uniform float veil = 1.0;      // the sky that is just going; how much light a passing cloud lets through
void sky() { COLOR = sky_knee(textureLod(pano, SKY_COORDS, 0.0).rgb, knee) * energy; if (mixk > 0.001) COLOR = mix(COLOR, sky_knee(textureLod(pano2, SKY_COORDS, 0.0).rgb, knee2) * energy2, mixk); if (veil < 0.999) COLOR = mix(vec3(dot(COLOR, vec3(0.3, 0.6, 0.1))) * vec3(0.94, 0.98, 1.06), COLOR, 0.35 + 0.65 * veil) * veil; }
