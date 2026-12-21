shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
#include "res://shaders/brocade79.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/near_lens80.gdshaderinc"

uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 extent=vec2(120.);
uniform float wind;
uniform float rain;
uniform float air_time;
varying vec3 wp;
varying float loose;
varying flat float bundle;

void vertex(){
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bundle=floor(UV.x);
	// The upper edge is bound at the socket. Gravity and stiffness set the
	// shape in Blender, then a gust affects only the free length below it.
	loose=clamp(1.-UV.y,0.,1.);
	float t=air_time*2.73+dot(wp.xz,vec2(-1.81,-.93));
	float phase=t+bundle*.681-loose*1.37;
	float flutter=.68*sin(phase)+.21*sin(phase*2.11)+.11*sin(3.79*t+wp.x*31.);
	float tip=loose*loose*(1.-.44*rain);
	float sweep=(.028*wind+(.013+.021*wind)*flutter)*tip;
	float twist=.012*sin(phase*1.68)*tip;
	vec3 offset=vec3(.946*sweep-.318*twist,.162*abs(sweep),.318*sweep+.946*twist);
	// Keep the wind direction in world space even when the stand is angled.
	VERTEX+=transpose(mat3(MODEL_MATRIX))*offset/max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
	wp+=offset;
}

#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float known=texture(sight,wp.xz/extent).r;
	vec2 texel=vec2(fract(UV.x)*.025,loose*.203);
	vec4 thread=brocade79(texel,fwidth(texel),.431+bundle*.136,.0,.26+.35*loose);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float grazing=1.-clamp(dot(n,VIEW),0.,1.);
	vec3 c=fibre_colour79(COLOR.rgb,thread,grazing,rain,.0);
	NORMAL=normalize(n+vec3(thread.x,thread.y,0.)*.751);
	ALBEDO=c*known*surface_daylight(wp);
	ROUGHNESS=clamp(.875-.19*rain+.13*(1.-thread.z),.54,.973);
	SPECULAR=(.132+.072*rain)*known;
	RECEIVE_SUN(wp);
	BACKLIGHT=vec3(.157,.082,.049)*(.37+.63*loose);
}
