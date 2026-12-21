// Preserve the albedo seen by the skylight, reflections, lanterns, SSIL
// and light bakes. A passing cloud attenuates only direct sunlight.
// Mobile may force vertex lighting, bypassing light(); keep its fragment
// projection independent of the GPU's vertex shading policy.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS && !defined(GALLERY_OPAQUE)
varying vec2 beam_gloss;
#define RECEIVE_SUN(P) beam_gloss=vec2(sky_sunlight(P),SPECULAR)
vec3 surface_daylight(vec3 receiver_at){return vec3(1.);}

float schlick_weight(float cosine){
	float x=1.-clamp(cosine,0.,1.);
	float x2=x*x;
	return x2*x2*x;
}

void light(){
	float n_dot_l=dot(NORMAL,LIGHT);
	float nl=max(n_dot_l,0.);
	float nv=max(dot(NORMAL,VIEW),.001);
	vec3 h=(VIEW+LIGHT)*inversesqrt(max(.00001,2.+2.*dot(VIEW,LIGHT)));
	float lh=clamp(dot(LIGHT,h),0.,1.);
	float nh=clamp(dot(NORMAL,h),0.,1.);
	// Burley diffuse with retroreflection at grazing angles.
	float f90=2.*ROUGHNESS*lh*lh-.5;
	float wrap=(1.+f90*schlick_weight(nl))*(1.+f90*schlick_weight(nv));
	vec3 incoming=LIGHT_COLOR*(ATTENUATION*(LIGHT_IS_DIRECTIONAL?beam_gloss.x:1.)/PI);
	vec3 diffuse=vec3(nl*wrap);
#ifdef SUN_TRANSMISSION
	// Thin foliage and cloth transmit more as the source moves behind
	// the blade. The engine multiplies diffuse by the albedo once.
	diffuse+=BACKLIGHT*(1.-nl)*(.87+.31*max(-n_dot_l,0.));
#endif
	DIFFUSE_LIGHT+=incoming*diffuse;
	// Isotropic GGX and height-correlated Smith masking. LIGHT_COLOR is
	// multiplied by pi in Godot, cancelled above along with the NDF's pi.
	float alpha=max(.025,ROUGHNESS*ROUGHNESS);
	float a2=alpha*alpha;
	float denom=1.-(1.-a2)*nh*nh;
	float ndf=a2/(denom*denom);
	float lambda_l=nv*sqrt((1.-a2)*nl*nl+a2);
	float lambda_v=nl*sqrt((1.-a2)*nv*nv+a2);
	float visibility=.5/max(lambda_v+lambda_l,.00001);
	vec3 f0=mix(vec3(.16*beam_gloss.y*beam_gloss.y),ALBEDO,METALLIC);
	vec3 f=mix(f0,vec3(clamp(16.66*dot(f0,vec3(1.)),0.,1.)),schlick_weight(lh));
	SPECULAR_LIGHT+=incoming*(nl*ndf*visibility*SPECULAR_AMOUNT)*f;
}
#else
#define RECEIVE_SUN(P)
vec3 surface_daylight(vec3 receiver_at){return projected_daylight(receiver_at);}
#endif
