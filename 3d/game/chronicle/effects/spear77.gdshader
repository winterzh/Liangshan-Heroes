shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled;

// 与 Strokes 共用同一组 11 根带面。这里的距离直接以米计，枪风不会随射程拉长。
uniform vec3 ink:source_color=vec3(.77,.86,.95);
uniform int form=1;
uniform float age=.0;
uniform float length_s=.36;
uniform float scale_m=1.;
uniform vec3 vector=vec3(.0,.0,1.);
uniform vec3 blade=vec3(.0);
uniform float heat=1.;
uniform float number=1.;
uniform float roll=.0;
varying vec3 dye;
varying float weight;
varying float sheen;

float grain(float n){
	return fract(sin(n*15.3571+7.941)*1395.3);
}

void vertex(){
	float b=UV2.x;
	float x=UV.x;
	float y=UV.y*2.-1.;
	float t=clamp(age/max(.01,length_s),.0,1.);
	float k=grain(b+roll);
	float a=roll+b*2.399963;
	float bow=max(.0,4.*x*(1.-x));
	float reach=max(.01,length(vector));
	float zoom=clamp(distance(MODEL_MATRIX[3].xyz,INV_VIEW_MATRIX[3].xyz)/21.,1.,1.78);
	vec3 d=vector/reach;
	vec3 side=normalize(vec3(d.z,.0,-d.x));
	vec3 up=cross(d,side);
	vec3 p=vec3(.0);
	dye=ink;
	weight=1.;
	sheen=.0;
	if(form==1){
		// Q 的枪锋劈开两股贴刃短风，W 沿反打方向掀起刃风，R 的断缕贴着人的两侧。
		bool rush=heat>1.5;
		float v=clamp((age+(rush?.0:.007))/(rush?.16:(heat>.5?.105:.145)),.0,1.);
		float lead=reach*(1.-(1.-v)*(1.-v));
		float spread=.35+min(1.,age*7.);
		float tail=1.-x;
		float sign_b=mod(b,2.)<.5?-1.:1.;
		float sweep=sign_b*(.16+.26*k);
		float behind=(.12+2.15*k)*tail+.11;
		float w=.061;
		vec3 n=side*sign_b;
		if(b<3.5){
			// 弯曲前缘的内脊与薄刃，前端齐聚而后缘分叉，不画贯通的直线。
			float half_turn=b<1.5?.0:1.18;
			n=side*(sign_b*cos(half_turn))+up*sin(half_turn)*sign_b;
			behind=(b<1.5?1.84:1.08)*tail*(.94+.25*k);
			sweep=(.55*tail+.19*bow)*spread;
			w=b<1.5?.128:.084;
			weight=b<1.5?.83:.57;
			dye=mix(ink,vec3(1.24,1.26,1.19),x*.84);
			sheen=.54;
		}else{
			// 身后留下高低、长短不等的断缕。
			float lag=(.06+.72*k)*max(.0,lead-1.23);
			behind=lag+(.96+2.43*grain(b))*tail;
			float pitch=.78*sin(a);
			n=side*cos(pitch)*sign_b+up*sin(pitch);
			sweep=(.22+.52*k+.13*bow+.36*t)*spread;
			w=.062+.093*k;
			weight=.31+.23*k;
			dye=mix(ink,vec3(.41,.47,.52),k*.62);
			sheen=.29;
		}
		if(rush){
			sweep+=.32;
			behind+=.24;
			p.y=.26*sin(a)+.45*bow-.1;
			weight*=.79;
			dye=mix(ink,vec3(.97,.48,.17),.42*k);
		}
		float along=lead-behind;
		p+=d*max(.0,along)+n*(sweep*scale_m+y*w*bow*zoom*scale_m);
		weight*=smoothstep(.0,.63,along)*(1.-smoothstep(.26,.98,t));
		if(!rush && b>8.5 && length(blade)>.1){
			// 近侧两缕从当帧骨骼枪尖分开，接向去势，收枪时先消失。
			n=(side*.79+up*.61)*sign_b;
			p=blade+d*((1.68+.61*k)*x-.14+age*2.5);
			p+=n*(.17*bow+.19*x+.077*bow*y*zoom);
			weight=.67*(1.-smoothstep(.075,.19,age));
			dye=ink;
			sheen=.56;
		}
	}else if(form==2){
		// 架枪时只在腰侧和脚边显示两段错开的冷钢护势，出枪后立刻收势。
		float flip=mod(b,2.)<.5?-1.:1.;
		float q=(b<3.5?1.8:1.03)*(x-.5)+sin(age*3.)*.14;
		float r=scale_m*(.99+.045*cos(age*6.+b))+.14*y*bow*zoom;
		float shift=.0;
		if(b<1.5){
			q+=.13;
			p.y=.11;
			weight=.87;
			sheen=.74;
		}else if(b<3.5){
			p.y=.17+.56*bow+.34*x;
			shift=.37;
			r*=.91;
			weight=.68;
			sheen=.52;
		}else{
			p.y=.39+.58*k+.2*x;
			shift=sin(a)*.75+cos(3.*age+a)*.23;
			r*=.96;
			weight=.34*k;
			sheen=.29;
		}
		p+=side*flip*cos(q+shift)*r+d*sin(q+shift)*r;
		weight*=1.-smoothstep(max(.0,length_s-.16),length_s,age);
	}else if(form==3){
		// 铁器碰撞的短亮破口。碎星以真实重力下落，最亮三道从迎击侧扇开。
		float flight=.052+age;
		float tilt=(k-.33)*2.5;
		vec3 ray=normalize(d*(.28+.79*k)+side*sin(a)*1.17+up*cos(a)*1.1);
		if(b<2.5){
			tilt=(b-1.)*.96+.39;
			ray=normalize(d*.49+side*(b-1.)+up*tilt);
		}
		float speed=(b<2.5?5.55:3.23+3.66*k)*scale_m;
		float span=flight*speed;
		float h=(b<2.5?.061:.024+.019*k)*bow*zoom;
		vec3 axis=normalize(cross(ray,vec3(.31,.96,.14)));
		p=ray*span*mix(.05+.72*t,1.,x)+axis*(h*y);
		p.y-=6.1*age*age*x;
		weight=(1.-smoothstep(.18,.87,t))*(b<2.5?.95:.74);
		dye=mix(vec3(1.52,1.14,.61),vec3(1.21,.25,.042),clamp(.25*k+.95*t,.0,1.));
		sheen=.72;
		// 满势近身抽枪时的两片残光只跨过这一次实际交手的短距离。
		if(b>8.5 && length(blade)>.12 && length(blade)<2.24){
			float flip=b<9.5?1.:-1.;
			p=blade*(1.-x)+side*bow*flip*(.12+.058*y*zoom);
			p.y+=.13*bow+.041*y*bow*zoom;
			weight=.76*(1.-smoothstep(.057,.19,age));
			dye=ink;
		}
	}else if(form==4){
		// 点将的两把脚标相向指认，金、朱分敌我。枪刃两边断开，脚下始终留空。
		float flip=mod(b,2.)<.5?-1.:1.;
		float lock=smoothstep(.0,.25,age);
		float r=scale_m*(1.+.2*(1.-lock));
		float pulse=.5+.5*cos(age*5.);
		p.y=.126;
		if(b<3.5){
			float q=(b<1.5?.28:2.06)+x*(b<1.5?1.49:.82);
			float rim=(b<1.5?.104:.058)*zoom*bow;
			p+=(d*cos(q)+side*(flip*sin(q)))*(r+y*rim);
			weight=b<1.5?.86:.67;
			sheen=.45;
		}else if(b<5.5){
			p+=d*(r-.36+.68*x)+side*flip*(.38*(1.-x)+y*bow*.118*zoom);
			weight=.94;
			sheen=.76;
		}else if(b<6.5){
			p+=d*(r-.42+.83*x)+side*(y*.092*bow*zoom);
			weight=.86+.14*pulse;
			sheen=.9;
		}else{
			float q=b<8.5?1.91:3.03;
			p+=(d*cos(q)+side*flip*sin(q))*(r-.16+.33*x);
			p+=side*(-flip*cos(q)*.054*y*bow)+d*(sin(q)*.054*y*bow);
			weight=.81;
			sheen=.68;
		}
		dye=ink*(1.12+.27*pulse);
		weight*=1.-smoothstep(max(.0,length_s-.23),length_s,age);
	}else{
		// 枪势一、二层各用一枚完整的双面枪叶。投影朝向相机，远景仍能数清。
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
		float pop=1.+.21*(1.-smoothstep(.0,.12,age));
		float half_w=mix(.064,.189,smoothstep(.07,.23,x))*(1.-max(.0,x-.27)/.73);
		float offset=(b-(number-1.)*.5)*.415;
		p=vec3(offset+half_w*y,.08+.71*x,.0)*zoom*pop;
		p.y+=.11*smoothstep(.0,.23,age);
		weight=b<number-.5?1.-smoothstep(.75,1.,t):.0;
	}
	VERTEX=p;
}

void fragment(){
	float u=UV.x;
	float v=UV.y*2.-1.;
	float edge=abs(v);
	if(form==5){
		vec3 metal=mix(vec3(.17,.31,.38),vec3(.95,1.07,1.11),step(.0,v));
		metal=mix(metal,vec3(1.37,1.12,.61),1.-smoothstep(.06,.19,edge));
		if(u<.19)metal=u<.095?vec3(.49,.046,.019):vec3(1.09,.55,.078);
		ALBEDO=mix(metal,vec3(.029,.018,.009),smoothstep(.69,.8,edge));
		ALPHA=weight*(1.-smoothstep(.91,1.,edge));
	}else{
		float spine=1.-smoothstep(.0,.31,abs(v+.23));
		float thin=1.-smoothstep(.14,.98,edge);
		float ends=smoothstep(.0,.13,u)*(1.-smoothstep(.92,1.,u));
		ALBEDO=dye+vec3(1.1,.98,.73)*sheen*spine;
		ALPHA=clamp(weight*ends*(thin*.94+spine*.48),.0,1.);
	}
}
