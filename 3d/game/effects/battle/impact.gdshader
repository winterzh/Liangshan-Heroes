shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform float clock;
uniform float night;
uniform float wind;
varying vec4 tint;
varying vec2 scroll;
varying float softness;
varying float mist;

float rand(float p){ return fract(sin(p*.8792)*38571.986); }

void vertex(){
	float mode=INSTANCE_CUSTOM.x;
	float t=max(0.,clock-INSTANCE_CUSTOM.y);
	float seed=INSTANCE_CUSTOM.z+UV2.y;
	float power=INSTANCE_CUSTOM.w;
	float order=UV2.x;
	float a=rand(seed*1.863);
	float b=rand(seed*.784);
	float c=rand(seed*4.72);
	float angle=a*6.283185;
	vec3 dir=vec3(cos(angle),0.,sin(angle));
	vec3 origin=MODELVIEW_MATRIX[3].xyz;
	float min_width=max(.004,-origin.z*.00079);
	float radius=.0;
	float length_ratio=1.;
	vec3 p=vec3(0.);
	vec3 vel=vec3(0.);
	vec3 hue=vec3(0.);
	float opacity=1.;
	float size=.0;
	softness=.0;
	mist=.0;
	scroll=vec2(seed*.16,seed+1.31*t);
	if(mode<5.5) {
		bool cool=mode==3. || mode==2.;
		bool ocean=mode==5.;
		float speed=mix(1.04,4.81,b)*pow(power,.61);
		float life=(.113+.268*c)*mix(.74,1.16,b);
		float u=t/life;
		vel=normalize(vec3(dir.x,(c-.28)*1.94,dir.z+.29))*speed;
		if(ocean){
			vel=vec3(dir.x,b*3.16+.57,dir.z)*mix(.812,1.29,power);
			life=.27+.34*c;
			u=t/life;
		}
		p=vel*t;
		p.y-=5.71*t*t;
		vel.y-=11.42*t;
		size=max(min_width,(.005+.014*a)*power);
		length_ratio=2.22+2.94*b;
		opacity=(1.-smoothstep(.19,.99,u))*(.514+.46*b);
		hue=mix(vec3(7.331,3.794,.823),vec3(1.73,.236,.012),smoothstep(.08,.68,u));
		if(cool) {
			hue=mix(vec3(2.64,6.98,8.11),vec3(.156,.681,1.872),smoothstep(.0,.73,u));
		}
		if(mode==4.) hue*=vec3(.97,.341,.193);
		if(ocean) {
			hue=vec3(.64,.781,.811)*(1.-.68*night);
			size*=1.39;
			length_ratio*=.65;
			opacity*=smoothstep(-.07,.11,p.y);
		}
		if(order<.5 && !ocean) {
			// A very brief smaller contact flash, with a distinct colder parry.
			p=vec3(.0);
			size=max(.117*power,min_width*3.74)*(1.+t*3.38);
			length_ratio=1.;
			opacity=(1.-smoothstep(.0,.125,t))*.86;
			softness=1.;
		}
	} else {
		bool fall=mode==7.;
		bool puff=order<4.;
		float pace=fall ? 1.42 : 1.;
		float u=t/((.466+.257*c)*pace);
		if(puff){
			float spread=fall ? .29 : .091;
			p=dir*(spread+(b*.42+.16)*t);
			p.y=t*(.267+.32*c);
			size=(spread+.191+.362*b+.52*u)*power;
			opacity=.194*(1.-smoothstep(.09,.97,u))*smoothstep(.0,.066,t);
			mist=1.;
			softness=1.;
			hue=mix(vec3(.181,.107,.051),vec3(.49,.348,.201),c)*(1.-.74*night);
		} else {
			vel=vec3(dir.x*(.6+b),.42+1.46*c,dir.z)*pace;
			p=vel*t;
			p.y-=5.3*t*t;
			vel.y-=10.6*t;
			size=(.008+.016*b)*power;
			opacity=smoothstep(-.016,.04,p.y)*.71;
			hue=vec3(.124,.081,.036)*(.59+.74*a)*(1.-.67*night);
		}
	}
	vec3 offset=(MODEL_MATRIX*vec4(p,0.)).xyz;
	offset.x+=wind*t*(mist>.5 ?.496:.073);
	vec2 v=(MODELVIEW_MATRIX*vec4(vel,0.)).xy;
	vec2 along=length(v)>.01 ? normalize(v) : vec2(1.,0.);
	vec2 side=vec2(-along.y,along.x);
	vec2 delta=(along*VERTEX.x*length_ratio+side*VERTEX.y)*size;
	if(opacity<.004) delta=vec2(0.);
	VERTEX=vec3(delta,0.);
	origin+=(VIEW_MATRIX*vec4(offset,0.)).xyz;
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(origin,1.));
	tint=vec4(hue,opacity);
}

void fragment(){
	vec2 p=UV*2.-1.;
	float d=dot(p,p);
	float grain=1.;
	if(mist>.5) {
		vec3 swirls=texture(eddies,vec3(p*3.39+scroll,scroll.y)/32.).rgb;
		d+=.611*(swirls.g-.53)+.19*(swirls.b-.51);
		grain=.38+.913*swirls.b;
	}
	float a=1.-smoothstep(.03,.98,d);
	if(softness>.5) a=a*a*a;
	ALBEDO=tint.rgb;
	ALPHA=tint.a*a*grain;
}
