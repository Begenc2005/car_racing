shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
#define TRANS
#define SNOWK 0.0
#include "lit.gdshaderinc"
#include "car_part.gdshaderinc"
#include "light.gdshaderinc"
