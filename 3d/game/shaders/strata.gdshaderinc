float hash2d(vec2 v) {
	vec3 p=fract(vec3(v.xyx)*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}

float cloud_noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2d(i),hash2d(i+vec2(1.,0.)),f.x),
		mix(hash2d(i+vec2(0.,1.)),hash2d(i+1.),f.x),f.y);
}

vec2 cloud_octave(vec2 p) {
	return mat2(vec2(1.74,1.11),vec2(-1.11,1.74))*p+vec2(8.2,13.4);
}

float strata(vec2 p) {
	float total=0.;
	float weight=.52;
	for (int i=0;i<5;i++) {
		total+=weight*cloud_noise(p);
		p=cloud_octave(p);
		weight*=.495;
	}
	return total;
}

// Coordinates of the low deck are also used by its sun-facing sample in
// the sky pass. Do not advect the two samples independently in screen space.
vec2 low_deck(vec3 ray,vec2 intercept,vec2 flow,float wisps) {
	float elevation=max(.0,ray.y);
	vec2 plane=(ray.xz+intercept*(elevation/72.))/(.195+elevation);
	return plane*1.87+vec2(.41,.22)*wisps-flow*2.84;
}

// The same two cloud layers are evaluated at the solar ray in the sky
// and across an orthographic field on the ground. Coordinates are in
// metres from the chart centre on the y=0 intercept of each light ray.
vec3 cloud_layers(vec3 ray,vec2 intercept,float drift_speed,float wetness){
	float elevation=max(.0,ray.y);
	vec2 flow=vec2(1.,.23)*drift_speed;
	vec2 high_plane=(ray.xz+intercept*(elevation/144.))/(.39+elevation);
	float wisps=strata(high_plane*vec2(2.51,3.72)-flow*1.23);
	float cloud=strata(low_deck(ray,intercept,flow,wisps));
	float mass=smoothstep(.417,.706,cloud+.13*(wisps-.5)+.18*wetness);
	return vec3(wisps,cloud,mass);
}

float cloud_cover_at(vec3 layers,float elevation) {
	float fringe=smoothstep(.44,.69,layers.x)*smoothstep(.07,.31,elevation);
	return mix(layers.z,1.,.18*fringe);
}
