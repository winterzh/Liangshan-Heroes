shader_type spatial;
render_mode cull_disabled;

// Shared opaque projectile heads. Local Z follows the actual shot.
// 1 granite, 2 flame, 3 thunder crystal, 4 iron bomb, 5 golden blade.
varying flat vec4 info;
varying flat vec3 tint;
varying vec3 local;

void vertex(){
	info=INSTANCE_CUSTOM;
	tint=COLOR.rgb;
	// Place the poles of the indexed sphere along the direction of flight.
	vec3 p=vec3(VERTEX.x,-VERTEX.z,VERTEX.y);
	vec3 n=vec3(NORMAL.x,-NORMAL.z,NORMAL.y);
	if (info.x<1.5){
		p*=.97+.085*sin(dot(p,vec3(9.3,2.9,5.1)))*cos(p.z*7.4-p.y*3.);
	} else if(info.x<2.5){
		// A blunt flame front and a wick that narrows into the wake.
		p.xy*=.8+.37*p.z;
		p.z-=.39*max(0.,-p.z);
	} else if(info.x<3.5 || info.x>4.5){
		// Two real tapered faces. One longitudinal ridge carries the light.
		float edge=max(.0001,abs(p.x)+abs(p.y));
		p.xy*=(1.-abs(p.z))/edge;
		if(info.x>4.5){
			p.x*=.67;
			p.y*=1.07;
			p.xy*=1.-.43*p.z;
		} else {
			p.x*=1.18;
			p.y*=1.04;
			p.xy*=1.-.16*p.z;
		}
	} else {
		// The shell has a slightly flattened shoulder under a raised metal strap.
		p.xy*=1.+.06*(1.-smoothstep(.07,.27,abs(p.z)));
	}
	VERTEX=p;
	NORMAL=n;
	local=p;
}
void fragment(){
	vec3 view=normalize(VIEW);
	vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
	face*=inversesqrt(max(.000000000001,dot(face,face)));
	if(dot(face,view)<0.)face=-face;
	float grain=sin(local.x*8.4+local.z*2.6)*sin(local.y*10.+local.z*5.7);
	float rim=pow(1.-clamp(dot(normalize(NORMAL),view),0.,1.),2.);
	if(info.x<1.5){
		NORMAL=normalize(mix(NORMAL,face,.65));
		ALBEDO=vec3(.193,.158,.124)*(1.+.34*grain);
		EMISSION=vec3(.069,.057,.037)*rim;
		ROUGHNESS=.9;
	} else if(info.x<2.5){
		float leading=smoothstep(-1.1,.72,local.z+.16*grain);
		vec3 flame=mix(vec3(.82,.05,.006),tint,leading);
		ALBEDO=flame*.39;
		EMISSION=flame*(1.32-.55*rim)+vec3(1.,.72,.145)*leading*leading*(1.-rim);
		ROUGHNESS=.58;
	} else if(info.x<3.5 || info.x>4.5){
		NORMAL=face;
		float lit=clamp(dot(face,normalize(vec3(.52,.68,.62)))*.5+.5,0.,1.);
		float split=local.y-.24*local.x;
		float aa=max(.01,.75*fwidth(split));
		float ridge=1.-smoothstep(.024,.094+aa,abs(split));
		float upper=smoothstep(-aa,aa,split);
		float tip=smoothstep(.41,.94,local.z);
		vec3 root=info.x>4.5 ? vec3(.58,.118,.008) : vec3(.065,.013,.32);
		vec3 line=info.x>4.5 ? vec3(1.,.87,.41) : vec3(.65,.79,1.);
		vec3 facet=mix(root,tint,lit*lit*(.15+.83*upper));
		ALBEDO=facet*.39;
		EMISSION=facet*(.81+.44*lit)+line*(1.22*ridge+.62*tip);
		METALLIC=.38;
		ROUGHNESS=.34;
	} else {
		// Blackened iron around a copper band, with a hot fuse at the rear.
		float z=abs(local.z);
		float aa=max(.018,.68*fwidth(z));
		float strap=1.-smoothstep(.135-aa,.135+aa,z);
		float piping=1.-smoothstep(.033,.033+aa,abs(z-.18));
		float fuse=1.-smoothstep(-.99,-.62,local.z);
		vec3 steel=vec3(.07,.058,.048)*(1.+grain*.24);
		ALBEDO=mix(steel,vec3(.53,.235,.065),strap);
		EMISSION=vec3(.58,.211,.033)*(strap*.33+piping*.8)+tint*(fuse*1.43+rim*.2);
		METALLIC=.66;
		ROUGHNESS=.42;
	}
}
