shader_type particles;
render_mode disable_force,disable_velocity;
uniform vec3 heading=vec3(1.,0.,0.);
uniform float span=20.;
uniform float spread=1.;
uniform float wave=.225;
uniform float radius=.0;
uniform sampler2D relief:filter_linear,repeat_disable;
uniform vec2 limits;
uniform bool splash=false;
float random(float key){
	vec3 q=fract(vec3(key)*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+31.32);
	return fract((q.x+q.y)*q.z);
}
void start(){
	float key=float(INDEX)*7.49+fract(float(RANDOM_SEED)*.0000001)*47.;
	float progress=random(key+.1);
	float spin=random(key+9.1)*6.283185;
	TRANSFORM=mat4(1.);
	TRANSFORM[3].xyz=EMISSION_TRANSFORM[3].xyz;
	CUSTOM=vec4(-wave*progress,spin,.44+.63*random(key+3.2),progress);
	COLOR=vec4(random(key+3.1),random(key+3.8),random(key+5.5),0.);
	vec3 side=vec3(-heading.z,0.,heading.x);
	float left=(COLOR.r*2.-1.)*spread;
	if(radius>.0){
		TRANSFORM[3].xyz+=vec3(cos(spin),0.,sin(spin))*progress*radius;
		side=vec3(cos(spin),0.,sin(spin));
		left=abs(left);
	}else{
		TRANSFORM[3].xyz+=heading*span*progress+side*left*.48;
	}
	vec2 coord=(TRANSFORM[3].xz+.5)/(limits+1.);
	TRANSFORM[3].y=max(0.,textureLod(relief,coord,0.).r)+.16;
	VELOCITY=side*(left*2.92)+vec3(0.,1.42+COLOR.b*3.44,0.);
	if(splash){
		CUSTOM.z*=.74;
		VELOCITY*=vec3(1.69,2.27,1.69);
	}
}
void process(){
	CUSTOM.x+=DELTA;
	float t=CUSTOM.x/CUSTOM.z;
	if(t>=1.){ACTIVE=false;}
	else if(t>=0.){
		TRANSFORM[3].xyz+=VELOCITY*DELTA;
		if(splash){
			VELOCITY.y-=23.*DELTA;
		}else{
			VELOCITY*=exp(-2.68*DELTA);
			VELOCITY.y-=.39*DELTA;
		}
		COLOR.a=smoothstep(0.,.089,t)*(1.-smoothstep(.2,1.,t));
	}
}
