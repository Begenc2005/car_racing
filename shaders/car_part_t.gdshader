shader_type spatial;
render_mode specular_schlick_ggx, cull_back, depth_draw_always;
#define TRANS
#include "lit.gdshaderinc"
#include "car_part.gdshaderinc"
#include "light.gdshaderinc"
