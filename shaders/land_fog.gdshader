shader_type fog;
// light shafts between the trees: the air is lit only where the sun really comes through (same baked shade as on the ground)
global uniform vec3 sun_dir; global uniform sampler2D land_h : filter_linear, repeat_disable; global uniform sampler2D land_sun : filter_linear, repeat_disable; global uniform sampler2D land_ix : filter_nearest, repeat_disable; global uniform sampler2D land_tiles : filter_linear, repeat_disable; global uniform float land_rows; global uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable; global uniform vec4 cloud_p;
uniform vec3 cam; uniform vec3 sun_col = vec3(1.0); uniform float dens = 0.001; uniform float aniso = 0.6; uniform float tiles_on = 1.0; uniform vec3 alb : source_color = vec3(1.0); uniform float low = 0.05;
float shade(vec3 p) {
	float up = clamp(p.y - (textureLod(land_h, p.xz * 0.0001220703125 + 0.5, 0.0).r * 1600.0 - 150.0), 0.0, 14.0); p.xz -= sun_dir.xz * (up / max(sun_dir.y, 0.10)); vec2 uv = p.xz * 0.0001220703125 + 0.5; vec2 s = textureLod(land_sun, uv, 0.0).rg; float co = smoothstep(0.12, 0.88, s.r);
	if (co > 0.0 && tiles_on > 0.5) { vec2 t = (p.xz + 4096.0) / 31.0; vec2 e = texelFetch(land_ix, ivec2(clamp(floor(t), vec2(0.0), vec2(264.0))), 0).rg; int id = int(e.r * 255.0 + 0.5) + int(e.g * 255.0 + 0.5) * 256; float k = id == 65535 ? s.g : (id == 65534 ? 1.0 : textureLod(land_tiles, (vec2(float(id & 63), float(id >> 6)) * 128.0 + 2.0 + fract(t) * 124.0) / vec2(8192.0, land_rows * 128.0), 0.0).r); co *= k; }
	else co *= s.g;
	return co;
}
void fog() {
	vec3 p = WORLD_POSITION; vec3 d = normalize(p - cam); float g = aniso; float c = dot(d, sun_dir); float ph = (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, 0.02), 1.5) * 0.0796; float hg = textureLod(land_h, p.xz * 0.0001220703125 + 0.5, 0.0).r * 1600.0 - 150.0;
	float cl = cloud_p.w < 0.01 ? 1.0 : 1.0 - cloud_p.w * textureLod(cloud_tex, (p.xz - sun_dir.xz * (p.y / max(sun_dir.y, 0.15))) * cloud_p.z + cloud_p.xy, 0.0).r;
	DENSITY = dens * (0.55 + 1.6 * exp(-max(p.y - hg, 0.0) * low)); ALBEDO = alb; EMISSION = sun_col * alb * (shade(p) * cl * ph);
}
