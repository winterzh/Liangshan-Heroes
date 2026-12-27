shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back, unshaded, shadows_disabled;

// 同一套绸结截面同时给出经纬、绞金锁边和铜扣。高光拾取折向，背绕的红股压暗。
varying flat float clock;

void vertex() {
	clock = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float lambert = dot(n,normalize(vec3(-.26,.81,.53)));
	float edge = 1.-clamp(dot(n,VIEW),0.,1.);
	float glint = pow(max(.0,dot(n,normalize(vec3(-.35,.5,.81)))),18.);
	float dye = .5+.5*sin(26.1*UV.x+UV.y*.63);
	float beat = .5+.5*cos(6.3*clock-UV.x*2.91);
	float filter_weave = 1.-smoothstep(.017,.042,fwidth(UV.y));
	float weave = .075*sin(87.*UV.y+3.*dye)*sin(259.*UV.x)*filter_weave;
	float thread = 1.-smoothstep(.016,.046+min(.084,fwidth(UV.y)*.37),abs(abs(UV.y)-.758));
	float tone = clamp(.33+.46*lambert+.18*dye+weave+.13*beat,.0,1.);
	vec3 brocade = COLOR.rgb*(.31+tone*1.14) + vec3(.46,.049,.023)*(glint+.19*edge);
	vec3 gold = mix(vec3(.159,.029,.004),vec3(.95,.38,.067),tone);
	gold += vec3(1.56,1.24,.47)*(glint+.078*beat+.058*edge);
	float metal = step(.5,UV2.x);
	ALBEDO = mix(brocade,gold,max(metal,thread*.78));
	ALPHA = COLOR.a;
}
