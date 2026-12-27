shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// 移动端透明队列没有稳定的轮廓深度。鼓腹和槌头保留器物原本的染色通道，
// 在实心通道写入深度，淡入、淡出或让出玩家时只裁去一部分像素。
varying flat vec4 accent;
varying vec4 stock;
varying vec2 finish;

void vertex() {
	accent=INSTANCE_CUSTOM;
	stock=COLOR;
	finish=UV2;
}

void fragment() {
	if (accent.a < .999) {
		vec2 pixel=floor(FRAGCOORD.xy);
		float grain=fract(52.982 * fract(dot(pixel,vec2(.06711,.00584))));
		if (grain>accent.a) discard;
	}
	vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
	vec3 dye=clamp(accent.rgb,vec3(.006),vec3(1.6));
	vec3 tinted=mix(stock.rgb,dye*(vec3(.21)+stock.rgb*1.35),stock.a);
	float edge=pow(1.-clamp(abs(dot(VIEW,n)),0.,1.),3.);
	ALBEDO=clamp(tinted,vec3(.002),vec3(.97));
	METALLIC=clamp(finish.x,.0,1.);
	ROUGHNESS=clamp(finish.y,.145,.995);
	SPECULAR=.43;
	EMISSION=tinted*(.032+.17*stock.a)+edge*dye*(.09+.26*stock.a);
	NORMAL=n;
}
