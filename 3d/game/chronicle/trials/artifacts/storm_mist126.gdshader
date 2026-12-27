shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

// 尘土和雨汽沿球壳翻卷，在掠射角消散。实例量为浓度、进度、风移相位和云底电光。
uniform sampler3D eddies : repeat_enable, filter_linear;
varying vec3 plume;
varying flat vec4 flow;

void vertex() {
	flow = INSTANCE_CUSTOM;
	plume = VERTEX;
	VERTEX *= 1.+.15*sin(14.3*VERTEX.x+flow.z*6.)*cos(9.2*VERTEX.z+flow.y*4.8);
}

void fragment() {
	vec3 curl = plume*.141+flow.z+vec3(.061,-.058,.026)*flow.y;
	vec3 billow = texture(eddies,curl).rgb;
	float fine = texture(eddies,curl*2.41+.031*billow+vec3(.0,.034,.0)*flow.y).a;
	float nap = dot(billow,vec3(.51,.154,.335));
	float edge = clamp(dot(normalize(NORMAL),VIEW),.0,1.);
	float vapor = smoothstep(.27,.853,.73*nap+.27*fine+.187*edge);
	float border = smoothstep(.18,.93,edge+.62*(nap-.42));
	vec3 color = COLOR.rgb*(.35+.51*fine+.49*plume.y+.63*vapor);
	float flare = (1.-smoothstep(.051,.274,flow.y))*(.82+.18*sin(67.*flow.y));
	color += vec3(.415,.422,.861)*flow.w*flare*max(.0,.82-plume.y)*vapor;
	ALBEDO = color;
	ALPHA = flow.x*vapor*border*edge;
}
