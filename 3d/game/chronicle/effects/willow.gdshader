shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, depth_draw_never;
varying flat vec4 signs;
varying flat vec4 hue;
void vertex(){
	signs=INSTANCE_CUSTOM;
	hue=COLOR;
	// Unroll the seven facets for the stampede. The CPU fits each
	// contiguous section to the terrain and keeps the UV seams shared.
	if (signs.x < -5.5) {
		VERTEX.xy=vec2(0.,UV.y-.5);
	} else if (signs.x > 5.5) {
		// 将共用新月的三十段弯到本次刀口以内，锋尖带起一束金色刀风。
		float k=UV.x;
		float a=(k-1.)*(signs.x-6.);
		float breadth=.033+.181*pow(max(.0,sin(PI*k)),.72)*(.61+.46*k);
		float radius=.825+.175*k-breadth*UV.y;
		VERTEX=vec3(cos(a)*radius,.024-.063*k+.031*sin(PI*k)+.38*UV.y*breadth,sin(a)*radius);
	}
}
void fragment(){
	float k=clamp(UV.x,.0,1.);
	float j=abs(UV.y*2.-1.);
	float edge=1.-abs(dot(VIEW,NORMAL));
	float coverage=.73;
	vec3 c=hue.rgb;
	if(signs.x < -5.5){
		float x=signs.y+k;
		float v=UV.y;
		if(signs.x < -8.5){
			// A travelling wave with two soft crests. Narrow at the shoulder,
			// separated into thin wind streaks towards the loose trailing end.
			float trail=1.-k;
			float roll=sin(7.4*k+signs.y);
			float curve=.48+.108*sin(4.94*k)+(.034+.085*trail)*roll;
			float t=v-curve;
			float aa=clamp(.61*fwidth(t),.007,.19);
			float breadth=.041+.052*trail;
			float crest=1.-smoothstep(.0,breadth+aa,abs(t));
			float second=t+.077+.109*trail+.045*sin(k*8.13+signs.y+2.51);
			float rim=1.-smoothstep(.0,.034+aa,abs(second));
			float veil=1.-smoothstep(.0,.273,abs(t+.056));
			float taper=smoothstep(.0,.62,k)*(1.-smoothstep(.73,1.,k));
			float curl=.72+.28*sin(11.4*k+signs.y+3.*v);
			float lift=breadth/(breadth+aa);
			coverage=taper*(.136*veil+.484*lift*crest+.234*lift*rim*curl);
			c=mix(c*.72,vec3(1.,.823,.501),.867*crest);
		}else if(signs.x < -7.5){
			// Broken capillary foam. The whole patch stays tied to a point on
			// the water as the hull passes, with a darker trough behind it.
			float seed=signs.y;
			float crest=.49+.119*sin(4.53*k+seed)+.054*sin(13.1*k-1.3*seed);
			float s=v-crest;
			float billow=.59+.19*cos(18.*k+seed+3.*v)+.16*sin(27.*v+seed+9.*k)+.151*cos(52.*k-13.*v);
			float flecks=.5+.22*cos(43.*v-47.*k)+.22*sin(61.*k+8.3*seed)+.12*sin(23.*k+21.*v);
			float basin=1.-smoothstep(.055,.354,abs(s)*1.19);
			float foam=smoothstep(.23,.56,billow*(.81+.49*flecks)-abs(s)*2.33);
			float taper=smoothstep(.0,.31,k)*(1.-smoothstep(.748,1.,k));
			c=mix(vec3(.055,.187,.212),c*(.736+.415*flecks),smoothstep(-.21,.0,s));
			coverage=(.306*basin+.66*foam+.116*flecks*basin)*taper;
		}else if(signs.x < -6.5){
			// An individual heel scar. Break up the rear end; preserve a
			// fine bright edge on the side ejecting the loose material.
			float seed=signs.y;
			float edge_v=.36+.057*sin(7.*k+seed)+.029*cos(24.*k+seed);
			float width=.09+.24*(1.-k);
			float r=abs(v-edge_v)/width;
			float grit=.716+.225*sin(37.*v+seed+5.*k)+.108*cos(96.*k-4.*v);
			coverage=(1.-smoothstep(.0,1.,r))*grit*smoothstep(.0,.55,k)*(1.-smoothstep(.86,1.,k));
			c=mix(c*.131,c,smoothstep(-.05,.07,edge_v-v));
		}else{
			// One pressure bow: dyed leading threads and fading sediment.
			float gust=.149+.056*sin(.911*x)+.029*sin(3.78*x);
			float fibre=.581+.283*sin(1.81*x+2.2*v)+.135*cos(7.*x+v);
			float aa=clamp(fwidth(v)*.58,.012,.14);
			float wisp=1.-smoothstep(.018,.046+aa,abs(v-gust));
			float sheath=1.-smoothstep(.0,.72,abs(v-.33));
			float hair=1.-smoothstep(.008,.036+aa,abs(v-.48-.092*cos(1.75*x)));
			float fade=smoothstep(.0,.111,v)*(1.-smoothstep(.38,1.,v));
			coverage=(.49*wisp+.223*sheath+.26*hair)*fade*fibre;
			c=mix(c*.63,vec3(.97,.845,.612),.774*wisp);
		}
		ALBEDO=c;
	}else if(signs.x>5.5){
		float v=UV.y;
		float aa=clamp(fwidth(v)*.62,.005,.23);
		float ridge=1.-smoothstep(.012,.083+aa,abs(v-.125));
		float vein=.39+.1*cos(k*4.9);
		float hair=(1.-smoothstep(.0,.029+aa,abs(v-vein)))*(.56+.32*cos(k*21.));
		float brush=.6+.25*sin(44.*v+1.15*sin(6.*k))+.15*sin(88.*v+9.*k);
		float veil=1.-smoothstep(.04,.93,v);
		float taper=smoothstep(.0,.59,k)*(1.-smoothstep(.88,1.,k));
		c=mix(c*.84,vec3(1.,.884,.582),ridge+.28*hair);
		coverage=taper*(.94*ridge+.54*hair+.565*brush*veil)*smoothstep(.0,.071,v);
	}else if(signs.x>3.5){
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
	if(signs.x>=-5.5){ALBEDO=c*(1.+max(.0,signs.y));}
	ALPHA=hue.a*coverage;
}
