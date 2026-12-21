shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never, unshaded;
uniform sampler3D eddies : filter_linear, repeat_enable;
varying float kind;
varying float t;
varying float energy;
varying float bearing;
varying float salt;
void vertex(){
	kind=INSTANCE_CUSTOM.x;
	t=INSTANCE_CUSTOM.y;
	energy=INSTANCE_CUSTOM.z;
	salt=INSTANCE_CUSTOM.w;
	float x=UV.x;
	float y=UV.y;
	float angle=x*6.283185;
	float height=.0;
	float radius=.0;
	if(kind<.5){
		// Lin Chong's guarded stance, forward-biased overlapping ripples.
		angle+=t*1.93;
		radius=.814+.233*(1.-y)+.12*sin(2.*angle+.34*t);
		height=.191+y*.524+.147*cos(angle+.89*t);
	} else if(kind<1.5) {
		// A copper pulse under Liu Tang's stride.
		angle-=t*3.17;
		radius=.691+.213*(1.-y)+.053*sin(3.*angle+1.71*t);
		height=.086+.26*y+.059*cos(2.*angle+t);
	} else if(kind<2.5) {
		// The sweep grows to the exact 38-pixel gameplay radius.
		float u=smoothstep(.012,.374,t);
		angle=3.643-6.283185*u+3.671*(1.-x);
		radius=(.41+1.965*y)*(.31+.69*smoothstep(.02,.196,t));
		height=.794+.331*sin(angle+.66)*y+.213*(1.-y)-u*.166;
	} else if(kind<3.5) {
		angle+=t*1.76;
		radius=.607+.071*cos(angle*3.4+t*2.67);
		height=.077+y*.287+.059*sin(2.*angle+salt);
	} else if(kind<4.5) {
		angle-=t*4.71;
		radius=.399;
		height=1.937+y*.124+.031*cos(angle);
	} else {
		float u=smoothstep(.0,.333,t);
		angle=-1.8+3.66*u-(1.-x)*2.23;
		radius=(.57+1.46*y);
		height=.83+.419*cos(angle)*y+(u-.5)*.41;
	}
	bearing=angle;
	VERTEX=vec3(sin(angle)*radius,height,cos(angle)*radius);
}
void fragment(){
	float x=UV.x;
	float y=UV.y;
	vec2 arc=vec2(cos(bearing),sin(bearing));
	vec3 grain=texture(eddies,vec3(arc*3.6+y,2.44*y-1.778*t+salt)/32.).rgb;
	float density=.0;
	vec3 ink=vec3(0.);
	if(kind==2. || kind==5.) {
		float brush=sin(x*1.57079);
		float thread=.81+.084*sin(x*4.33+.24*t)+.057*(grain.x-.5);
		float streak=1.-smoothstep(.0,.042+fwidth(y),abs(y-thread));
		float foil=smoothstep(.21,.86,y)*(1.-smoothstep(.86,.946,y));
		float fleck=smoothstep(.57,.76,grain.g)*smoothstep(.531,.91,y);
		float edge=1.-smoothstep(.972,1.,y);
		density=(.91*streak+.341*foil+.196*fleck)*brush*brush*(.33+.86*grain.b)*edge;
		density*=1.-smoothstep(.96,1.,x);
		ink=kind==2. ? mix(vec3(.811,.173,.029),vec3(3.67,1.62,.626),streak)
			: mix(vec3(.16,.487,.741),vec3(1.784,3.71,4.17),streak);
	} else {
		float thread=.46+.137*sin(bearing*2.+t)+.127*(grain.b-.5);
		float brush=.56+.42*sin(3.*bearing+t*.52+salt);
		float line=1.-smoothstep(.016,.096+fwidth(y),abs(y-thread));
		float curve=1.-smoothstep(.0,.421,abs(y-thread));
		float glint=smoothstep(.537,.793,grain.x);
		density=(.58*line+.3*curve*curve+.14*glint)*brush*(.41+.97*grain.z);
		density*=smoothstep(.0,.19,y)*(1.-smoothstep(.83,1.,y));
		if(kind<.5){
			ink=mix(vec3(.039,.491,.526),vec3(.779,2.15,2.01),line);
		} else if(kind<1.5) {
			ink=mix(vec3(.962,.113,.017),vec3(2.954,.914,.083),line);
		} else if(kind<3.5) {
			ink=mix(vec3(.174,.291,.641),vec3(.621,1.371,2.061),line);
			density*=smoothstep(.16,.724,grain.g);
		} else {
			ink=vec3(1.74,1.37,.589);
		}
	}
	ALBEDO=ink;
	ALPHA=clamp(density*energy,.0,1.);
}
