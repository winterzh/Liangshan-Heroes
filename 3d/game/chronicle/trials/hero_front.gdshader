shader_type spatial;
render_mode depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 83;
uniform bool through_fire=false;
void fragment() {
	// 可见的本体先写入同一标记。武器、袍角、坐骑挡住的背侧不会再次透出。
	float edge=pow(max(.0,1.-abs(dot(normalize(NORMAL),normalize(VIEW)))),1.6);
	ALBEDO=mix(vec3(.009,.045,.055),vec3(.49,1.4,1.16),smoothstep(.10,.67,edge));
	ALPHA=through_fire ? .42+.53*edge : .0;
}
