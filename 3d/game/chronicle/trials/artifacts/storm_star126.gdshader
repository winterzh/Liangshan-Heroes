shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying flat float pearl;
varying flat float lit;
void vertex() {
	pearl = floor(UV.x);
	lit = INSTANCE_CUSTOM.x;
}

void fragment() {
	// 珠心顺着斗柄依次亮起，星托保留轮廓和暗面。
	float glint = 1.-abs(dot(normalize(NORMAL),VIEW));
	ALBEDO = COLOR.rgb;
	SPECULAR = .57;
	METALLIC = mix(.62,.21,pearl);
	ROUGHNESS = mix(.26,.19,pearl);
	EMISSION = vec3(.657,.267,.034)*(.24+.4*glint+.73*lit);
	EMISSION += pearl*vec3(1.53,1.28,.59)*(.49+.96*lit);
}
