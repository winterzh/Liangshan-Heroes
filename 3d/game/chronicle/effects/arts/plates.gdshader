shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,shadows_disabled,depth_draw_never;

varying flat vec4 pool;
void vertex(){
	pool=INSTANCE_CUSTOM;
	bool broken=pool.z>1.5;
	float phase=broken?pool.z-2.:max(pool.z,.0);
	float on_hit=pool.z<.0?.0:1.;
	float force=on_hit*pow(1.-phase,1.6);
	float loosen=broken?smoothstep(.0,1.,phase):.0;
	VERTEX.xz*=1.+loosen*.31-.083*force*(1.-abs(UV.x-.5)*2.);
	VERTEX.y+=loosen*.11;
}

float line(float x,float w,float aa){
	return 1.-smoothstep(w,w+aa,abs(x));
}

float slat(float x){
	return abs(fract(x+.5)-.5);
}

void fragment(){
	vec2 p=UV*2.-1.;
	float k=pool.x;
	bool split=pool.z>1.5;
	float u=clamp(split?pool.z-2.:pool.z,.0,1.);
	float a=atan(p.y,p.x+.00001);
	float r=length(p*vec2(1.,.87));
	float aa=clamp(max(fwidth(p.x),fwidth(p.y)),.003,.145);
	float edge=r;
	float motif=.0;
	float inscription=.0;
	if(k<.5){
		edge+=.07*cos(3.*a);
		motif=line(slat(4.*r),.065,aa*4.);
	}else if(k<1.5){
		edge+=.13*cos(6.*a);
		motif=line(r-.41-.21*cos(6.*a),.026,aa);
	}else if(k<2.5){
		edge=max(abs(p.x),abs(p.y)*.91)+.11*min(abs(p.x),abs(p.y));
		float square=max(abs(p.x),abs(p.y));
		float border=line(square-.306,.021,.82*aa);
		float gate=line(abs(p.x)-.14,.015,aa)*step(abs(p.y),.185);
		gate=max(gate,line(p.y-.131,.017,aa)*step(abs(p.x),.14));
		gate=max(gate,line(p.y+.042,.017,aa)*step(abs(p.x+.036),.101));
		gate=max(gate,line(abs(p.x-.021)-.047,.012,aa)*step(abs(p.y+.121),.081));
		inscription=max(border,gate);
		motif=line(slat(p.x*3.5),.033,2.3*aa)*smoothstep(.33,.48,square);
	}else if(k<3.5){
		edge+=.26*slat(a*1.91);
		motif=line(slat(a*1.91),.072,2.*aa)*smoothstep(.32,.71,r);
	}else if(k<4.5){
		motif=line(slat((r-u*.49)*3.4),.078,aa*3.4);
	}else if(k<5.5){
		float x=a*1.90986;
		float y=3.4*(r-.65);
		vec2 link=vec2(slat(x),y);
		float oval=length(vec2(max(.0,link.x-.123),link.y));
		float hinge=length(vec2(max(.0,slat(x+.5)-.16),y*1.72));
		motif=max(line(oval-.227,.054,1.75*aa),.76*line(hinge-.175,.061,2.*aa));
	}else if(k<6.5){
		float coal=sin(14.*p.x+3.*p.y+3.*sin(6.*p.y));
		edge+=.095*coal;
		motif=line(p.y-.24*coal,.062,aa*1.5);
	}else if(k<7.5){
		edge+=.084*sin(10.*a+3.*r);
		motif=line(slat(a*1.59155+r*.77),.082,aa*2.2);
	}else if(k<8.5){
		edge=max(abs(p.x),abs(p.y+.15*p.x*p.x));
		motif=line(slat(4.72*atan(p.x,p.y+1.23)),.057,aa*4.);
	}else if(k<9.5){
		edge+=.123*cos(6.*a);
		motif=max(line(slat((p.x+p.y)*3.),.054,aa*3.),line(slat((p.x-p.y)*3.),.054,aa*3.));
	}else if(k<10.5){
		motif=line(slat(a*1.91),.084,aa*2.)*smoothstep(.48,.65,r)+line(r-(.32-u*.24),.027,aa);
	}else if(k<11.5){
		edge=max(abs(p.x),abs(p.y))+.039*cos(p.x*18.);
		motif=line(min(slat(p.x*3.5+floor(p.y*3.)*.5),slat(p.y*3.)),.079,aa*3.5);
	}else if(k<12.5){
		float scale=slat(p.x*3.17+floor(p.y*3.12)*.5);
		motif=line(fract(p.y*3.12)-.19-scale*scale*1.68,.076,aa*3.1);
		edge+=.057*cos(19.*p.x);
	}else if(k<13.5){
		edge=max(abs(p.x),abs(p.y))+.05*sin(16.*p.y+21.*p.x);
		motif=line(slat(4.*p.x+.197*sin(6.*p.y+7.*p.x)),.08,aa*4.);
	}else if(k<14.5){
		edge=r*cos((slat(a*1.27324)-.5)*.785398);
		motif=line(slat(a*1.27324),.067,aa*2.)+line(edge-.51,.032,aa);
	}else{
		edge+=.078*cos(a*2.);
		motif=line(abs(p.y)-.24-.79*p.x*p.x,.084,aa);
	}
	float life=pool.z<.0?.0:1.-smoothstep(.08,1.,u);
	float power=.38+.62*pool.w;
	float outline=line(edge-.77,.014,aa);
	float trim=line(edge-.705,.006,.79*aa);
	float etch=.5+.5*sin(a*15.+.72*sin(r*21.));
	outline+=trim*(.19+.37*etch);
	float crown=1.-smoothstep(.77,.81+aa,edge);
	float rim=.47+.48*smoothstep(.24,.93,abs(p.x));
	float pulse=life*line(r-.97*u,.071,aa+.13);
	float fracture=sin(6.*a+1.9*sin(r*7.43+k)+.37*sin(31.*r));
	float strain=clamp(1.-pool.y,.0,1.);
	float crack=line(fracture,.027,aa*1.12)*strain*life;
	float shard=split?smoothstep(.0,.08,abs(fracture)-.44*u):1.;
	float focus=life*(1.-smoothstep(.02,.44,r));
	float base=crown*(.046+.084*strain+.146*life)+outline*rim*.68;
	float lit=focus*.61+crack*.71+pulse*.62+min(1.,motif)*(.12+.49*life);
	float grain=.52+.17*etch+.25*rim+.06*cos(p.y*83.+3.1*sin(p.x*21.));
	vec3 alloy=COLOR.rgb*(.31+.47*grain+.16*pool.y);
	float light=min(1.,power*lit*crown);
	vec3 spark=mix(alloy,vec3(1.,.926,.72),.27+.55*focus);
	vec3 hue=alloy*(.64+life*.38+outline*.41)+spark*light;
	ALBEDO=mix(hue,vec3(.62,.051,.018),inscription);
	float opacity=split?life:1.;
	ALPHA=shard*opacity*clamp(COLOR.a*base+light*.64+inscription*.73,.0,.82);
}
