shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
varying float gold;
varying float opacity;
varying float travel;
void vertex(){
	vec3 origin=MODELVIEW_MATRIX[3].xyz;
	vec3 tangent=normalize(MODELVIEW_MATRIX[2].xyz);
	vec2 side=length(tangent.xy)>.001 ? normalize(vec2(tangent.y,-tangent.x)) : vec2(0.,1.);
	gold=INSTANCE_CUSTOM.x;
	float extent=INSTANCE_CUSTOM.y;
	opacity=INSTANCE_CUSTOM.z;
	travel=INSTANCE_CUSTOM.w;
	float width=max(.054+gold*.151,-origin.z*.00389);
	float fraction=.5*VERTEX.x+.5;
	vec3 tip=(.914-fraction)*tangent;
	VERTEX=vec3(side*VERTEX.y*width,0.)-tip*extent;
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(origin,1.));
}
void fragment(){
	float x=UV.x;
	float y=abs(UV.y*2.-1.);
	float shaft=(1.-smoothstep(.066,.287,y))*(1.-smoothstep(.871,.938,x))*smoothstep(.247,.496,x);
	float haze=(1.-smoothstep(.0,1.,y))*smoothstep(.0,.794,x)*(1.-smoothstep(.81,1.,x));
	float head=1.-smoothstep(.0,1.,length(vec2((x-.862)*8.49,y*1.713)));
	vec3 streak=mix(vec3(.906,.713,.39),vec3(3.66,1.25,.127),gold);
	vec3 core=mix(vec3(2.76,2.67,2.),vec3(7.21,4.62,.89),gold);
	vec3 shaft_colour=mix(vec3(.057,.028,.009),vec3(4.33,2.18,.168),gold);
	ALBEDO=mix(mix(streak,shaft_colour,shaft),core,head);
	ALPHA=clamp(max(shaft,head)+.351*haze*haze,.0,1.)*opacity;
	if(gold>.5){
		float angle=x*12.8+travel*14.1;
		float curl=(UV.y*2.-1.)-(1.-x)*(.416*sin(angle)+.123*sin(angle*2.37));
		float twin=(UV.y*2.-1.)-(1.-x)*.391*sin(angle*1.147+2.331);
		float braid=1.-smoothstep(.021,.16,min(abs(curl),abs(twin)));
		braid*=smoothstep(.0,.59,x)*(1.-smoothstep(.738,.89,x));
		float star=1.-smoothstep(.0,.719,length(vec2((x-.853)*7.713,y*1.44)));
		ALBEDO=mix(vec3(.987,.22,.016),vec3(5.419,2.436,.176),braid);
		ALBEDO=mix(ALBEDO,vec3(8.79,5.19,1.31),star);
		ALPHA=clamp(max(star,.84*braid)+.614*haze*haze,.0,1.)*opacity;
	}
}
