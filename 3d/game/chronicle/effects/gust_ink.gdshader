shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;
#include "res://chronicle/effects/cinders.gdshaderinc"
uniform vec3 dust : source_color=vec3(.96,.78,.41);
varying flat vec4 tip;
varying float up;
varying vec3 point;
void vertex(){
	tip=INSTANCE_CUSTOM;
	point=VERTEX;
	up=VERTEX.y+.5;
	if(tip.x>2.5&&tip.x<3.5){
		float wave=sin(tip.w*8.6+up*7.+tip.y*43.);
		VERTEX.xz*=(1.25-.73*up)*(.98+.21*wave);
		VERTEX.x+=up*wave*.17;
		VERTEX.z+=up*cos(2.*tip.w+VERTEX.x)*.19;
	}
}
void fragment(){
	float edge=clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 c=dust*2.3;
	float alpha=COLOR.a;
	if(tip.x>4.5){
		c=mix(vec3(.091,.068,.074),vec3(.32,.23,.196),edge*.73);
		alpha*=edge;
	}else if(tip.x>3.5){
		c=vec3(4.9,1.12+tip.y,.11);
	}else if(tip.x>2.5){
		vec2 uv=vec2(dot(point.xz,vec2(.74,.62)),up*.8)+vec2(tip.y*13.,tip.y*41.-tip.w*1.12);
		float n=sparks(uv*2.33);
		float heat=1.04-up*.89+n*.79-.43+(edge-.63)*.47;
		c=mix(vec3(.82,.036,.004),vec3(3.1,.49,.016),smoothstep(.22,.64,heat));
		c=mix(c,vec3(4.28,2.3,.25),smoothstep(.61,.965,heat));
		c=mix(c,vec3(5.2,3.9,1.4),smoothstep(.93,1.16,heat));
		alpha*=smoothstep(.24,.51,heat)*smoothstep(.0,.54,edge)*(1.-smoothstep(.68,.97,up));
	}else if(tip.x>1.5){
		c=vec3(.77,.86,1.7);
		alpha*=.29+.67*(1.-edge);
	}else if(tip.x>.5){
		c=mix(vec3(1.18,1.31,1.96),vec3(.139,.085,.697),up);
		alpha*=1.-smoothstep(.33,1.,up);
	}
	ALBEDO=c; ALPHA=alpha;
}
