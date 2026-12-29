shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform float size=1.;
uniform bool fade_at_ground=false;
uniform vec3 umber:source_color=vec3(.32,.225,.16);
uniform vec3 light_tone:source_color=vec3(.837,.713,.54);
varying float phase;
varying float turn;
varying vec3 grad;
varying float clearance;

float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.3);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 u=floor(p),d=fract(p);
	d=d*d*(3.-2.*d);
	return mix(mix(hash(u),hash(u+vec2(1.,0.)),d.x),mix(hash(u+vec2(0.,1.)),hash(u+1.),d.x),d.y);
}
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	phase=clamp(INSTANCE_CUSTOM.x/max(.001,INSTANCE_CUSTOM.z),0.,1.);
	turn=INSTANCE_CUSTOM.y+phase*1.06;
	grad=COLOR.rgb;
	VERTEX*=size*(.23+.86*sqrt(phase))*(.62+.95*COLOR.g);
	// Only footfalls report their height above the impact in custom.w.
	clearance=INSTANCE_CUSTOM.w+dot(vec2(INV_VIEW_MATRIX[0].y,INV_VIEW_MATRIX[1].y),VERTEX.xy);
}
void fragment(){
	vec2 v=UV*2.-1.;
	vec2 uv=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*v+grad.xy*3.;
	float f=noise(uv*2.4)+noise(uv*5.3+phase)*.42+noise(uv*12.1)*.19;
	float density=smoothstep(.05,1.17,(1.-length(v))*.9+f*.93-.46);
	ALBEDO=mix(umber,light_tone,clamp(.51+(.45-UV.y)*.51+.23*grad.x+.23*(f-.71),0.,1.));
	ALPHA=COLOR.a*.291*density*(1.-smoothstep(.53,1.,length(v)));
	if(fade_at_ground)ALPHA*=smoothstep(.015,.20,clearance);
}
