// Optional campaign-only mask of important actors. Never cuts scenery behind the
// actor. Reflection and shadow cameras are deliberately excluded.
uniform sampler2D landmark_mask : filter_linear, repeat_disable;
uniform bool landmark_enabled = false;
uniform vec3 landmark_eye = vec3(0.);
float landmark_coverage(vec2 screen, vec3 eye, float depth) {
	if (IN_SHADOW_PASS || !landmark_enabled || dot(eye-landmark_eye,eye-landmark_eye)>.085) { return 0.; }
	vec2 m=texture(landmark_mask,screen).rg;
	if (m.r<.017) { return 0.; }
	float range=m.g/m.r;
	float front=smoothstep(.117,.941,176.*range*range-depth);
	return front*m.r;
}
bool in_front_of_landmark(vec2 screen, vec3 eye, float depth, vec2 pixel) {
	float cover=landmark_coverage(screen,eye,depth);
	if(cover<=.001){return false;}
	float dither=fract(52.982*fract(dot(pixel,vec2(.06711056,.00583715))));
	return dither<cover;
}
