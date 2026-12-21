#include "res://chronicle/terrain/landmark.gdshaderinc"
// Timber, attached flags and horsehair use one cone in the main camera.
// A light or a reflection must never see a hole made for the player.
uniform float lens_range80=0.;
varying flat vec4 viewer80;

vec4 lens_view80(vec3 eye,vec3 main_eye,bool perspective){
	vec3 delta=eye-main_eye;
	bool main_view=!IN_SHADOW_PASS && perspective && dot(delta,delta)<.0001;
	return vec4(main_eye,main_view?min(7.6,lens_range80*.642):-1.);
}

bool lens_cut80(vec4 eye,vec2 uv,float depth,vec2 pixel){
	if(eye.w<0.){return false;}
	float cover=landmark_coverage(uv,eye.xyz,depth)*.884;
	if(eye.w>0. && depth<eye.w){
		float z=depth/eye.w;
		float centre=1.-smoothstep(.15,.61,length(uv-vec2(.5,.537)));
		float cone=1.-smoothstep(.34,.992,z);
		float sides=mix(.973,.513,smoothstep(.15,.78,z));
		cover=max(cover,cone*mix(sides,.993,centre));
	}
	return cover>.001 && fract(52.982*fract(dot(pixel,vec2(.06711056,.00583715))))<cover;
}
