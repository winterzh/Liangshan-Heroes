shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform vec2 aim=vec2(1.,0.);
uniform float reach=0.;
uniform float radius=1.;
uniform float half_angle=0.;
uniform float inner=0.;
uniform float cross_width=0.;
uniform bool cut_center=false;
uniform float progress=0.;
uniform float elapsed=0.;
uniform bool lock_on=false;
uniform bool dashed=false;
uniform bool friendly=false;
uniform bool bloom=false;
uniform float afterglow=0.;
uniform float friendly_exclusion=0.;
uniform bool lured=false;
uniform int mechanism=0;
varying vec2 delta;
void vertex() {
	delta=VERTEX.xz;
}
uniform bool charge=false;
uniform bool brand=false;

// 用世界尺度画火舌和余晖。最窄的线另按屏幕像素抗锯齿，以免远景边缘跳闪。
float hair(float z, float width, float pixel) {
	return 1. - smoothstep(max(0.,width - pixel*.54), width + pixel*.54, abs(z));
}
float plume(float distance) {
	float p = max(0., 1.-abs(distance));
	return p*p*(2.-p);
}

void fragment(){
	float x=dot(delta,aim)+reach*.5;
	float y=dot(delta,vec2(-aim.y,aim.x));
	float d=length(vec2(x-clamp(x,0.,reach),y));
	float edge=radius-d;
	if (inner>0.) edge=min(edge,d-inner);
	if (half_angle>.0) edge=min(edge,x*sin(half_angle)-abs(y)*cos(half_angle));
	float cross_edge=abs(x-reach*.5)-cross_width;
	float seam=edge;
	if (cross_width>.0 && edge>0.) edge=length(max(vec2(-cross_edge,edge),vec2(0.)));
	float pixel=clamp(length(vec2(dFdx(edge),dFdy(edge))),.011,.135);
	float t=clamp(progress,0.,1.);
	float u=t*t;
	float end_heat=smoothstep(.71,1.,t);
	float wave=0.;
	float glide=0.;
	float stroke=0.;
	float trim=0.;
	float scroll=0.;
	float distance_left=0.;
	float width=radius;
	float taper=1.;
	bool foot=mechanism>0;
	// 光锋与倒数同速。线从长边蓄力，圆从中心扩散，包围阵往安全区收紧。
	if (reach>.001) {
		float flank=abs(y);
		glide=x*1.35+sign(y)*.48;
		wave=sin(x*1.37+sign(y)*2.5-elapsed*3.4);
		distance_left=t*radius-d;
		if (charge) {
			// 只给龙车留一支狭长枪锋和两缕放射的枪缨。火线没有行进方向。
			float local=x-(t*(reach+radius*1.1)-.55*radius);
			distance_left=1.45-local-flank*.60;
			float bevel=clamp((-local+.5)*.36,0.,1.);
			float nib=.52-local;
			float broad=clamp(nib*.44,.0,radius*.31);
			float gate=smoothstep(-2.62,-.46,local)*(1.-smoothstep(.28,.53,local));
			float shaft=smoothstep(-4.55,-.8,local)*(1.-smoothstep(.1,.53,local));
			stroke=gate*hair(flank-broad,.024+.026*bevel,pixel)*.86+hair(flank,.035,pixel)*shaft;
			stroke+=gate*plume(flank/max(.07,broad))*.32;
			float jet=x/4.7-t*1.47;
			trim=smoothstep(.22,.84,fract(jet))*plume((edge-.22-.19*fract(jet))/.15)*.72;
			trim+=smoothstep(.56,.85,flank/radius)*plume((local+.9+flank*1.34)*.49);
		} else if (mechanism==3) {
			distance_left=d-(1.-t)*radius;
			float tooth=abs(fract((x+.345)/.69)-.5);
			stroke=hair(flank-radius*(.88-.5*t)-.46*tooth,.017,pixel)*(1.-smoothstep(.15,.4,tooth))*.62;
		} else if (mechanism==2) {
			float cut=abs(fract((x+.345)/1.38)-.5);
			stroke=hair(cut*1.38,.018,pixel)*smoothstep(.19,.66,t)*.42*plume((y-radius*(1.-2.*t))*.61);
		} else {
			// 铁线被加热，内侧几根拉长的火星斜掠，交点不重复铺亮色。
			float wisp=.28+.16*wave+.06*sin(glide*3.+elapsed*4.5);
			trim=hair(edge-wisp,.014,pixel)*smoothstep(-.26,.92,wave)*.90;
		}
		taper=smoothstep(-.21,.42,min(x,reach-x)+.16);
		if (cross_width>0.) {
			distance_left=max(t*radius-d,t*cross_width-abs(x-reach*.5));
			taper*=smoothstep(-.25,.62,cross_edge);
		}
	} else {
		float a=atan(y,x+.00001);
		glide=a*4.;
		wave=sin(a*7.-elapsed*2.65);
		distance_left=t*radius-d;
		if (inner>0.) {
			width=radius-inner;
			distance_left=t*width-(radius-d);
			float after=sin(6.*a+elapsed*.91+.6*(d-inner));
			trim=hair(d-inner-.27-.27*after,.023,pixel)*smoothstep(.0,.96,after);
			trim+=hair(d-inner-.26-.16*after,.016,pixel)*smoothstep(-.75,-.14,after)*.52;
			stroke=hair(min(abs(x),abs(y)),.032,pixel)*plume((d-inner-.31)/.35);
		} else if (half_angle>.0) {
			// 斩痕沿弧刃逐渐变尖，内侧留下地面细节。
			float side=clamp(a/half_angle,-1.,1.);
			float sharp=1.-side*side;
			float draw=radius-d-.15-.25*sharp;
			trim=hair(draw,.015+.027*sharp,pixel)*sharp;
			stroke=hair(draw-.12-.56*sharp,.02,pixel)*plume((side-.45)*1.86)*.85;
			glide=a*8.;
		} else {
			// 追踪时四瓣游动，锁定后收紧。避免准星在英雄身体中间交叉。
			float turn=lock_on ? -.6*(1.-t)+.35*elapsed : .0;
			float petals=cos(4.*(a+turn));
			float gate=smoothstep(.27,.84,petals);
			float tooth=pow(max(petals,0.),25.);
			float gap=min(.53,radius*.148)*(lock_on?1.57:1.);
			float depth=gap*(.36+.45*petals);
			trim=hair(edge-depth,.016+.038*gate,pixel)*gate*.94;
			stroke=plume((edge-gap*.93)/(gap*.71))*tooth*.95;
			if (lock_on) stroke+=.63*hair(edge-gap*(1.21+.41*petals),.018,pixel)*gate;
		}
	}

	float diff=clamp(length(vec2(dFdx(distance_left),dFdy(distance_left))),.013,.16);
	// 透明过渡只跨边界一个像素，外暗线不算危险区。正交交集共用一份覆盖。
	if (seam<-.25 || (cut_center && cross_edge<=0.)) discard;
	if (cross_width>0. && cross_edge<=0. && seam<0.) discard;
	float screen_edge=smoothstep(-pixel*.5,pixel*.5,seam);
	if (cross_width>0. && cross_edge<=0.) screen_edge=1.;
	float shade=1.-smoothstep(.0,max(.075,1.76*pixel),max(-seam,0.));
	float line_size=clamp(.019+.49*pixel,.022,.083);
	float rim=hair(edge-line_size,line_size,pixel);
	float inner_glow=plume(max(.0,edge)/min(radius*.72,.47+end_heat*.34));
	scroll=sin(glide*2.0-elapsed*2.48)+.38*sin(glide*5.0+elapsed*1.76);
	float embers=plume((edge-.08)/(.23+.05*wave))*smoothstep(.08,1.33,scroll);
	float reservoir=smoothstep(-.12,.15,distance_left);
	float front=hair(distance_left,.012+.34*diff,diff)*smoothstep(.025,.15,t)*(1.-smoothstep(.955,1.,t));
	float tail=plume((distance_left-.10)/clamp(width*.096,.24,1.07))*smoothstep(.0,.18,t);
	float clear=smoothstep(.0,.19,edge);
	float heat=clamp(.51*inner_glow+.22*embers+.12*wave*inner_glow+.22*tail+.19*trim+.04*end_heat,.0,1.);
	vec3 ink=friendly ? vec3(.006,.14,.099) : vec3(.32,.005,.012);
	vec3 stain=friendly ? vec3(.008,.59,.32) : vec3(.79,.020,.009);
	vec3 flame=friendly ? vec3(.032,.9,.389) : vec3(1.66,.115,.009);
	vec3 metal=friendly ? vec3(.47,1.38,.79) : vec3(1.70,.54,.078);
	vec3 ivory=friendly ? vec3(1.,1.65,1.23) : vec3(2.14,1.35,.49);
	if (brand) ink=vec3(.34,.003,.009);
	if (lock_on) metal=vec3(1.62,.32,.05);
	vec3 hot=mix(metal,ivory,clamp(.18*embers+.13*reservoir+.52*end_heat,.0,1.));
	if (lured) hot=mix(hot,vec3(1.96,1.19,.225),.9);
	vec3 paint=mix(ink,stain,.5+.23*reservoir+.18*u);
	paint=mix(paint,flame,heat);
	float spark=clamp(stroke*taper+.54*trim*taper,.0,1.);
	paint=mix(paint,hot,clamp(.92*rim+.44*front*clear+.86*spark,.0,1.));
	float opacity=.26+.096*reservoir+.071*u+.18*heat+.23*tail+.41*inner_glow+.71*rim+.326*front*clear+.49*spark;
	if (inner>0.) opacity*=.71+.29*clamp(rim+spark+front+inner_glow,.0,1.);
	if (friendly) opacity*=.58+.42*clamp(rim+spark+front+inner_glow,.0,1.);
	if (foot) opacity*=.63+.37*clamp(rim+front+spark+inner_glow,.0,1.);
	if (bloom) {
		// 延迟回春的十瓣莲纹从内圈舒展到边缘，保留真实的最外圈和脚下铺地。
		float turn=atan(y,x+.00001)+.09*t;
		float lobe=abs(fract(1.59154943*turn+.5)-.5)*2.;
		float extent=mix(.32,.879,smoothstep(.0,.96,t))*(1.-.52*smoothstep(.0,1.,afterglow));
		float petal=radius*extent*(.998-.53*pow(lobe,1.54));
		float seam_line=hair(d-petal,.022,pixel);
		float vein=hair(d-petal*.94,.014,pixel)*(1.-smoothstep(.0,.47,lobe));
		float sun=plume((d-petal*.68)/(radius*.16))*pow(1.-lobe,2.);
		float print_weight=smoothstep(.01,.36,t)*(.61+.39*end_heat);
		float gold=print_weight*(seam_line*.67+vein*.51+sun*.39);
		vec3 vein_tint=mix(vec3(.094,.65,.40),vec3(1.32,1.05,.44),.35+.65*end_heat);
		paint=mix(paint,vein_tint,gold);
		opacity=opacity*(.44+.56*clamp(rim+.72*front+.2*inner_glow,.0,1.))+.52*gold;
	}
	if (dashed) opacity*=.065+.49*rim;
	ALBEDO=mix(vec3(.051,.008,.005),paint,screen_edge);
	ALPHA=mix(.59*shade,clamp(opacity,.0,.975),screen_edge);
	// 同心的诱炮只在外围显绿。镜头转动改变透明批次排序时，红芯也不会被洗成黄褐色。
	if (bloom) ALPHA*=1.-smoothstep(.0,1.,afterglow);
	if (friendly_exclusion>0.) ALPHA*=smoothstep(.0,pixel*1.8,d-friendly_exclusion);
}
