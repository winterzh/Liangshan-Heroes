shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

// 一次真实跳击对应一条棱管。主脉、分叉的接点使用相同的横摆量。
// 实例量为电势、外径、曲折幅值与相位。蓝通道区分云雷、引雷锤、七星与墨龙。
varying flat vec3 charge;

void vertex() {
	float t = VERTEX.z;
	float envelope = sin(t*3.141593);
	float phase = INSTANCE_CUSTOM.w*6.283185;
	vec2 center = VERTEX.xy-.06*UV;
	vec2 jerk = vec2(sin(phase+t*16.),cos(phase+t*12.4));
	jerk += .29*vec2(cos(t*69.1+phase),sin(t*47.2-phase));
	center += envelope*(.316*jerk+vec2(.0,.58));
	VERTEX.xy = center*INSTANCE_CUSTOM.z + UV*INSTANCE_CUSTOM.y;
	charge = vec3(COLOR.r, COLOR.g*INSTANCE_CUSTOM.x, COLOR.b);
}

void fragment() {
	vec3 rim = mix(vec3(.31,.27,1.04), vec3(.026,.42,.89), charge.z);
	vec3 strike = mix(vec3(1.3,.94,1.77), vec3(.86,1.73,1.89), charge.z);
	if (charge.z > .05 && charge.z < .17) {
		rim = vec3(.032,.37,.98);
		strike = vec3(.87,1.43,1.94);
	} else if (charge.z > .21 && charge.z < .82) {
		rim = vec3(.97,.36,.054);
		strike = vec3(1.77,1.62,.84);
	}
	float core = charge.x;
	float fringe = clamp(dot(normalize(NORMAL),VIEW),.0,1.);
	float halo = .037+.29*fringe*fringe;
	ALBEDO = mix(.96*rim,1.24*strike,core);
	ALPHA = charge.y*mix(halo,.93,core);
}
