// 三种无接缝的实尺度微地形。RG 是沿场地 X/Z 的微表面斜率，B 为面色、A 为材质。
// 各处以世界米坐标采样。用相邻像素的真实尺寸抵消默认视距下的均值化，不用时间噪声。
uniform sampler2D sward126 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loam126 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate126 : filter_linear_mipmap_anisotropic, repeat_enable;

vec4 blade_bed126(vec2 metres126, vec2 windrow) {
	vec2 uv = (metres126 + .137*windrow) / 6.25;
	return texture(sward126,uv)-vec4(.5,.5,.578,.595);
}

vec4 river_loam126(vec2 metres126, vec2 drift) {
	vec2 uv=(metres126+.084*drift)/5.18;
	return texture(loam126,uv)-vec4(.5,.5,.47,.484);
}

vec4 split_stone126(vec2 metres126, vec2 drift) {
	vec2 uv=(metres126+.12*drift)/4.28;
	return texture(slate126,uv)-vec4(.5,.5,.443,.477);
}

float tooth126(vec2 footprint) {
	float span=max(footprint.x,footprint.y);
	return (.75+1.31*smoothstep(.005,.091,span))*(1.-smoothstep(.19,.49,span));
}

vec3 culms126(vec4 blades,float detail) {
	vec3 tip=vec3(.532,.217,-.387)*blades.a;
	return clamp(1.+detail*(1.24*blades.b+tip),vec3(.35),vec3(1.89));
}

vec3 gravel126(vec4 fill,float detail) {
	vec3 chip=vec3(-.19,.036,.39)*fill.a;
	return clamp(1.+detail*(fill.b*1.162+chip),vec3(.27),vec3(1.84));
}

vec3 schist126(vec4 fleck,float detail) {
	vec3 vein=vec3(.28,.107,-.102)*fleck.a;
	return clamp(1.+detail*(fleck.b*.769+vein),vec3(.36),vec3(1.676));
}
