#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
#define CROWN80
// Rooted variation, shared by both shapes of a tree and every shadow pass.
// Keep this in the vertex stage so no extra material or draw is needed.
vec4 woodland80(vec3 pigment,vec2 root,vec2 chart,float species,vec3 exposure,float phase){
	float seed=fract(dot(root,vec2(.75487766,.56984029)));
	float temper=2.*seed-1.;
	float flutter=0.;
	if(chart.x>9.8 && chart.x<11.2){
		float tip=clamp(chart.y,0.,1.);
		float flush=temper*(.45+.39*exposure.y+.16*tip);
		vec3 shift=species>.08 ? vec3(.111,.041,-.087) : vec3(.163,-.047,-.096);
		pigment*=vec3(1.)+shift*flush;
		// A small torsion around the petiole. It must be exactly zero at
		// the attachment, even with the main wind at full strength.
		flutter=tip*tip*sin(phase+seed*6.2831853);
	}else if(species<.05 && chart.x<1.2){
		pigment*=vec3(1.)+vec3(.099,.025,-.103)*temper*(.41+.59*exposure.y);
	}else if(chart.x>4.8){
		// Grey-green at the root flare, warmer exposed upper branches.
		pigment*=mix(vec3(1.034,1.013,.986),vec3(.879,.979,.897),exposure.z);
		pigment*=vec3(1.)+temper*vec3(.071,.056,.023);
	}
	return vec4(pigment,flutter);
}

// Marginal teeth on the green field elm have ascending pinnate veins.
// Filter in leaf space before they shrink below a screen pixel.
float elm_veins80(float across,float along,vec2 footprint){
	float line=abs(fract((along-across*(.189-.073*across))*6.5)-.5)/6.5;
	float pixel=footprint.y+.378*footprint.x;
	float width=.014*(1.-.68*across);
	return (1.-smoothstep(.018,.061,pixel))*(1.-smoothstep(0.,width+.48*pixel,line))
			*width/max(width,pixel);
}
#endif
