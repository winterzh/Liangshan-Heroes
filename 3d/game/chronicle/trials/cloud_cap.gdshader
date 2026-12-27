shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 local;

void vertex(){
	local=VERTEX;
}
void fragment(){
	// 菌褶与株形来自网格。伞面年轮的半径随伞缘，细斑和反光固定在实体上。
	float cap=smoothstep(.39,.57,UV.x);
	vec2 plot=local.xz+local.y*vec2(.147,.503);
	vec3 fiber=texture(grain,plot*2.12).rgb-.5;
	vec3 spot=texture(grain,plot*6.21+fiber.gr*.122).rgb-.5;
	vec3 pulp=texture(grain,vec2(local.x+local.z,.17*local.y)*4.8).rgb-.5;
	float sweep=UV.x*34.7+.77*fiber.g+.54*spot.b;
	float vein=1.-smoothstep(.025,.135+fwidth(sweep)*.29,abs(fract(sweep*.518)-.5));
	float rim=smoothstep(.29,.496,UV.x)*(1.-smoothstep(.55,.665,UV.x));
	float fleck=smoothstep(.186,.392,fiber.r*1.18+spot.b*.826)*cap;
	vec3 c=COLOR.rgb*(.983+.353*mix(pulp.g,spot.r,cap)+.35*fiber.b);
	c=mix(c,vec3(.94,.403,.106),.149*cap*vein+.37*fleck);
	c=mix(c,vec3(.565,.031,.014),.22*cap*smoothstep(.74,.94,UV.x));
	c*=.63+.37*smoothstep(.0,.36,local.y);
	ALBEDO=c;
	EMISSION=vec3(1.,.361,.061)*(.041*cap+.146*rim+.093*fleck);
	SPECULAR=.213+.193*cap;
	ROUGHNESS=clamp(.846-.382*cap+.078*fiber.g,.298,.934);
	NORMAL=normalize(NORMAL+vec3(.144*spot.r,.163*spot.g,.12*spot.b));
}
