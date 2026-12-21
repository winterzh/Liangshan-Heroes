shader_type particles;
render_mode disable_force, disable_velocity;
uniform vec2 forward;
uniform vec2 air;
uniform float phase;
uniform float age;
uniform float heat;
uniform float small;
uniform float fade;

float seed(float x) {
	return fract(sin(x*.73+.34)*36541.43);
}

void process() {
	float id=float(INDEX)+phase*.83;
	float a=seed(id*2.37);
	float b=seed(id*.754);
	float life=.54+1.26*b;
	float t=fract(age/life+seed(id*.31))*life;
	float count=floor(age/life+seed(id*.31));
	float turn=(a+count*.43)*6.283;
	vec2 radial=vec2(cos(turn),sin(turn));
	float mast=(seed(id*.42+count*.11)-.5)*(3.99-1.6*small);
	float drift=(b*b*1.73+.12);
	float speed=2.53+2.74*a+small*1.42;
	vec2 v=air*(.49+1.57*t)+radial*drift;
	vec2 xz=forward*mast+radial*.34+v*t+.19*vec2(sin(id+t*5.7),cos(id-t*3.1));
	float h=.14+t*(speed-1.92*t);
	TRANSFORM[3]=vec4(xz.x,h,xz.y,1.);
	VELOCITY=vec3(v.x,speed-3.84*t,v.y);
	float ember=smoothstep(.0,.076,t)*(1.-smoothstep(.44,1.,t/life))*step(t,age)*fade;
	ember*=mix(.46,1.,heat);
	CUSTOM=vec4(VELOCITY,(.005+.021*pow(seed(id+count*.58),2.))*ember);
	COLOR=vec4(mix(vec3(.79,.031,.0),vec3(6.8,2.12,.138),1.-smoothstep(.1,.77,t/life)),ember);
}
