shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
#define TRANS
#include "lit.gdshaderinc"
#include "car_part.gdshaderinc"
#include "light.gdshaderinc"
