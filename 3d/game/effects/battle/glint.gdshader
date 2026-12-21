shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
varying float shine;
void vertex(){
	vec3 eye=MODELVIEW_MATRIX[3].xyz;
	vec2 axis=(VIEW_MATRIX*vec4(INSTANCE_CUSTOM.xyz,0.)).xy;
	float speed=length(axis);
	axis/=max(speed,.001);
	vec2 side=vec2(axis.y,-axis.x);
	float width=max(INSTANCE_CUSTOM.w,.00068*(-eye.z));
	vec2 line=width*(axis*VERTEX.y*(1.3+speed*.69)+side*VERTEX.x);
	VERTEX=vec3(line,0.);
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(eye,1.));
	shine=clamp(INSTANCE_CUSTOM.w/max(width,.0001),.0,1.);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float f=max(0.,1.-dot(q,q));
	ALBEDO=COLOR.rgb;
	ALPHA=f*f*COLOR.a*shine;
}
