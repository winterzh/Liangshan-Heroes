shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 ink:source_color=vec3(.92,.66,.27);
uniform int form=0;
uniform float age=.0;
uniform float length_s=.6;
uniform float scale_m=1.;
uniform vec3 wrist=vec3(.0,1.2,.0);
uniform float heat=1.;
uniform float number=3.;
uniform float roll=0.;
uniform vec3 vector=vec3(.0,.0,1.);
varying float weight;
varying float stroke;
varying float tip;

const float CIRCLE=6.28318530718;
vec3 ring(float q){
	return vec3(cos(q),0.,sin(q));
}
float jitter(float n){
	return fract(sin(n*751.767+1.358)*437.43);
}
void vertex(){
	float band=UV2.x;
	float x=UV.x;
	float y=UV.y*2.-1.;
	float t=clamp(age/max(length_s,.01),.0,1.);
	float k=jitter(band);
	float angle=roll+band*2.39996;
	float shape=max(.0,4.*x*(1.-x));
	float thick=pow(shape,.62);
	float f=age;
	float begin=smoothstep(.0,.12,t);
	float end=1.-smoothstep(.46,1.,t);
	weight=1.;
	stroke=band;
	tip=x;
	vec3 p=vec3(.0);
	if(form==0){
		// Breath drawn in from the ground to the moving hands.
		float v=clamp((x-.5)*.93+t*1.18+k*.19-.12,.0,1.);
		float az=angle+3.35*v+1.31*t;
		float r=(.9+.74*k)*scale_m*(1.-.85*pow(v,1.4));
		p=ring(az)*r+mix(vec3(.0,.12,.0),wrist,v);
		p.y+=(.057+.63*k)*sin(v*3.141593);
		p+=vec3(sin(az),1.,-cos(az))*y*thick*(.042+k*.069);
		weight=(.24+.37*k)*(.65+.53*begin)*(1.-smoothstep(.82,1.,t));
		if(band>6.1){
			float u=angle+1.48*t+1.42*x;
			p=ring(u)*(scale_m*(1.3+.69*(1.-t)+k*.25)+thick*y*.091);
			p.y=.092+.19*k;
			weight=.55*(1.-smoothstep(.6,1.,t));
		}
	}else if(form==1){
		// A tapered wave travels outward, leaving two splintering spiral wakes.
		float lead=1.-pow(max(.0,1.-t*2.37),2.);
		float along=mix(max(.0,lead-t*1.47-.33),lead,x);
		float a=angle+along*5.8-t*6.;
		vec3 d=normalize(vector);
		vec3 side=normalize(vec3(d.z,.0,-d.x));
		vec3 up=cross(d,side);
		vec3 n=side*cos(a)+up*sin(a);
		float radial=(.075+.257*k)*sin(along*3.14159)*scale_m;
		float w=(.031+.049*k)*scale_m;
		if(band<1.5){
			radial=.0;
			n=band<.5?up:side;
			w=(band<.5?.135:.181)*scale_m;
		}else if(band>6.1){
			along=lead-(1.-x)*min(lead,1.9/max(.1,length(vector)));
			radial=pow(1.-x,.94)*.46*scale_m*min(1.,length(vector)*.167);
			w=.094*scale_m;
		}
		p=vector*along+n*(radial+y*w*thick*(1.24-.65*x));
		weight=(band<1.5?.92:.62)*end*min(1.,length(vector)*.34);
	}else if(form==2){
		// Broken defensive arcs. The passage directly in front stays transparent.
		float u=angle+3.*f+1.55*x;
		float r=scale_m*(1.+.16*sin(t*3.14159));
		float h=.34+.76*k+(.14+.06*k)*sin(u*2.);
		if(band<3.){
			u=roll+2.094*band+2.06*x-1.2*f;
			p=ring(u)*(r*.98+y*.11*thick);
			p.y=.12;
		}else{
			p=ring(u)*r;
			p.y=h+y*thick*(.078+.068*k)+.46*(x-.5);
		}
		weight=(.54+.26*cos(u*1.3))*min(1.,4.*(1.-t));
	}else if(form==3){
		// Splinters at a cut, hit, or reversal. They describe short ballistic arcs.
		float r=(.22+k*.94)*scale_m;
		float v=1.-pow(1.-t,2.);
		float span=(x*.57+.43)*v;
		p=ring(angle)*r*span+vec3(.0,(jitter(band+55.)*2.-.58)*span*scale_m-.87*t*t,.0);
		p+=vec3(sin(angle),.7,-cos(angle))*y*thick*(.025+.047*k)*scale_m;
		weight=(.37+.55*k)*end;
	}else if(form==4){
		// Pointed rings at the duelists' feet rotate in opposite directions.
		float a=angle+x*1.93+f*1.78;
		float r=scale_m*(.96+.079*sin(4.*a));
		p=ring(a)*(r+thick*y*.097);
		p.y=.16;
		weight=.52;
		if(band>4.5){
			a=angle+f*1.78;
			p=ring(a)*(r*.95+y*thick*.065);
			p.y=.13+x*(.29+.57*k);
			weight=.31;
		}
		weight*=min(1.,9.*(1.-t));
	}else if(form==5){
		// Distinct ascending brush marks, one for each stack actually acquired.
		p=vec3(band*.365-(number-1.)*.183+.19*x+thick*y*.095,.08+.73*x,.0);
		p.y+=.12*sin(f*4.+band);
		weight=band<number-.5?min(1.,8.*(1.-t)):0.;
	}else if(form==6){
		// An outward ground pulse with lifting dust edges.
		float phase=angle+x*(1.99+.7*k)+t*.68;
		float r=scale_m*(.16+.84*(1.-pow(1.-t,3.)));
		p=ring(phase)*(r+.054*sin(phase*8.)+(k-.5)*.43+thick*y*.092);
		p.y=.08+k*(.17+.8*sin(t*3.14159))+thick*y*.095;
		weight=(.29+k*.53)*end;
	}else if(form==8){
		// Contact has finite length on the hit frame. Eject toward the
		// incoming edge, then let gravity bend each short streak.
		vec3 up=vec3(0.,1.,0.);
		vec3 tangent=cross(up,vector);
		float lift=sin(angle);
		float drift=cos(angle);
		float metal=step(.5,heat);
		// Two flecks rebound faster along the incident line. Even at
		// a grazing view they can clear a shield without ignoring depth.
		float ricochet=step(band,1.5);
		vec3 shoot=normalize(vector*(.38+.57*jitter(band+23.)+ricochet)+tangent*drift+up*(lift+.29));
		vec3 across=normalize(tangent*lift-up*drift);
		float head=.24+.11*ricochet+t*(1.44-.73*t);
		float tail=max(.0,head-.21-.14*(1.-t)*metal);
		float length_m=mix(.46+.54*k,1.22+.15*k,ricochet)*scale_m;
		float u=mix(tail,head,x);
		p=shoot*(u*length_m);
		float elapsed=age*u/head;
		p.y-=4.905*elapsed*elapsed;
		// Keep the spark readable against the overlapping arm, even at tactical zoom.
		float glint=smoothstep(1.05,1.52,heat);
		p+=across*y*thick*(.024+.021*k-.009*metal+.016*glint)*scale_m;
		p+=vector*.082*glint;
		weight=step(band+.5,number)*(.62+.35*k)*(.58+.42*metal)*(1.-smoothstep(.21,.97,t));
		weight*=1.+.43*glint;
	}else{
		// The held charge streams along the animated arm.
		float a=angle+f*6.4+x*2.87;
		p=mix(wrist,vector,x)+ring(a)*(.13+.035*sin(f*7.)+y*.054*thick);
		p.y+=y*thick*.083+.105*cos(a);
		weight=(.24+.57*k)*min(1.,6.*(1.-t));
	}
	VERTEX=p;
}
void fragment(){
	float y=abs(UV.y*2.-1.);
	float strand=1.-smoothstep(.13,.99,y);
	float fine=pow(max(.0,1.-y),6.);
	float wick=.83+.17*sin(tip*38.+stroke*45.+age*4.);
	float ends=smoothstep(.0,.11,tip)*(1.-smoothstep(.87,1.,tip));
	float power=weight*max(.0,ends)*wick;
	ALBEDO=(ink*(.98+heat*.75)+vec3(.46,.45,.39)*fine*heat)*(1.+max(.0,power-.78)*.43);
	ALPHA=clamp(power*(strand*.81+fine*.78),.0,1.);
}
