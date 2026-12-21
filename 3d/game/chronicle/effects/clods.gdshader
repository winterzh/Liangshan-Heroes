shader_type spatial;
render_mode cull_disabled;
uniform vec3 color_soil:source_color=vec3(.373,.258,.176);
varying float shine;
varying float grain;
void vertex(){
	float t=INSTANCE_CUSTOM.x;
	float a=INSTANCE_CUSTOM.y+t*13.1;
	mat2 roll=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	VERTEX.xy=roll*VERTEX.xy;
	VERTEX.xz=roll*VERTEX.xz;
	NORMAL.xy=roll*NORMAL.xy;
	NORMAL.xz=roll*NORMAL.xz;
	VERTEX*=vec3(.093,.126,.252)*(.5+pow(COLOR.g,2.)*2.31)*COLOR.a;
	shine=(1.-smoothstep(.02,.35,t))*COLOR.r;
	grain=COLOR.b;
}
void fragment(){
	ALBEDO=color_soil*(.55+grain);
	ROUGHNESS=.94;
	EMISSION=vec3(1.,.42,.098)*shine*shine;
}
