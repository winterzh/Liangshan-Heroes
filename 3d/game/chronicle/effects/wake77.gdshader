shader_type spatial;
render_mode unshaded,cull_front,depth_draw_never,depth_test_disabled,shadows_disabled,blend_mix;

// World-space volume intersected with scene depth. The far side of the
// stone, terrain, and troops in front of the impact clip the burning gas.
uniform sampler3D eddies : filter_linear,repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform float age=-.13;
uniform float scale_m=1.;
uniform int samples=22;
uniform vec3 center;
varying flat vec3 eye;
varying flat vec3 pivot;
varying flat vec3 span;
varying vec3 pos;

void vertex(){
	eye=CAMERA_POSITION_WORLD;
	pivot=MODEL_MATRIX[3].xyz;
	span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

vec3 flow(vec3 p){
	return textureLod(eddies,p/32.,0.).xyz-.5;
}

// Soot outside, orange folds, white-yellow fire just inside.
vec4 burn(float bulb,float fuel,float peel,float density){
	float front=smoothstep(-.21,.086,fuel);
	float heat=smoothstep(.04,.43,fuel);
	float core=smoothstep(.35,.951,fuel+peel*.17);
	vec3 soot=mix(vec3(.036,.018,.015),vec3(.224,.068,.028),peel);
	vec3 dye=mix(soot,vec3(1.69,.095,.002),heat);
	dye+=vec3(2.64,.728,.025)*core+vec3(1.22,1.13,.34)*core*core;
	return vec4(dye,bulb*front*density*(.4+.6*heat));
}

vec4 trail(vec3 p){
	float h=(p.y+1.04)/7.32;
	float r=length(p.xz);
	if(h<=.045 || h>=1. || r>=2.22)return vec4(.0);
	float t=age*14.51;
	vec3 a=flow(p*1.68-vec3(.0,t,.0));
	vec3 b=flow(p*4.63+a*1.7-vec3(.0,t*1.74,.0));
	float nose=smoothstep(.045,.261,h);
	float envelope=(1.-smoothstep(.76,1.,h))*nose*(1.-smoothstep(1.82,2.22,r));
	vec2 q=p.xz+(a.xz*.97+b.zx*.53)*(h+.33);
	float ridge=length(q);
	vec3 vein=flow(vec3(q.x*6.8,p.y*2.24-t*.84,q.y*6.8)+a*.95);
	float sheath=1.-smoothstep(.073,.39,abs(ridge-.89+h*.33+.22*vein.x));
	float skin=1.-smoothstep(.02,.36,abs(length(p)-1.07));
	float flame=1.025-.89*ridge-h*1.21 + a.y*1.07+b.y*.74+.365*sheath+.37*vein.z+.12*skin-.49*(1.-nose);
	return burn(envelope,flame,.5+b.y,2.26);
}

vec4 eruption(vec3 p){
	float r=length(p.xz);
	float t=age;
	float spread=smoothstep(.0,.316,t);
	float front=.37+4.94*spread;
	float edge=abs(r-front);
	float z=p.y;
	float jet=1.-smoothstep(.019,.278,t);
	float ring=1.-smoothstep(.15,.473,t);
	if(z<=-.68 || z>=5.18 || r>6.12)return vec4(.0);
	// flow() is in [-.5, .5]. Bound the brightest possible gas or dust
	// before reading four 3D samples. The lip needs a penalty < 2.3024,
	// and the central jet < 2.91865 minus its fade. Leave headroom for FP.
	float lip_loss=edge*1.19+abs(z-.38)*.91;
	float jet_loss=.67*r+.46*abs(z-1.14-.64*spread);
	if(lip_loss>2.32 && (t>=.473 || jet_loss>2.94-1.24*(1.-jet)))return vec4(.0);
	if(edge>1.56&&r>2.62+.22*z)return vec4(.0);
	vec3 a=flow(p*1.69-vec3(.0,7.4*t,.0));
	vec3 b=flow(p*3.05+a*2.33-vec3(.0,t*12.2,.0));
	vec2 n=p.xz/max(.147,r);
	float fissure=flow(vec3(n.x*6.,t*3.93,n.y*6.)).x;
	float curl=a.y*1.12+b.z*.91;
	float streak=flow(vec3(p.xz*4.6-a.xz,z*2.13-t*13.)).y;
	float lip=.94-edge*1.19-abs(z-.38)*.91+curl*.96+fissure*.62+.31*streak;
	float envelope=smoothstep(-.68,-.04,z)*(1.-smoothstep(4.45,5.18,z));
	vec4 gas=vec4(.0);
	if(t<.473){
		float spout=clamp(.27+fissure*1.73,0.,1.);
		float burst=1.-r*.67-abs(z-1.14-.64*spread)*.46+curl*.91+.39*streak+.59*spout;
		float fuel=max(burst-1.24*(1.-jet),lip-.34-1.18*(1.-ring));
		gas=burn(envelope,fuel,.5+b.x,1.43*max(jet,ring));
	}
	// Dust spreads ahead of the leading flames, then clears from the middle.
	float smoke=envelope*(1.-smoothstep(.23,.69,t))*smoothstep(.048,.155,t);
	float veil=smoke*smoothstep(.12,.71,lip+.043)*.61;
	float d=gas.w+veil;
	vec3 dirt=mix(vec3(.077,.041,.024),vec3(.64,.32,.098),clamp(a.x+.4,.0,1.));
	return vec4((gas.xyz*gas.w+dirt*veil)/max(.0001,d),d);
}

void fragment(){
	vec3 axis=pos-eye;
	float far_limit=length(axis);
	vec3 ray=axis/max(far_limit,.00001);
	vec3 inv=1./(ray+vec3(.000001));
	vec3 enter=min((pivot-.5*span-eye)*inv,(pivot+.5*span-eye)*inv);
	float start=max(.0,max(enter.x,max(enter.y,enter.z)));
	float depth=textureLod(scene_depth,SCREEN_UV,0.).x;
	if(CLIP_SPACE_FAR<-.5)depth=depth*2.-1.;
	vec4 terrain=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float stop=min(far_limit,length(terrain.xyz)/max(.000001,terrain.w));
	if(stop<=start)discard;
	float stride=(stop-start)/float(samples);
	float seed=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 p=(eye+ray*(start+stride*(.32+.36*seed))-center)/scale_m;
	vec3 delta=ray*stride/scale_m;
	vec3 rgb=vec3(.0);
	float left=1.;
	// Suppress the column in front of the rock even at a steep RTS angle.
	float miss=length(cross(eye-center,ray))/scale_m;
	float wrap=mix(.031,1.,smoothstep(.716,1.005,miss));
	for(int i=0;i<28;i++){
		if(i>=samples)break;
		vec4 vapor=age<0.?trail(p):eruption(p);
		float d=vapor.w*stride/scale_m*(age<.0?wrap:1.);
		float opacity=left*d/(1.+d*(.5+d*.083333));
		rgb+=opacity*vapor.xyz;
		left-=opacity;
		if(left<.024)break;
		p+=delta;
	}
	ALBEDO=rgb/max(.0001,1.-left);
	ALPHA=clamp(1.-left,.0,.984);
}
