shader_type spatial;
render_mode depth_draw_never, depth_test_disabled, cull_back, unshaded, shadows_disabled;
stencil_mode read, compare_not_equal, 83;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 sole=vec3(0.);
uniform bool mounted=false;

void fragment() {
	float z = textureLod(scene_depth, SCREEN_UV, 0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z = z * 2.0 - 1.0;
	#endif
	vec4 front = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.);
	float behind=front.z / front.w - VERTEX.z;
	float edge = pow(max(.0,1. - abs(dot(normalize(NORMAL), normalize(VIEW)))), 1.6);
	if(behind<.65) discard;
	// 另一个蒙皮的马身以及自带透明材质的缨饰不一定写相同模板。
	// 将前层深度还原到演员坐标，仅允许自身包围范围以外的遮挡物透出剪影。
	vec3 surface=(INV_VIEW_MATRIX*vec4(front.xyz/front.w,1.)).xyz-sole;
	float span=mounted ? 1.97 : 1.03;
	float mask=max(length(surface.xz)-span,surface.y-(mounted?3.47:2.46));
	if(mask<.0) discard;
	ALBEDO=mix(vec3(.025,.54,.46),vec3(1.3,1.4,.68),edge);
	ALPHA=(.54+.34*edge)*smoothstep(.65,1.14,behind)*smoothstep(.0,.18,mask);
}
