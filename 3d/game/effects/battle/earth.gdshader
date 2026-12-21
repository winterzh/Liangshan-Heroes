shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform float radius;
uniform float night;
uniform vec2 center;
uniform float wind;
uniform float air_time;
uniform float period;
uniform float power;
uniform bool lightning;
uniform vec2 feet[4];
varying vec2 wp;
varying vec2 offset;

float wave(vec2 p,float t){
	return sin(p.x*1.72-t*1.35+sin(.98*p.y))*.53+sin(p.x*.83+p.y*2.53-t*1.77)*.29+cos(p.y*.71+p.x*3.6-t*2.31)*.18;
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	offset=wp-center;
	float h=textureLod(terrain,(wp+.5)/121.,.0).r;
	float swell=wave(wp,air_time*1.07+wind*.39)*(.021+wind*.147);
	VERTEX.y=h>.04 ? h+.049 : max(h,swell)+.093;
}

void fragment(){
	float r=length(offset)/radius;
	if(r>1.11) discard;
	float mask=smoothstep(.53,.97,texture(sight,wp/120.).r);
	vec3 swirl=texture(eddies,vec3(wp*.071,period*.034)).rgb;
	float rim=1.-smoothstep(.93,1.019,r+(swirl.b-.5)*.09);
	vec3 hue=vec3(.009,.019,.024);
	float alpha=.0;
	if(lightning){
		float bearing=atan(offset.y,offset.x+.00001);
		float pulse=1.-exp(-period*7.37);
		float shift=pulse+.094*(swirl.x-.5)+.017*cos(bearing*9.7+period*3.1);
		float ring=1.-smoothstep(.002,.024,abs(r-shift));
		float crack=sin(18.*bearing+swirl.y*4.94+19.3*r);
		float fringe=smoothstep(.981,.998,crack)*(1.-smoothstep(.0,.19,abs(r-pulse)));
		float glow=1.-smoothstep(.0,.39,r);
		for (int i=0;i<4;i++) {
			float d=length(offset/radius-feet[i]);
			glow=max(glow,(1.-smoothstep(.0,.194,d))*.81);
		}
		float striation=smoothstep(.24,.72,swirl.r);
		float scattered=ring*(.12+.41*striation)+.36*fringe;
		alpha=max(glow,scattered)*power*rim;
		hue=mix(vec3(.046,.253,.599),vec3(.859,2.31,5.013),glow*power+ring*.227);
	} else {
		vec2 cell=floor(wp*2.312);
		vec3 salt=textureLod(eddies,vec3((cell+.5)/32.,.515625),.0).rgb;
		vec2 q=fract(wp*2.312)-.5+(salt.xy-.5)*.378;
		q.y*=.89+.24*salt.z;
		float t=fract(period*(1.7+.52*salt.r)+salt.z*5.41);
		float edge=abs(length(q)-(.126+.172*salt.y)*t+.034*(swirl.x-.5));
		float ripple=(1.-smoothstep(.0,.033+fwidth(edge)*.36,edge))*(1.-t)*smoothstep(.0,.176,t);
		ripple*=smoothstep(.133,.669,salt.x);
		float runnels=smoothstep(.21,.84,swirl.g+.35*swirl.x-.12);
		float filament=1.-smoothstep(.001,.048,abs(r-.973+.043*(swirl.b-.5)));
		float gloss=(.48*ripple+.17*runnels+.213*filament)*(.62+.56*swirl.r);
		alpha=(.39+.18*swirl.x+.19*ripple)*rim*power;
		hue=mix(hue,vec3(.441,.579,.633),gloss)*(1.-.53*night);
	}
	ALBEDO=hue;
	ALPHA=alpha*mask;
}
