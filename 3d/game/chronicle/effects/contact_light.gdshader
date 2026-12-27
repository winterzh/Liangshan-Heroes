shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back,shadows_disabled,unshaded;
uniform vec4 gleam : source_color = vec4(1.0,0.97,0.82,0.0);

void fragment() {
	// 贴在原蒙皮上。保持亮部和轮廓，遮挡处由场景深度剔除。
	float bevel = pow(max(0.,1.0-abs(dot(VIEW, NORMAL))),1.5);
	ALBEDO = gleam.rgb*(.91+bevel*.71);
	ALPHA = min(.82,gleam.a*(.65+bevel*.49));
}
