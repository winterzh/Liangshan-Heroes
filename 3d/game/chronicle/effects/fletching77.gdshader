shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 与普通箭共用竹杆和三片羽的真实网格，UV.x 是制件编号。飞行、着地和入土
// 的箭同一批绘制。自定义数据是相机距离、是否落地、碰撞亮度与羽色差。
varying flat vec4 shot;
void vertex(){
	shot=INSTANCE_CUSTOM;
}
void fragment(){
	float edge=smoothstep(5.46,5.98,UV.x);
	float metal=smoothstep(2.45,3.,UV.x)*(1.-smoothstep(4.,4.65,UV.x))+edge;
	float plume=1.-smoothstep(.06,.82,abs(UV.x-5.));
	float barb=.91+.09*sin(UV.y*485.);
	vec3 bamboo=COLOR.rgb*mix(.84,1.18,shot.w);
	vec3 feather=mix(vec3(.08,.25,.24),vec3(.69,.74,.58),smoothstep(.046,.17,UV.y))*barb;
	vec3 ink=mix(bamboo,feather,plume);
	float flash=shot.z*(.38+metal*.84);
	float gleam=smoothstep(.875,.941,UV.y)*(1.-shot.y);
	ALBEDO=ink;
	METALLIC=metal*.78;
	ROUGHNESS=mix(.68,.35,metal)-.06*edge;
	BACKLIGHT=plume*ink*.25;
	EMISSION=(.06+shot.x*.26)*ink + vec3(1.,.62,.21)*(flash+gleam*(.38+edge*.38+shot.x*.92));
}
