shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode diffuse_burley,specular_schlick_ggx,cull_back;
#include "res://chronicle/terrain/landmark.gdshaderinc"
// Timber and roofing rise only as the crew actually works.
#include "res://shaders/prelight.gdshaderinc"
uniform vec3 ink : source_color=vec3(.31,.61,.45);
uniform sampler2D sight : filter_linear,repeat_disable;
uniform vec2 extent=vec2(120.);
instance uniform float floor_limit=1000.;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	if(wp.y>floor_limit){discard;}
	float visibility=texture(sight,wp.xz/extent).r;
	float exposed=1.-smoothstep(.0,.046,floor_limit-wp.y);
	vec3 bounce=prelight_transfer(UV2,COLOR.a);
	vec3 unfinished=mix(COLOR.rgb*mix(vec3(1.),transferred_chroma(bounce),.43),ink,.098);
	AO=.34+.66*bounce.g;
	AO_LIGHT_AFFECT=.18;
	ALBEDO=mix(unfinished,ink,exposed*.55)*visibility*projected_daylight(wp);
	EMISSION=ink*exposed*.19*visibility;
	ROUGHNESS=.861;
	SPECULAR=.153;
}
