shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, world_vertex_coords;
#include "res://shaders/daylight.gdshaderinc"
#include "res://chronicle/terrain/landmark.gdshaderinc"

uniform sampler2D sight : hint_default_white, filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 extent;
uniform float air_time;
uniform float wind;
uniform float rain;
varying vec3 spot;
varying vec2 speckles;
varying float rising;
varying float patina;

mat2 curl79(float angle){
	float c=cos(angle),s=sin(angle);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex(){
	vec3 floor_point=MODEL_MATRIX[3].xyz;
	vec3 delta=VERTEX-floor_point;
	float seed=INSTANCE_CUSTOM.r;
	float travel=INSTANCE_CUSTOM.a;
	float size=1.-smoothstep(29.,38.,distance(floor_point,MAIN_CAM_INV_VIEW_MATRIX[3].xyz));
	// 斑点随叶片运动。风只改变舒展幅度，不修改已走过的时间。
	speckles=delta.xz*(3.2+1.7*seed)+INSTANCE_CUSTOM.xy;
	rising=0.;
	vec3 offset=vec3(0.);
	if(travel>.01){
		// 三个错开的落点，一轮十三秒。至多两片在空中，着地后停留再隐入落叶堆。
		float cycle=fract(air_time/13.31+travel*1.33333-.293);
		float t=clamp(cycle/(.314+.057*seed),0.,1.);
		float theta=6.283185*(seed+1.823*t);
		float swing=sin(theta);
		float flap=cos(theta*1.911+.37);
		float up=1.-smoothstep(.723,1.,t);
		float drift=(1.-t)*(.823+wind*.62+.337*seed);
		offset.xz=-vec2(.941,.338)*drift;
		offset.xz+=up*vec2(.276*swing,.327*cos(theta+.627))*(.94+.32*wind);
		offset.y=(3.084+1.281*seed)*(1.-t)+up*(.097*flap+.052*swing);
		offset.y+=.019*sin(3.14159*smoothstep(.964,1.,t));
		mat2 roll=curl79((swing*.927+.163*flap)*up);
		// 回旋随近地气流渐缓，进入落点时不反向快速自旋。
		mat2 turn=curl79((1.-t)*(1.-t)*(4.71+seed*4.25)+.35*up*swing);
		mat2 pitch=curl79(up*(.368*flap-.182));
		delta.xy=roll*delta.xy;
		delta.yz=pitch*delta.yz;
		delta.xz=turn*delta.xz;
		NORMAL.xy=roll*NORMAL.xy;
		NORMAL.yz=pitch*NORMAL.yz;
		NORMAL.xz=turn*NORMAL.xz;
		size*=smoothstep(.0,.027,cycle)*(1.-smoothstep(.642,.748,cycle));
		rising=smoothstep(.012,.51,offset.y);
	}
	spot=floor_point+offset+delta*size;
	VERTEX=spot;
	patina=.37*seed+.293*INSTANCE_CUSTOM.g+.31*(1.-INSTANCE_CUSTOM.b);
}

#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	float visible=texture(sight,spot.xz/extent).r;
	vec3 pores=texture(grain,speckles).rgb-.5;
	float stem=step(1.5,UV.x);
	float x=abs(UV.x);
	float detail=1.-smoothstep(.083,.447,fwidth(UV.y));
	float vein=(1.-smoothstep(.009,.044+.21*fwidth(UV.x),x))*detail;
	float side=UV.y*5.37-x*1.827;
	float branch=(1.-smoothstep(.011,.099,abs(fract(side)-.5)))*(1.-smoothstep(.114,.497,fwidth(side)));
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float wet=rain*(.73+.166*patina-.093*pores.r);
	float burn=smoothstep(.074,.31,.63*pores.b+.56*pores.g+.171*UV.y-.091*patina);
	vec3 pigment=COLOR.rgb*(1.12-.491*patina+.403*pores.r)*(1.-wet*.19);
	pigment=mix(pigment,vec3(.068,.041,.022)*(1.+.89*pores.g),.231*patina*(1.-rising));
	pigment*=mix(vec3(1.),vec3(.624,.526,.411),.717*burn);
	pigment*=1.+vec3(.218,.351,.183)*(vein+.433*branch);
	pigment=mix(pigment,pigment*vec3(.588,.839,.712),stem);
	ALBEDO=pigment*surface_daylight(spot)*visible;
	AO=mix(.742+.089*(1.-patina),1.,rising);
	ROUGHNESS=mix(1.,.718+.092*patina+.091*pores.b-.184*wet,visible);
	SPECULAR=visible*(.201+.127*wet);
	BACKLIGHT=vec3(.451,.252,.132)*rising*(1.-stem)*visible;
	RECEIVE_SUN(spot);
}
