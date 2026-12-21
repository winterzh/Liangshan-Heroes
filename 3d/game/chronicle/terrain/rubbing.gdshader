shader_type spatial;
render_mode cull_back,unshaded,blend_mix,depth_draw_always,shadows_disabled;
#include "res://chronicle/terrain/landmark.gdshaderinc"
// A restrained body wash with brighter rim, a faint moving silk line and
// diagonal hatching for invalid placements. Blended, without screen noise.
uniform vec3 ink:source_color;
uniform bool refused=false;
uniform float phase=0.;
varying vec3 world;
varying vec3 upnormal;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	upnormal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	vec3 n=normalize(upnormal);
	float edge=pow(1.-abs(dot(VIEW,NORMAL)),2.284);
	float shade=.5+.5*dot(n,normalize(vec3(.72,.83,.38)));
	float pulse=.5+.5*sin(world.y*7.37-phase*1.92+world.x*.174);
	float dry=fract((FRAGCOORD.x+FRAGCOORD.y)/17.5);
	float hatch=refused?1.-smoothstep(.186,.358,dry):0.;
	// Retain tile, timber and panel values inside a single action colour.
	float timber=dot(COLOR.rgb,vec3(.21,.69,.10));
	float tone=.373+.364*shade+.319*edge+.319*sqrt(timber)+.083*pulse;
	ALBEDO=ink*tone*(1.-.26*hatch)+vec3(.092)*edge;
	ALPHA=.52+.175*edge+.068*pulse-.155*hatch;
}
