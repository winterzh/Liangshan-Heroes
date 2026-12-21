shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float period;
varying float beam;
varying float voltage;
void vertex(){
	vec3 p=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 direction=(MODELVIEW_MATRIX*vec4(NORMAL,0.)).xy;
	vec2 side=length(direction)>.0001 ? normalize(vec2(-direction.y,direction.x)) : vec2(1.,0.);
	float radius=max(.0031,UV2.x*max(.191,-p.z*.00411));
	float f=max(.0,period-UV2.y);
	voltage=step(UV2.y,period)*max(exp(-10.2*f),.712*exp(-21.*abs(f-.169)));
	voltage*=1.-smoothstep(.321,.553,f);
	voltage*=.134+.87*smoothstep(.066,.92,UV2.x);
	VERTEX=p+vec3(side*UV.x*radius,0.);
	MODELVIEW_MATRIX=mat4(1.);
	beam=UV.x;
}
void fragment(){
	float width=abs(beam);
	float aa=clamp(fwidth(width),.01,.32);
	float core=1.-smoothstep(.013,.066+aa*.76,width);
	float halo=(1.-smoothstep(.0,1.,width));
	ALBEDO=vec3(.193,.396,1.136)*halo+vec3(5.84,6.33,8.853)*core;
	ALPHA=voltage*halo;
}
