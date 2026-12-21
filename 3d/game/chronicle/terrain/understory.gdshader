shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://chronicle/terrain/landmark.gdshaderinc"
uniform float wind;
uniform float rain;
uniform float air_time;
uniform float fade_at=48.;
uniform vec3 focus;
uniform sampler2D sight:filter_linear,repeat_disable;
uniform vec2 extent=vec2(120.);
varying vec3 world;
varying float variation;
varying float tip;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float phase=dot(base.xz,vec2(-.711,-.321));
	float t=air_time*1.52+wind*.81;
	float ripple=sin(phase+t)*.62+sin(phase*2.7+t*2.)*.19+sin(phase*.45+t*.55)*.34;
	float softness=pow(clamp(VERTEX.y*3.13,0.,1.),1.82);
	float slope=wind*.23+ripple*(.026+wind*.17);
	float d=distance(base,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade=1.-smoothstep(fade_at*.69,fade_at,d);
	vec2 sway=vec2(.939,.327)*slope*softness;
	vec3 bend=vec3(sway.x,-length(sway)*.236,sway.y);
	// Convert metre offsets to instance local space so wind has the same
	// bearing across adjacent MultiMesh patches with random yaw.
	VERTEX+=transpose(mat3(MODEL_MATRIX))*bend/max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
	VERTEX.y=mix(-.096,VERTEX.y,fade);
	variation=sin(dot(base.xz,vec2(344.23,5.91)));
	tip=smoothstep(-.047,.244,VERTEX.y);
}
#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	float width=fwidth(UV.x);
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float known=texture(sight,world.xz/extent).r;
	float gleam=1.+.087*variation;
	float gold=.5+.5*sin(dot(world.xz,vec2(.956,.472)));
	vec3 tint=COLOR.rgb*gleam*mix(vec3(.81,.947,1.09),vec3(.994,1.016,.949),gold);
	tint*=known*(1.-rain*.189);
	tint*=surface_daylight(world);
	// The folded litter and seed heads are more opaque than live sedge.
	// Blade sections from Atelier.vertex use u=17.11..17.89.
	float straw=smoothstep(-.007,.067,COLOR.r-COLOR.g);
	float thin=tip*(1.-.67*straw);
	float closeup=1.-smoothstep(.071,.457,width);
	float midrib=(1.-smoothstep(.0,.051+.39*width,abs(UV.x-17.5)))*closeup;
	tint*=mix(vec3(.724,.801,.909),vec3(.943,.976,.998),tip)*(1.+.187*thin*midrib);
	tint*=1.-.131*straw*tip;
	ALBEDO=tint;
	AO=.619+.381*tip;
	AO_LIGHT_AFFECT=.194;
	ROUGHNESS=mix(1.,.858-.185*closeup*thin-.149*rain+.053*straw,known);
	SPECULAR=known*(.192+.095*thin*closeup+.105*rain-.021*straw);
	RECEIVE_SUN(world);
	EMISSION=tint*.006;
	BACKLIGHT=vec3(.229,.326,.119)*(.218+.782*thin)*(1.-.264*midrib);
}
