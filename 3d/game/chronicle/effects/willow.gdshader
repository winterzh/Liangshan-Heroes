shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, depth_draw_never;
varying flat vec4 signs;
varying flat vec4 hue;
void vertex(){
	signs=INSTANCE_CUSTOM;
	hue=COLOR;
}
void fragment(){
	float k=clamp(UV.x,.0,1.);
	float j=abs(UV.y*2.-1.);
	float edge=1.-abs(dot(VIEW,NORMAL));
	float coverage=.73;
	vec3 c=hue.rgb;
	if(signs.x>3.5){
		float v=UV.y+.025*sin(k*45.);
		float fine=1.-smoothstep(.017,.099,abs(v-.183));
		float point=pow(max(.0,sin(k*3.14159265)),.82);
		float plume=1.-smoothstep(.15,.69,v+.023*sin(k*27.));
		float silk=.63+.23*sin(103.*v+1.4*cos(k*13.))+.11*sin(227.*v+k*6.);
		c=mix(c,vec3(1.,.94,.75),fine*.73);
		coverage=point*(fine*.97+plume*silk*.55)*(1.-smoothstep(.89,1.,j));
	}else if(signs.x>2.5){
		// Thin, uneven feather edges on the marksman's ink. Keep a warm
		// luminous spine, without turning the whole brush tip solid white.
		float v=UV.y;
		float fiber=.63+.37*smoothstep(.08,.95,sin((v+.09*sin(k*4.))*47.+k*11.)*.5+.5);
		float fade=smoothstep(.07,.84,k)*(1.-smoothstep(.82,1.,k));
		float ridge=1.-smoothstep(.01,.133,abs(v-.24));
		float veil=(1.-smoothstep(.21,.94,v))*.58*fiber;
		c=mix(c,vec3(1.,.84,.54),ridge*.37);
		coverage=fade*(.24*ridge+veil+.13)*(1.-smoothstep(.72,.99,j));
	}else if(signs.x<.5){
		float s=smoothstep(.0,.91,k);
		float r=1.-smoothstep(.48,.99,j);
		c=mix(c,vec3(1.,.927,.76),s*r*.57);
		coverage=pow(k,1.19)*(.21+.79*r)*(1.-smoothstep(.962,1.,k));
	}else if(signs.x<1.5){
		coverage=(.43+.56*pow(edge,.9))*(1.-smoothstep(.81,1.,j));
	}else{
		coverage=clamp(.4+.6*(1.-edge),.0,1.);
	}
	ALBEDO=c*(1.+max(.0,signs.y));
	ALPHA=hue.a*coverage;
}
