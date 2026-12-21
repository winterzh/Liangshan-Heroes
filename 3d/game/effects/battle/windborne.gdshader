shader_type particles;
render_mode disable_force, disable_velocity;
// A short gust of flying brands shows the two actual spread times.
uniform vec3 delta;
uniform float age;
uniform float phase;

float hash(float x){
	return fract(sin(x*1.271+.66)*31413.651);
}

void process(){
	float id=float(INDEX)+phase;
	float a=hash(id);
	float b=hash(id*.188);
	float c=hash(id*3.34);
	float life=.431+.47*a;
	float t=clamp((age-.39*b)/life,0.,1.);
	vec2 axis=normalize(delta.xz+vec2(.001));
	vec3 crosswind=vec3(axis.y,0.,-axis.x);
	float gust=sin(t*3.14159);
	vec3 p=delta*(t*(.77+.35*c));
	p+=crosswind*vec3(gust*(hash(id+4.)-.5)*3.19+(a-.5)*2.03);
	p.y+=gust*(1.88+2.7*(b-.374))+(c-.31)*1.26;
	float power=smoothstep(.0,.153,t)*(1.-smoothstep(.48,1.,t));
	vec3 v=delta*(.43+.44*a)+vec3(0.,(1.-2.*t)*4.27,0.);
	TRANSFORM[3]=vec4(p,1.);
	CUSTOM=vec4(v,.007+.022*c*c);
	COLOR=vec4(mix(vec3(6.14,1.88,.129),vec3(1.63,.061,.01),t),power*(.46+.54*a));
}
