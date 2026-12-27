shader_type sky;
#include "skyknee.gdshaderinc"
uniform sampler2D pano : filter_linear, repeat_enable; uniform float energy = 1.0; uniform float knee = 0.0;
void sky() { COLOR = sky_knee(textureLod(pano, SKY_COORDS, 0.0).rgb, knee) * energy; }
