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
	float cover=landmark_coverage(uv,eye.xyz,depth);
	// Keep a feathered transition. Over the actor itself no stationary tile
	// samples should show through a moving face or the end of a blade.
	// Carve one contiguous gap including the feet and a short piece of road.
	// Sharpen the inner transition, never the outer fade or the lens cone.
	// Restrict to architecture so a tree retains the narrower screen mask.
	cover=mix(cover,smoothstep(.034,.644,cover),.934);
	if(cover>.961){cover=1.;}
	if(eye.w>0. && depth<eye.w){
		float z=depth/eye.w;
		// The leading 40% at the edge of a shot belongs to the lens.
		// A shallow feather keeps tiled roofs out of an extended
		// half-transparent state without switching the whole building off.
		vec2 delta=(uv-vec2(.5,.537))*vec2(1.215,1.);
		float centre=1.-smoothstep(.121,.677,length(delta));
		float reach=mix(.714,1.,centre);
		float feather=mix(.134,.222,centre);
		float cone=1.-smoothstep(reach-feather,reach,z);
		cover=max(cover,cone);
	}
	return cover>.001 && fract(52.982*fract(dot(pixel,vec2(.06711056,.00583715))))<cover;
}
