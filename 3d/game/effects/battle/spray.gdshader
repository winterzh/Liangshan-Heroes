shader_type particles;
render_mode disable_force, disable_velocity;
// Analytic droplets are evaluated at the same simulation time after a pause or load.
uniform vec2 forward;
uniform float phase;
uniform float clock;
uniform float motion;
uniform float scale_by;
uniform float night;

float hash(float x){
	return fract(sin(x*.99827+.648)*33433.21);
}

void process(){
	float id=float(INDEX)+phase;
	float t=clock*1.913+hash(id*1.811);
	float seed=id+floor(t)*.198;
	float a=hash(seed*.513);
	float b=hash(seed*1.152);
	float c=hash(seed*1.89);
	t=fract(t)*.523;
	float side=sign(c-.5);
	vec2 across=vec2(forward.y,-forward.x)*side;
	vec2 vel=(across*(.565+2.18*a)-forward*(3.81+.87*b))*motion;
	float up=(.939+1.841*b*b)*motion;
	float bow=.28+.36*a;
	float h=.027+t*(up-5.74*t);
	vec2 p=scale_by*(across*bow+forward*(2.498-1.186*a))+vel*t;
	TRANSFORM[3]=vec4(p.x,h,p.y,1.);
	float power=motion*step(0.,h)*(.59+.41*a);
	CUSTOM=vec4(vel.x,up-11.48*t,vel.y,.008+.026*hash(seed*.33));
	COLOR=vec4(vec3(.435,.613,.732)*(1.-.724*night),power);
}
