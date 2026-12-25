shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/near_lens80.gdshaderinc"

uniform sampler2D thread90 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 chart_extent=vec2(128.);
uniform float rain=0.;
instance uniform vec4 joinery_range=vec4(0.);
varying vec3 point_m;
varying flat float fade;
varying flat int panel;

void vertex(){
	point_m=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	float d=length((MODEL_MATRIX*vec4(joinery_range.xyz,1.)).xyz-viewer80.xyz);
	fade=smoothstep(joinery_range.w*.792,max(.1,joinery_range.w-.08),d);
	panel=int(floor(UV.x*.5));
}

#include "res://shaders/sunlight79.gdshaderinc"

void fragment(){
	if(fade>.001 && fade>fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))) {discard;}
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	float vis=texture(sight,point_m.xz/chart_extent).r;
	vec3 dye=COLOR.rgb;
	vec2 st=vec2((fract(UV.x)-.17)/.66,UV.y);
	// Derive gradients before selecting a material. A discontinuity at
	// a cuff should not make the neighbouring cloth flash on a dolly.
	vec2 dx=dFdx(UV)*vec2(1.515,1.);
	vec2 dy=dFdy(UV)*vec2(1.515,1.);
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float r=.776;
	float s=.273;
	float m=0.;
	if(panel==0){
		// Skin, partly in the cool shade of the fabric awning.
		r=.635;
		s=.316;
		dye*=vec3(1.044,1.056,1.084);
		BACKLIGHT=dye*vec3(.076,.037,.021);
	}else if(panel==1){
		r=.571;
		s=.21;
		dye*=1.+.161*edge;
	}else if(panel==2 || panel==9 || panel==7){
		r=panel==2?.322:.39;
		s=.42;
		m=panel==7?.69:.0;
	}else if(panel>=4 && panel<=6){
		vec2 size=panel==4?vec2(3.5,2.36):panel==5?vec2(2.,.87):vec2(4.,1.35);
		vec4 yarn=textureGrad(thread90,st*size,dx*size,dy*size);
		dye*=.992+.59*(yarn.b-.5)+.108*edge*edge;
		r=.801+.158*(yarn.a-.5)-.123*rain;
		s=.257;
		NORMAL_MAP=vec3(yarn.rg,1.);
		NORMAL_MAP_DEPTH=panel==6?.52:.315;
	}else if(panel==8){
		r=.69;
	}
	ALBEDO=dye*vis*surface_daylight(point_m);
	ROUGHNESS=r;
	SPECULAR=s;
	METALLIC=m;
	RECEIVE_SUN(point_m);
}
