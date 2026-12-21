shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 extent;
varying vec3 dye;
varying vec3 p;
varying float metal;
varying float flare;
float random(float k){
	return fract(sin(k*39.1627+4.11)*338.327);
}
vec3 spin(vec3 p0,vec3 axis,float a){
	float c=cos(a);
	return p0*c+cross(axis,p0)*sin(a)+axis*dot(axis,p0)*(1.-c);
}
void vertex(){
	float t=INSTANCE_CUSTOM.r;
	float kind=INSTANCE_CUSTOM.g;
	float seed=INSTANCE_CUSTOM.b+UV.x*9.731;
	float drop=INSTANCE_CUSTOM.a;
	bool ore=kind>.5 && kind<1.5;
	bool brush=kind>2.5;
	bool light=kind>1.5;
	float a=random(seed),b=random(seed+1.1),c=random(seed+2.2);
	float k=(.748+.329*a)*(light?.719:1.);
	float lift=(.83+1.79*c)*k;
	float ground=(lift+sqrt(lift*lift+19.62*drop))/9.81;
	float after=max(0.,t-ground);
	float flight=min(t,ground);
	float height=lift*flight-4.905*flight*flight;
	if(after>.0){
		height+=max(.0,(9.81*ground-lift)*after*.224-4.905*after*after);
	}
	float decay=1.-smoothstep(.067,.297,after);
	float rate=flight+after*.225;
	vec3 path=vec3((a-.48)*3.174*k*rate,height,-(.17+1.227*b)*k*rate);
	vec3 axis=normalize(vec3(a-.521,b-.437,c-.66)+vec3(.03));
	float turn=t*(21.+13.33*b)+6.28*c;
	float size=(.022+.018*b)*k*decay*(brush?.46:1.);
	vec3 dimensions=ore?vec3(1.,.67,.914):vec3(.54,.22,1.43);
	VERTEX=path+spin(VERTEX*dimensions*size,axis,turn);
	NORMAL=normalize(spin(NORMAL/dimensions,axis,turn));
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	metal=ore && a<.371?1.:0.;
	flare=metal*(1.-smoothstep(.017,.179,t));
	vec3 wood=mix(vec3(.239,.115,.041),vec3(.647,.394,.173),a);
	vec3 stone=mix(vec3(.157,.139,.117),vec3(.393,.312,.219),c);
	dye=ore?mix(stone,vec3(.79,.433,.092),metal):wood;
	if(brush){dye*=vec3(.831,.672,.531);}
}
void fragment(){
	if(texture(sight,p.xz/extent).r<.57){discard;}
	ALBEDO=dye;
	ROUGHNESS=.776-.419*metal;
	METALLIC=metal*.396;
	SPECULAR=.192+.244*metal;
	EMISSION=dye*flare*.92;
}
