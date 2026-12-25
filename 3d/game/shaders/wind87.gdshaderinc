// Keep caster positions and visible branches on the same wave.
vec2 crown_wind87(float phase,float t,float h,float softness87,float wind87){
	float ripple = sin(phase+t)*.61+sin(phase*2.7+t*2.)*.19+sin(phase*.45+t*.55)*.34;
	float factor = max(0.,h)*softness87;
	return vec2(.96,.28)*(wind87*.68+ripple*(.12+wind87*.47))*factor;
}

vec3 crown_bend87(vec2 motion,mat3 axes87){
	return transpose(axes87) * vec3(motion.x,-length(motion)*.21,motion.y) /
			max(.01,dot(axes87[0],axes87[0]));
}
