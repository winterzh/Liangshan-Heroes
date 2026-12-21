// Coarse linen dyed in lengths, with a narrow silk weft at the bound edge.
// Evaluate in cloth metres. The weave must stay attached to a billowing flag,
// including when seen in the lake or from the back of the standard.
float yarn_seed(vec2 ij) {
	vec3 v=fract(ij.xyx*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}

float yarn_dye(vec2 p) {
	vec2 g=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(yarn_seed(g),yarn_seed(g+vec2(1.,0.)),f.x),
		mix(yarn_seed(g+vec2(0.,1.)),yarn_seed(g+1.),f.x),f.y)-.5;
}

// xy: slope along warp and weft. z: dye density. w: exposed pale filaments.
// The broad clouds of dye remain at tactical zoom. Thin cords are integrated
// to their mean before the threads are small enough to shimmer in motion.
vec4 brocade79(vec2 m,vec2 pixel,float batch,float braid_mask,float worn) {
	vec2 p=m+vec2(.831,1.537)*batch;
	float radius=max(pixel.x,pixel.y);
	float blot=yarn_dye(p*vec2(3.71,2.61))*(1.-smoothstep(.079,.196,radius));
	float nap=0.;
	float slub=0.;
	float transverse=0.;
	vec2 threads=vec2(0.);
	if(radius<.066) {
		// Fade even the near axis at grazing angles. The long axis of an
		// oblique pixel can cross the cutoff while the other stays tiny.
		float oblique=1.-smoothstep(.023,.066,radius);
		nap=yarn_dye(p*vec2(12.6,9.33))*(1.-smoothstep(.019,.066,radius));
		slub=yarn_dye(p*vec2(53.7,7.7))*(1.-smoothstep(.005,.025,pixel.x))*oblique;
		transverse=yarn_dye(p*vec2(6.2,79.3))*(1.-smoothstep(.003,.018,pixel.y))*oblique;
		// The cords are bundles of fibres, not a screen-space grid.
		vec2 period=vec2(119.,131.);
		vec2 weight=1.-smoothstep(vec2(.18),vec2(.51),pixel*period);
		threads=weight*oblique*sin(6.2831853*(period*m+vec2(nap,blot)*.37));
	}
	float lift=clamp(worn*(.47+.82*nap+.71*blot)+max(0.,slub-.183)*.47,.0,1.);
	float tone=1.+.237*blot+.192*nap+.208*slub+.151*transverse
		+(.049+.043*braid_mask)*(threads.x+threads.y-threads.x*threads.y);
	vec2 slope=vec2(slub,transverse)*.157+threads*vec2(.066,.039);
	return vec4(slope,tone,lift);
}

// Fibres showing through the surface warm the red dye and mute brass-yellow
// edging. A small, view-dependent lift from the nap is lost as the yarn wets.
vec3 fibre_colour79(vec3 dyed,vec4 yarn,float rim_light,float damp,float trim) {
	float y=dot(dyed,vec3(.213,.715,.072));
	vec3 neutral=vec3(1.24,1.021,.766)*y;
	vec3 pigment=mix(dyed,neutral,.105+.042*trim);
	pigment=mix(pigment,neutral*1.18+vec3(.054,.041,.024),yarn.w*.461);
	pigment+=vec3(.028,.025,.019)*rim_light*rim_light*(1.-damp)*(.58+.42*trim);
	return pigment*(.844-.048*trim)*yarn.z*(1.-damp*.224);
}
