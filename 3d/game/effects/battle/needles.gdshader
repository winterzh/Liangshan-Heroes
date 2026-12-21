shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
varying float strength;
void vertex(){
	vec3 p=MODELVIEW_MATRIX[3].xyz;
	vec3 course=(VIEW_MATRIX*vec4(INSTANCE_CUSTOM.xyz,0.)).xyz;
	vec2 axis=course.xy/max(.001,length(course.xy));
	vec2 across=vec2(axis.y,-axis.x);
	bool splash=length(course)<2.;
	float min_width=max(INSTANCE_CUSTOM.w,-p.z*.000767);
	float len=splash ? .031 : .0132*length(course.xy);
	VERTEX=vec3(axis*VERTEX.y*len+across*min_width*VERTEX.x,0.);
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(p,1.));
	strength=pow(INSTANCE_CUSTOM.w/min_width,.691);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float veil=1.-smoothstep(.0,1.,dot(p,p));
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a*strength*veil;
}
