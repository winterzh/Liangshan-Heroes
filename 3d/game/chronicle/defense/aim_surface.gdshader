shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, depth_draw_never, shadows_disabled;

#include "res://chronicle/effects/board_ground.gdshaderinc"

uniform float clock = 0.;
varying vec2 p;
varying flat vec4 data;

void vertex() {
	data=INSTANCE_CUSTOM;
	float kind=floor(data.z);
	float extent=data.x;
	float r=data.y;
	vec2 plane=VERTEX.xz;
	if(kind==0. || kind==17.) {
		plane*=r+VERTEX.y*min(1.13,r*.45);
	} else if(kind==4.) {
		plane*=r+.61;
	} else if(kind==14. || kind==15. || kind==18.) {
		plane*=kind!=15.?vec2(extent+r+.54):vec2(extent+r+.54,extent*.38+1.5*r+.54);
	} else {
		plane*=vec2(extent*.5+r+.54,r+.54);
	}
	p=plane;
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec2 base=(MODEL_MATRIX*vec4(plane.x,0.,plane.y,0.)).xz;
	VERTEX.xz=plane;
	VERTEX.y=floor_at(origin.xz+base,false)+.148-origin.y;
}

// 窄线按屏幕宽度保持清晰。辉光和锋芒由范围的实际尺寸决定。
float hair(float value,float width,float pixel) {
	return 1.-smoothstep(max(0.,width-.58*pixel),width+.58*pixel,abs(value));
}
float tuft(float x) {
	float f=max(1.-abs(x),.0);
	return f*f*(3.-2.*f);
}
float bar(vec2 q,float length_x,float r) {
	return min(r-abs(q.y),min(q.x+r,length_x+r-q.x));
}
float pen(float x,float y,float reach,float w,float pixel) {
	float head=clamp(w*1.41,1.36,min(3.81,max(1.43,reach*.29)));
	float behind=reach+w*.79-x;
	float t=clamp(behind/head,0.,1.);
	float tip=min(w*.58,1.35)*t*(1.-.53*t);
	float path=1.-smoothstep(-head*.5,head*.89,behind-head*.7);
	float point=hair(abs(y)-tip,.023+.026*(1.-t),pixel);
	float core=tuft(y/max(.04,tip))*.89;
	float spark=tuft((behind-.07)/.31)*tuft(y/.125);
	float shaft=hair(y,.016,pixel)*tuft((behind-.23*head)/(2.3*head));
	float flank=hair(abs(y)+behind*.145-head*.27,.021,pixel);
	float curl=flank*tuft((behind-head*.94)/(head*.56));
	return max(.68*shaft,max(spark,max((point+core)*path,curl*.79)))*smoothstep(-.025,.075,behind);
}
// 禅杖的侧裂在末端分叉，裂口与两枚短切痕一起收锋。
float split_mark(vec2 v,float reach,float w,float pixel) {
	float u=clamp((reach+w-v.x)/max(.35,w),.0,2.7);
	float r=max(pixel,w*.06);
	float h=v.y/max(w,.25);
	float stem=abs(h-.31*abs(u-.62)+.12);
	float spur=abs(h+.26*u-.33);
	float fall=1.-smoothstep(.84,2.34,u);
	float crack=hair(stem*w,.022,pixel)*fall;
	float chip=hair(spur*w,.019,pixel)*tuft((u-1.23)/.71);
	float ash=tuft(stem*w/(r*1.46))*fall;
	return (.83*crack+.75*chip+.33*ash)*smoothstep(.04,.27,u);
}
void fragment() {
	float kind=floor(data.z);
	float param=fract(data.z)*2.;
	float tint=floor(data.w);
	float gain=fract(data.w)*2.;
	float len=data.x;
	float r=data.y;
	float x=p.x;
	float y=p.y;
	float d=length(p);
	float q=max(d,.001);
	float px=clamp(length(vec2(dFdx(d),dFdy(d))),.008,.22);
	float w=clamp(px*.69,.013,.126);
	float edge=r-d;
	float weight=1.;
	float stroke=.0;
	float quiet=.0;
	float mist=.0;
	float cover=.0;
	float soft=.0;

	float depth=1.;
	float wing_glow=0.;
	bool area=true;
	bool pin=false;
	bool rim_only=false;
	float key=.0;
	vec3 dye=vec3(.015,.94,.46);
	vec3 hot=vec3(.73,1.68,1.14);
	vec3 base=vec3(.009,.32,.19);
	if (tint==1.) {
		dye=vec3(1.38,.56,.055);hot=vec3(1.98,1.65,.85);base=vec3(.49,.18,.015);
	} else if(tint==2.) {
		dye=vec3(1.52,.10,.025);hot=vec3(2.04,.86,.31);base=vec3(.49,.016,.008);
	} else if(tint==3.) {
		dye=vec3(.98,.84,.48);hot=vec3(1.48,1.21,.66);base=vec3(.15,.082,.043);
	} else if(tint==4.) {
		dye=vec3(.15,.82,1.26);hot=vec3(.88,1.46,1.64);base=vec3(.012,.24,.39);
	} else if(tint==5.) {
		dye=vec3(.15,1.04,.72);hot=vec3(.89,1.67,1.15);base=vec3(.009,.38,.22);
	}

	if (kind==0. || kind==17.) {
		// 只有朝向落点的一小段提亮。圆心始终在当前站位，走近位置另标。
		float pick=len>.001?smoothstep(.954,.999,x/q):.0;
		float sheen=tuft((1.-x/q)*42.);
		weight=kind==17.?.405:.52+.36*pick;
		w*=.76+.24*pick;
		key=weight;
		quiet=pick*.64;
		mist=.24+pick*.54;
		if(len>.001 && x>.0)stroke=tuft(y/.19)*tuft(edge/.108)*sheen;
		rim_only=true;
		area=false;
	} else if(kind==5. || kind==6. || kind==13.) {
		// 对人、走近和雷链各用不同的线型，起点在脚圈外。
		float k=x+len*.5;
		float ends=min(k,len-k);
		edge=y;
		float rhythm=kind==6.?.67:1.19;
		float dash=fract((k-clock*1.53)/rhythm);
		float beads=smoothstep(.08,.46,dash)*(1.-smoothstep(.80,1.,dash));
		float drift=tuft((dash-.76)*6.);
		float gap=kind==13.?.41:.94;
		float ends_fade=smoothstep(gap*.36,gap,ends);
		if (kind==13.) ends_fade=smoothstep(.18,.48,ends);
		if (kind==5.) beads=.49+beads*.51;
		weight=ends_fade*(.46+.52*beads);
		key=weight*.84;
		mist=.28*weight;
		quiet=drift*.96;
		w*=kind==13.?.76:.91;
		stroke=tuft(y/.11)*drift*ends_fade;
		if (kind==6.) weight*=beads;
		area=false;
		rim_only=true;
	} else if(kind==7. || kind==8. || kind==9. || kind==11. || kind==12. || kind==16.) {
		// 点选标记保留中心，短促的命令回执在同一地面收拢。
		float angle=atan(y,x+.00001);
		float v=cos(angle*4.+(kind==9.?param*1.1:.0));
		float lens=smoothstep(.0,.78,v);
		float breakline=1.-smoothstep(.18,.53,v);
		float bead=tuft(min(abs(x),abs(y))/max(.038,min(.14,.25*r)));
		float step_in=clamp(r*.25,.102,.34);
		float gap=tuft((edge+.075)/step_in);
		float tail=tuft((edge+.04)/(.51*step_in));
		float head=tuft((edge-.035)/(.64*step_in));
		float cusp=tuft((min(abs(x),abs(y))+.41*edge)/(.22*step_in+.67*px));
		if (kind==12.) {
			float arcs=smoothstep(.42,.76,abs(x)/q);
			weight=arcs*.87;
			stroke=hair(d-max(.112,.19*r),max(.014,.52*px),px);
			stroke+=bead*head*.61*arcs;
		} else if (kind==7. || kind==11. || kind==16.) {
			stroke=clamp(cusp*tail+bead*gap*.62,.0,1.);
			soft=.47*lens*tuft(edge/.28);
			weight=kind==16.?.46:.38+.61*breakline;
			w*=kind==16.?.73:1.04;
		} else if(kind==9.) {
			float folds=fract((angle*4./6.2831853)+.5+param*.073)-.5;
			float lift=smoothstep(.02,.23,abs(folds));
			float lobe=r*.51*(.34-lift);
			float leaf=hair(edge-lobe,.023+.015*lift,px);
			stroke=leaf*(1.-smoothstep(.205,.38,abs(folds)));
			stroke+=tuft(d/.17);
			weight=.16+.58*lens;
			soft=.41*lens*tuft((edge-.06)/.26);
		} else {
			weight=.26+.53*breakline;
			stroke=hair(d-r*.23,.018,px)+bead*gap*.75;
			weight=.29+.65*breakline;
		}
		mist=kind==12.?.08:.34+bead*.51;
		key=.95*weight;
		area=false;
		pin=true;
	} else if(kind==1.) {
		float a=atan(y,x+.00001);
		float wave=cos(a*4.);
		float petal=smoothstep(.21,.97,wave);
		float chord=sin(a*3.-clock*2.);
		depth=clamp(r*.19,.23,1.17);
		float mark=min(r*.13,.29);
		stroke=petal*hair(edge-mark*(.44+.63*petal),.023,px);
		stroke+=hair(edge-depth*(.49+.35*chord),.013,px)*smoothstep(.09,.92,chord)*.36;
		stroke+=tuft(d/max(.079,px*1.3));
		soft=.20*petal*tuft((edge-mark*.72)/.28);
	} else if(kind==18.) {
		// 四面兽潮求并集。侧沿在核心渐隐，迎面的小角沿实际行进方向内收。
		vec2 route=vec2(max(abs(x),abs(y)),min(abs(x),abs(y)));
		float run=clamp(route.x/max(len,.01),.0,1.);
		float side=r-route.y;
		float front=len+r-route.x;
		edge=min(front,side);
		float band=smoothstep(.24,.86,run);
		// 只让四条掠入的箭镞与短风丝发亮。留白处能看清原招走向和黑雨范围。
		float tail=.5+.5*cos((route.x-len*.66)*1.42+clock*2.35);
		float a=route.x-len*(.636+.024*cos(clock*2.35));
		float nib=a-route.y*1.73;
		float arrow=hair(nib,.038+px*.38,px)*tuft(route.y/(.47*r));
		arrow+=.42*tuft(route.y/max(.10,a*.48))*tuft((a-.39)/1.34)*smoothstep(.0,.21,a);
		float penlight=hair(route.y,.024,px)*tuft((run-.82)/.25);
		float bow=hair(front-.15-.075*route.y,.028,px)*tuft(route.y/(.69*r));
		stroke=clamp(1.18*arrow+.67*penlight+.48*bow,.0,1.);
		weight=(.12+.66*band)*(.73+.27*tail);
		gain*=.27+.73*band;
		soft=tuft(route.y/(.37*r))*.24*tail*band*smoothstep(.0,.35,front);
		area=false;
		key=.43;
		mist=.21;
		cover=.074*tuft(edge/.31);
	} else if(kind==20. || kind==21.) {
		// 孙二娘的冰窗和燕青的双巷。一次绘制，正中不会重叠两层边线。
		float lateral=kind==20.?min(abs(x),abs(y)):abs(y);
		float side=kind==20.?r*param-lateral:lateral-r*param;
		edge=min(edge,side);
		depth=clamp(r*.12,.21,.78);
		float facet=tuft((abs(x)-abs(y))/max(.23,r*.17));
		float fillet=hair(edge-min(.16,.061*r),.017,px);
		float glint=smoothstep(.21,.95,sin(2.2*d-clock*1.7));
		stroke=fillet*(.24+.4*facet+.34*glint);
		if(kind==20.)stroke+=.62*hair(d-.23,.024,px)+.42*tuft(d/.115);
	} else if(kind==19.) {
		// 淡蓝冰棱只落在能封路的地格。伤害区与阻挡格不是同一个轮廓。
		vec2 cell=abs(p);
		edge=min(r-max(cell.x,cell.y),(1.55*r-cell.x-cell.y)*.7071);
		float seam=abs(cell.y*.56+cell.x-.43*r);
		stroke=.79*hair(seam,.026,px)*tuft(d/(.93*r))+.64*hair(cell.x,.021,px)*tuft(d/(.73*r));
		weight=.86;
		depth=.29;
	} else if(kind==4.) {
		float angle=param*3.14159265;
		edge=min(edge,p.x*sin(angle)-abs(p.y)*cos(angle));
		float factor=clamp(atan(y,x+.00001)/max(.02,angle),-1.,1.);
		float arc=1.-factor*factor;
		stroke=hair(r-d-.12-arc*.26,.019+.023*arc,px)*arc;
		depth=.71;
	} else {
		vec2 t=vec2(x+len*.5,y);
		float focus=1.;
		if (kind==14.) {
			// 四向、八向用同一片覆盖求并集，脚下没有八层半透明相叠。
			t=vec2(x,y);
			float primary=bar(p,len,r);
			float opposite=bar(-p,len*param,r);
			vec2 side=abs(p.yx);
			float wing=max(opposite,bar(side,len*param,r));
			vec2 flank_axis=vec2(-p.x,p.y);
			if (p.y!=.0 && abs(p.y)>abs(p.x)) flank_axis=side;
			if (param<.98) {
				vec2 diag=vec2(abs(x)+abs(y),abs(x)-abs(y))*.70710678;
				wing=max(wing,bar(diag,len*param,r));
				if (diag.x>flank_axis.x)flank_axis=diag;
			}
			edge=max(primary,wing);
			focus=mix(.54,1.,smoothstep(-.31,.0,primary));
			if (primary<.0 && wing>-.21) {
				t=flank_axis;
				wing_glow=param<.98?split_mark(t,len*param,r,px):pen(t.x,t.y,len*param,r*.76,px)*.71;
				len*=param;
			}
		} else if(kind==15.) {
			t=vec2(x,y);
			float primary=bar(p,len,r);
			vec2 pair=vec2(x,abs(y));
			vec2 outer=vec2(dot(pair,vec2(.93232735,.36161543)),dot(pair,vec2(-.36161543,.93232735)));
			edge=max(primary,bar(outer,len,r));
			focus=mix(.62,1.,smoothstep(-.24,.0,primary));
			if(primary<.0)t=outer;
		} else if(kind==3.) {
			edge=r-length(vec2(max(.0,abs(x)-len*.5),y));
		} else {
			edge=bar(t,len,r);
		}
		// 方向技只在尽头收成一个锋尖。中段是贴地的轻烟和两道游动的玉光。
		float side=abs(t.y);
		float flow=cos(t.x*.87+sign(y)*.49-clock*2.);
		float drift=tuft((edge-.23-.052*flow)/.13);
		float tail=tuft((t.x-len*.63)/max(.1,.51*len));
		float gate=smoothstep(.0,.21,min(t.x,len-t.x)+.06);
		stroke=drift*max(flow,.0)*.41*gate;
		if(kind!=10.) {
			stroke+=focus<.88 && kind==14.?wing_glow:pen(t.x,t.y,len,r,px);
			float filament=tuft(t.y/max(.025,px))*gate*tail;
			float wave=.5+.5*cos(t.x*.97-clock*3.0);
			stroke+=.42*filament*(.43+.57*wave);
			// 两绺玉光顺着锋线收束，主向强，副向只见浅色余势。
			float stroke_t=clamp(t.x/max(.1,len),.0,1.);
			float stream=r*(1.-stroke_t)*.78;
			float filament2=hair(side-stream,.014,px)*tuft((stroke_t-.77)/.31);
			wing_glow+=filament2*(.35+wave*.34);
			stroke+=filament2*(.27+wave*.22)*(focus<.88 && kind==14. && param<.98?.13:1.);
			soft+=tuft((side-stream)/.13)*.17*tail*wave;
		} else {
			stroke=hair(.5*r-side,.025,px)*gate*.68;
			float seam=abs(fract((t.x-.5*len)/1.25+.5)-.5)*1.25;
			stroke+=hair(seam,.024,px)*tuft(t.y/(.39*r))*gate*.79;
		}
		soft+=.16*tuft((edge-.065)/.23)*tail;
		depth=clamp(r*.46,.15,.67);
		if (focus<.96) {
			dye=mix(dye,vec3(.025,.54,.52),.46);
			hot=mix(hot,vec3(.38,.89,.82),.38);
		}
		gain*=focus+min(.25,wing_glow*.35);
	}
	float pixel=clamp(length(vec2(dFdx(edge),dFdy(edge))),.009,.18);
	if(!rim_only) w=clamp(.007+pixel*(pin?.82:.632),.015,.122);
	float skin=hair(edge,w,pixel);
	float shade=hair(edge,w+max(.017,pixel*.83),pixel);
	float penumbra=tuft(edge/max(.105,3.6*pixel));
	float in_area=smoothstep(-pixel*.45,pixel*.45,edge);
	float inner=tuft(max(.0,edge)/depth)*in_area;
	if(area) {
		key=.74;
		mist=.72;
		cover=.086*in_area+.193*inner;
		if(tint==4. && kind==1.) cover*=.37;
		quiet=.18+.56*inner;
	}
	float peak=clamp(max(stroke,skin*weight),.0,1.);
	float strength=clamp(max(peak,max(cover+soft+.24*mist*penumbra,shade*.55*key)),.0,1.);
	float amount=gain*strength;
	if (amount<.002) discard;
	vec3 pigment=mix(base,dye,clamp(.44+quiet*.53+.43*soft,0.,1.));
	pigment=mix(pigment,vec3(.006,.036,.032),clamp((shade-skin)*key*.84,.0,1.));
	pigment=mix(pigment,dye,clamp(.48*skin+soft+.4*stroke,.0,1.));
	pigment=mix(pigment,hot,clamp(.73*peak+.53*stroke,.0,1.));
	ALBEDO=pigment;
	ALPHA=amount;
}
