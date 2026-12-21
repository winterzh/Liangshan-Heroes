shader_type spatial;
render_mode unshaded, cull_back, blend_mix, shadows_disabled, depth_draw_never;

// 同一个封闭包围盒给出视线的起点。点团在球内，带体在圆柱内。
// 在观察空间转动截面的两个轴，保留首尾的真实位置和厚度。
#include "res://chronicle/effects/arts/shelter.gdshaderinc"

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying flat vec3 eye;
varying flat vec4 brush;
varying flat vec2 seam;
varying vec3 wall;
varying float thickness;

// 从同一批实例读回首尾切线，五段三次 Hermite 插值。两侧采同一个
// 接点宽度，波峰、高光和烟痕在弯道外侧也能相接。
vec3 tangent_dir(vec3 ray, vec3 side, vec3 top, vec2 bias){
	bias/=.44;
	return ray*sqrt(max(.001,1.-dot(bias,bias)))+side*bias.x+top*bias.y;
}

bool fluid(float k, vec2 limits){
	return (k<4.5 || abs(k-6.)<.25) && (limits.x>0. || limits.y>0.);
}

void vertex(){
	vec3 center=MODELVIEW_MATRIX[3].xyz;
	float width=length(MODELVIEW_MATRIX[0].xyz);
	float span=length(MODELVIEW_MATRIX[2].xyz);
	vec3 across=vec3(1.,.0,.0);
	vec3 along=vec3(.0,1.,.0);
	bool bend=fluid(INSTANCE_CUSTOM.x,INSTANCE_CUSTOM.zw);
	wall=VERTEX*2.;
	float local_width=width;
	if(INSTANCE_CUSTOM.x<7.5 || INSTANCE_CUSTOM.x>15.5){
		along=MODELVIEW_MATRIX[2].xyz/span;
		if(bend){
			vec3 ray=MODEL_MATRIX[2].xyz/span;
			vec3 side=normalize(cross(ray,abs(ray.y)>.96?vec3(1.,.0,.0):vec3(.0,1.,.0)));
			vec3 top=cross(ray,side);
			vec3 l=MODEL_MATRIX[0].xyz;
			vec3 r=MODEL_MATRIX[1].xyz;
			float wl=max(.0001,dot(l,side));
			float wr=max(.0001,dot(r,top));
			vec3 start=tangent_dir(ray,side,top,vec2(dot(l,ray),dot(l,top))/wl);
			vec3 finish=tangent_dir(ray,side,top,vec2(dot(r,side),dot(r,ray))/wr);
			float f=VERTEX.z+.5;
			vec3 a=(mat3(VIEW_MATRIX)*start-along);
			vec3 b=(mat3(VIEW_MATRIX)*finish-along);
			vec3 bend_pos=f*(1.-f)*((1.-f)*a-f*b);
			vec3 velocity=along+(1.-f)*(1.-3.*f)*a+f*(3.*f-2.)*b;
			center+=(along*VERTEX.z+bend_pos)*span;
			along=normalize(velocity);
			width=(wl+wr)*.5;
			local_width=mix(wl,wr,f);
			// Fold back and front onto one continuous surface. Otherwise the
			// coincident end caps darken every joint when viewed at a slant.
			VERTEX.y=-.5;
			VERTEX.z=.0;
		}
		across=cross(along,-center);
		if(dot(across,across)<.000001){
			across=cross(along,abs(along.y)<.96?vec3(.0,1.,.0):vec3(1.,.0,.0));
		}
		across=normalize(across);
	}
	vec3 away=cross(along,across);
	// Only the joined part uses a swept section. The unjoined end caps and
	// particles still intersect a finite cylinder or sphere in the fragment.
	thickness=local_width;
	float depth=bend?local_width*.72:local_width;
	MODELVIEW_MATRIX=mat4(vec4(across*local_width,.0),vec4(away*depth,.0),vec4(along*span,.0),vec4(center,1.));
	eye=bend?vec3(width,.0,.0):-2.*vec3(dot(center,across),dot(center,away),dot(center,along))/vec3(width,width,span);
	// 一像素占局部半径的比例，远景放宽细线并滤掉无法分辨的纤维。
	float pixel=4.*max(.01,-center.z)/max(.00001,abs(PROJECTION_MATRIX[1].y)*VIEWPORT_SIZE.y*width);
	brush=vec4(INSTANCE_CUSTOM.xy,span/width,clamp(pixel,.001,1.));
	seam=INSTANCE_CUSTOM.zw;
	// 墨风点团没有接缝。让不同位置的气流取不同一段纹理，移动时平滑地穿过，
	// 不用实例序号作种子，以免别的粒子退场时还在场的烟突然改形。
	if(abs(INSTANCE_CUSTOM.x-12.)<.5){
		vec3 anchor=MODEL_MATRIX[3].xyz;
		seam=vec2(dot(anchor,vec3(.19,.07,.13)),dot(anchor,vec3(-.11,.09,.21)));
	}
}

vec4 flow(vec2 at,float lod){
	return textureLod(grain,(at+.5)*(1./64.),lod)-.5;
}

vec2 roll(vec2 p,float theta){
	float c=cos(theta);
	float s=sin(theta);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}

float ridge(float d,float radius,float blur){
	return 1.-smoothstep(max(.0,radius-blur),radius+blur,abs(d));
}

// 同帧、同介质、首尾重合的相邻笔触共享沿程坐标，接点处不重复收尖。
float course(float x,float single_span){
	if(seam.x+seam.y>.0)return seam.x+x*min(brush.z,48.);
	return single_span;
}

float taper(float x,float head,float tail){
	float a=seam.x>.0?1.:smoothstep(.0,head,x);
	float b=seam.y>.0?1.:1.-smoothstep(tail,1.,x);
	return a*b;
}

// 刃口上有一条跟着相位走的反光。点状碰撞时折成细长交叉的钢花。
vec4 steel(vec2 p,vec3 dye,float t,float aa,bool cloud){
	if(cloud){
		vec2 q=abs(roll(p,.34+.74*t));
		float r=length(q);
		float flare=ridge(q.y,.021+.151*(1.-r)*(1.-r),.034+aa);
		float prong=ridge(q.x,.032,.03+aa)*ridge(q.y,.44,.25);
		float spark=ridge(r,.064,.16);
		float flash=max(flare,prong)*(1.-r*.79);
		vec3 col=dye*(.63+flash*1.82)+vec3(1.74,1.58,1.33)*(spark+.26*flash);
		return vec4(col,max(flash,.61*ridge(r,.087,.5)));
	}
	float x=.5+.5*p.y;
	float run=course(x,x*6.)/6.;
	bool chain=seam.x+seam.y>.0;
	float arch=chain?taper(x,.24,.79):4.*x*(1.-x);
	float sweep=arch*(.11+.13*sin(4.*run-5.*t));
	float blade=p.x-sweep;
	float swell=.18+.55*arch;
	float bevel=ridge(blade+.12*arch,.068+.054*arch,.051+aa);
	float shoulder=ridge(blade-.19*arch,swell*.49,.14+aa);
	float wire=ridge(blade-.48*arch,.024,.02+aa*.41);
	float shine=run-(1.36*t-.18)-.11*blade;
	float glint=ridge(chain?fract(shine+.5)-.5:shine,.079,.152);
	vec3 blue=mix(dye*.22,dye*1.43,smoothstep(-.19,.49,blade));
	vec3 edge=dye*1.47+vec3(.75,.81,.86)*(.76+1.86*glint);
	vec3 col=mix(blue,edge,bevel)+.41*dye*wire;
	return vec4(col,taper(x,.145,.929)*max(bevel,.77*shoulder+wire*.31+glint*.13));
}

// 尘团的迎光面与背面分别取样。沉积在下半部的粗砂比上方的浮尘密。
vec4 silt(vec2 p,vec3 dye,float t,float lod,float thick,bool cloud){
	float x=.5+.5*p.y;
	float h=seam.x+seam.y>.0?.5:x;
	float f=cloud?1.:clamp(.25*brush.z,1.,4.);
	vec2 q=vec2(p.x*1.72,course(x,p.y*f*2.)*.84);
	q-=vec2(.88*h,2.7)*t;
	vec2 layer=vec2(.58,-.31)*thick;
	vec4 billow=flow(q+.21+layer,.0);
	vec4 curl=flow((q-layer)*2.53+billow.yz*1.74+t*vec2(1.31,-.47),lod);
	vec4 grit=flow(q*6.34+.81*curl.xz+vec2(.0,3.1*t),lod+1.);
	float rim=cloud?length(p+vec2(.19*p.y*p.y,.056)):abs(p.x-.17*(1.-h));
	float density=.74-rim+.51*billow.x+.34*curl.z+.17*grit.w;
	float veil=smoothstep(-.29,.54,density);
	float clump=smoothstep(.02,.43,density+.28*curl.y);
	float sun=clamp(.52+.54*(h-.5)-.19*p.x+.66*billow.y+.46*curl.w,.0,1.);
	vec3 earthy=mix(dye*.21+vec3(.022,.015,.013),dye*1.14+vec3(.18,.136,.082),sun);
	earthy*=.73+.28*thick+.31*grit.y;
	float weight=veil*(.42+.39*clump)*(.92+.16*(1.-h));
	if(!cloud)weight*=taper(x,.15,.71);
	return vec4(earthy,weight);
}

// 水片的弧唇在波谷上方翻折，泡沫只在局部破裂；点团另有水珠高光。
vec4 surf(vec2 p,vec3 dye,float t,float aa,float lod,bool cloud){
	float x=.5+.5*p.y;
	float run=cloud?2.74:clamp(.81*brush.z,2.,11.);
	vec2 q=vec2(p.x*1.61,course(x,p.y*run)-t*4.83);
	vec4 wave=flow(q+vec2(2.3,12.8),.0);
	vec4 eddy=flow(q*2.31+wave.zw*1.54+vec2(-2.39*t,.0),lod);
	float base=cloud?length(p):abs(p.x+.19*wave.z);
	float crest=base-.63-.29*wave.x-.21*eddy.x;
	float lip=ridge(crest,.078,.069+aa);
	float sheet=1.-smoothstep(-.17,.13,crest);
	float wake=ridge(crest+.29+.11*wave.w,.038,.082+aa);
	// 两排错开的泡孔被流场拉松，留下不连续的白边。
	vec2 cell=q*vec2(4.7,3.2)+wave.xw+eddy.zy*.76;
	cell.x+=.5*mod(floor(cell.y),2.);
	float pore=length(fract(cell)-.5);
	float foam=ridge(pore-.31,.078,.071+aa)*smoothstep(-.26,.13,eddy.z+.2*wave.y);
	foam*=ridge(crest-.013,.115,.21)*(1.-smoothstep(.04,.24,lod));
	float gleam=cloud?ridge(length(p-vec2(-.28,.27)+.16*wave.xz),.087,.115):wake*.53;
	// Broken spindrift, with a dark trough immediately under the lit crest.
	// Keep quiet areas between crests even when several wakes overlap.
	float brine=.18+.82*smoothstep(-.22,.28,wave.x+.73*eddy.w+.34*wave.w);
	float shine=clamp(lip*brine+foam*.94+gleam*.58,.0,1.);
	vec3 sea=mix(dye*vec3(.09,.19,.25),dye*.76+vec3(.01,.119,.142),clamp(.41+.85*wave.y+.48*wake,.0,1.));
	sea*=1.-.31*ridge(crest+.115,.049,.092+aa);
	vec3 col=mix(sea,vec3(.91,1.28,1.36)+dye*.34,shine);
	float opacity=sheet*(.37+.19*wake)+(.17+.28*brine)*lip+.49*shine;
	if(!cloud)opacity*=taper(x,.084,.86);
	return vec4(col,opacity);
}

// 上卷的焰舌在根部相合，外层炭黑向上撕开，内层露出两股热焰。
vec4 blaze(vec2 p,vec3 dye,float t,float lod,bool cloud){
	float x=.5+.5*p.y;
	float f=cloud?2.03:clamp(.61*brush.z,1.83,13.32);
	float run=course(x,p.y*f);
	float h=seam.x+seam.y>.0?.49+.24*sin(run-5.61*t):x;
	// Interleaved tongues stretch faster than their charcoal root. The
	// narrow secondary curl opens holes rather than filling a solid stripe.
	vec2 plume=vec2(p.x*2.64,run-5.18*t);
	vec4 n=flow(plume+vec2(.29*sin(t*4.41+run),.71),.0);
	vec4 split=flow(plume*vec2(2.86,1.73)+1.72*n.zw+vec2(.39*t,-1.72*t),lod*.73);
	vec4 curl=flow(plume*vec2(5.1,2.7)+split.zy+2.3*n.xy-vec2(.0,2.07*t),lod);
	float waver=p.x+(.24+.82*h)*(n.z+.41*split.x)+h*h*.19*sin(13.*t-8.*h);
	float fold=abs(abs(waver-.27*n.y)-(.37-.21*h));
	float tongue=ridge(fold,.048,.129);
	float gap=smoothstep(.035,.36,n.w+.64*split.z+.37*curl.x);
	float hollow=ridge(waver+.28*n.y,.064,.157)*smoothstep(.09,.48,h)*gap;
	float fuel=.77-abs(waver)-.67*h+.51*n.x+.26*split.y+.13*curl.y+.19*tongue-.45*hollow;
	fuel-=.49*(1.-smoothstep(.0,cloud?.32:.14,h));
	float flame=smoothstep(-.145,.12,fuel);
	float heat=smoothstep(.014,.435,fuel+.092*split.w);
	float core=smoothstep(.36,.78,fuel+.095*curl.z+.13*tongue);
	float natural=smoothstep(-.02,.43,dye.r-dye.b);
	vec3 coals=mix(dye*.24,dye*vec3(.41,.069,.026)+vec3(.054,.006,.002),natural);
	vec3 fire=mix(dye*1.58,dye*vec3(1.23,.55,.17)+vec3(.52,.058,.006),natural);
	vec3 col=mix(coals,fire,heat);
	col+=core*mix(dye*.72+vec3(.36,.45,.67),vec3(1.94,.82,.135),natural);
	col+=tongue*heat*mix(dye*.31,vec3(.53,.21,.024),natural);
	float body=flame*(.63+.28*heat-.18*gap);
	return vec4(col,taper(x,.12,.76)*body);
}

// 风把浓墨压进弯折的烟腹，靠外一层沿切线撕开。深浅两层错开取样，
// 薄处透出底色，翻上来的细缕只在受光段显亮，避免每团都有完整的涡心和闭环。
vec4 ink_cloud(vec2 p,vec3 dye,float t,float aa,float lod,float thick){
	vec2 drift=seam+vec2(.63,-1.19)*t;
	vec4 tide=flow(p*vec2(1.61,1.37)+drift+vec2(.39,-.22)*thick,.0);
	vec2 air=p+.39*tide.zw;
	float r=length(air);
	float shear=(1.-min(r,1.))*(1.54+1.18*tide.x);
	vec2 q=roll(air,shear+.67*seam.y-1.83*t);
	vec2 path=q*vec2(1.88,3.97)+vec2(.0,1.08*q.x*q.x);
	vec4 fold=flow(path+drift+.92*tide.xy-vec2(.29,.54)*thick,lod*.62);
	vec4 wisp=flow(path*vec2(2.64,2.19)+1.41*fold.xz+seam+vec2(1.61,-2.74)*t,lod+.31);
	float rim=smoothstep(-.19,.32,.77-r+.42*tide.y+.29*fold.x+.13*wisp.z);
	float distance_to_fold=q.y+.39*q.x*q.x+.27*tide.w+.21*fold.z+.097*wisp.y;
	float belly=ridge(distance_to_fold,.23+.21*tide.x,.31+aa);
	float lip=ridge(distance_to_fold-.24-.16*fold.x,.048,.11+aa);
	float gaps=smoothstep(-.29,.24,.75*tide.y+.49*fold.w+.31*wisp.z);
	float sun=clamp(.44+.37*p.y-.18*p.x+.53*fold.y+.37*wisp.w,.0,1.);
	float crest=lip*(.31+.69*gaps)*(.41+.59*sun);
	vec3 deep=dye*.18+vec3(.007,.011,.021);
	vec3 mist=dye*(.78+.42*thick)+vec3(.041,.055,.071);
	vec3 col=mix(deep,mist,sun)+crest*(dye*.61+vec3(.097,.113,.137));
	float coverage=rim*((.24+.59*belly)*(.46+.54*gaps)+.37*crest);
	return vec4(col,coverage);
}

// 长条仍沿笔锋留飞白，接缝两端沿用同一条纹理。
vec4 wash(vec2 q,vec3 dye,float t,float aa,float lod){
	float x=.5+.5*q.y;
	float run=course(x,x*5.5)/5.5;
	bool chain=seam.x+seam.y>.0;
	float h=chain?.5:x;
	float bow=chain?taper(x,.27,.71):4.*x*(1.-x);
	float sweep=.28*bow*sin(5.62*run-3.31*t);
	float width=.08+.51*bow*(1.36-h);
	float d=q.x-sweep;
	vec2 uv=vec2(d*8.3,run*2.74-1.69*t);
	vec4 wet=flow(uv,lod*.55);
	vec4 bristle=flow(uv*vec2(2.36,1.91)+wet.rg*.57,lod+1.);
	float mark=abs(d)-width+.19*wet.y+.12*bristle.x;
	float body=1.-smoothstep(-.11,.063+aa,mark);
	float gap=smoothstep(.14,.41,wet.x+.34*bristle.x)*smoothstep(.26,.76,h);
	float silk=ridge(d-width-.13-.097*wet.z,.022,.046+aa*.61);
	float edge=ridge(d+width*.61-.081*wet.y,.058,.083+aa);
	float tip=taper(x,.19,.76);
	vec3 ink=vec3(.009,.016,.024)+dye*(.16+.32*h+.14*bristle.y);
	vec3 col=mix(ink,dye*1.47+vec3(.073,.091,.088),max(edge,.84*silk));
	return vec4(col,tip*(body*(.87-.76*gap)+silk*.54));
}

// 以折线插值保持尖折，主放电的两端固定在命中点。旁支在中段脱离并熄灭。
vec4 lightning(vec2 p,vec3 dye,float t,float aa,bool cloud){
	float d;
	float twig;
	float spark;
	if(cloud){
		vec2 q=roll(p,.49-.54*t);
		float r=length(q);
		float spread=smoothstep(.0,.43,r);
		vec4 knots=flow(vec2(7.*q.y,9.7*t),.0);
		vec4 fork=flow(vec2(8.3*q.x,6.7*t+24.),.0);
		d=abs(q.x-spread*(.61*knots.y+.16*knots.x));
		twig=min(abs(q.y+.61*q.x-spread*.57*fork.y),abs(q.y-.41*q.x+spread*.39*fork.z));
		twig+=.23*smoothstep(.47,.81,r);
		spark=ridge(r,.087,.22);
	}else{
		float x=.5+.5*p.y;
		float n=course(x,x*clamp(brush.z*.91,4.,17.));
		vec4 knots=flow(vec2(n,8.41*t),.0);
		vec4 fork=flow(vec2(n*2.67,11.7*t+9.),.0);
		float spread=taper(x,.133,.89);
		float arc=(.84*knots.r+.38*fork.b)*spread;
		float branch=smoothstep(.22,.71,x);
		float split=branch*(.71+.47*fork.x);
		d=abs(p.x-arc);
		twig=abs(p.x-arc+split)+.21*smoothstep(.6,.87,x);
		spark=ridge(x-t,.045,.137);
	}
	float core=ridge(d,.068,.053+aa);
	float forked=ridge(twig,.026,.044+aa*.49);
	float haze=ridge(min(d,twig+.17),.104,.47+aa);
	float charge=max(core,.67*forked);
	vec3 col=dye*(1.19+.81*haze)+vec3(1.43,1.64,1.71)*(charge+spark*.36);
	return vec4(col,max(charge,.38*haze)+spark*.16*haze);
}

// 缎面的经纬不随高光滑动。两端收回中轴，连续短节也能搭成一整根飘带。
vec4 satin(vec2 p,vec3 dye,float t,float aa,bool cloud){
	float x=.5+.5*p.y;
	float fold;
	float v;
	float clasp=.0;
	if(cloud){
		vec2 q=roll(p,.43+.74*t);
		float turn=sin(6.28*t+.59);
		float loop=length(vec2(abs(q.x)-.37,q.y*1.28-.33*q.x*turn));
		v=(loop-.31)*6.31;
		fold=sin(9.*q.x+2.*q.y-6.28*t);
		clasp=ridge(length(q*vec2(1.28,.86)),.145,.045+aa);
	}else{
		float arch=4.*x*(1.-x);
		bool chain=seam.x+seam.y>.0;
		// 连段缎纹在共同端点处的横向偏移和切向变化均回零。
		if (chain) arch*=arch;
		x=course(x,x*6.5)/6.5;
		float theta=6.283185*(x-t);
		float twist=chain?.82:smoothstep(1.2,6.8,brush.z);
		fold=cos(theta)*(.39+.61*twist);
		float offset=.24*arch*sin(theta)*twist;
		float half_span=.61+.19*fold*(chain?1.:arch);
		v=(p.x-offset)/half_span;
	}
	float shade=clamp(.5+.41*fold-.29*v,.0,1.);
	float broad=ridge(v-.44*fold,.14,.35);
	float glint=ridge(v+.31*fold-.14,.056,.13+aa);
	float hem=ridge(abs(v)-.811,.052,.032+aa*.65);
	float fade=1.-smoothstep(.021,.113,brush.w);
	float weave=.058*sin(103.*v)*sin(251.*x);
	vec3 body=dye*(.31+shade*.79+.41*broad+weave*fade);
	body+=(dye*.64+vec3(.24,.17,.13))*glint;
	vec3 gold=mix(vec3(.31,.117,.021),vec3(1.85,1.21,.42),shade);
	vec3 col=mix(body,gold,max(hem*.87,clasp));
	float coverage=ridge(v,.95,.087+aa);
	return vec4(col,max(.94*coverage,clasp));
}

// 霜花用六个镜像扇区生长斜枝。长带的冰片共用脊线，切面各自接光。
vec4 frost(vec2 p,vec3 dye,float t,float aa,bool cloud){
	vec2 q=abs(roll(p,cloud?.13+.32*t:.0));
	float axis;
	float side;
	float count;
	float crystal;
	float frost_run=course(.5+.5*p.y,(.5+.5*p.y)*clamp(brush.z*.58,2.,16.));
	vec4 slush=flow(vec2(p.x*3.6,frost_run*1.46)+vec2(2.7,-t*.74),.0);
	if(cloud){
		vec2 ray=vec2(.5,.8660254);
		axis=max(q.x,dot(q,ray));
		side=q.y>.57735*q.x?abs(dot(q,vec2(-.8660254,.5))):q.y;
		count=3.76;
		crystal=.37*(1.-smoothstep(.63,.98,axis));
	}else{
		axis=.5+.5*p.y;
		side=abs(p.x+slush.x*.097);
		count=clamp(brush.z*.52,3.2,13.);
		crystal=.38+.16*sin(course(axis,4.61*axis)+.39)+.22*slush.z;
	}
	float cell=course(axis,axis*count)-2.294*side+.14;
	float plane=fract(cell);
	float edge=abs(plane-.5);
	float spine=ridge(side,cloud?.039:.091,.057+aa);
	float barbs=ridge(edge,.073,.044+aa)*ridge(side,crystal,.13+aa);
	float shard=1.-smoothstep(.0,.113+aa,side-crystal*(1.-1.5*edge));
	float glint=ridge(plane-.63+.24*sin(7.9*t+floor(cell)*2.1),.047,.073+aa);
	float cut=smoothstep(.46,.54,plane);
	vec3 deep=dye*vec3(.31,.46,.68)+vec3(.01,.032,.079);
	vec3 high=dye*.89+vec3(.12,.27,.38);
	vec3 col=mix(deep,high,clamp(.72*cut+.36*glint,.0,1.));
	float pits=smoothstep(-.41,.23,slush.w+.26*slush.x);
	col+=vec3(.61,.91,1.08)*max(.49*spine,barbs*.73)+.58*glint*shard;
	float form=max(spine*(.54+.36*pits),max(barbs,.56*shard*pits));
	float end_fade=cloud?1.-smoothstep(.77,1.,axis):taper(axis,.081,.86);
	return vec4(col,form*end_fade);
}

// 真实的两端封口，圆截面从头到尾保持等宽。近处看见反向拧合的麻股，
// 远处把不足像素的绞纹积分为暖亮的麻芯，湿结仍反出一缕天光。
vec4 hemp(vec2 p,vec3 dye,float t,float aa){
	float u=.5+.5*p.y;
	float radius=abs(p.x);
	float pitch=clamp(.54*brush.z,1.,14.);
	float spin=u*pitch+.28*p.x;
	float detail=1.-smoothstep(.18,.8,brush.w);
	float groove=sin(TAU*spin)*detail;
	float crest=sqrt(max(.0,1.-radius*radius));
	float twist=.62+.31*crest+.19*groove;
	float light=ridge(p.x+.32+.08*groove,.115,.15+aa);
	float filament=.5+.5*cos(TAU*(2.*spin-.12*p.x));
	float flash=.23+.66*pow(.5+.5*cos(6.283185*(u*.68-t)),4.);
	float cuff=(1.-smoothstep(.1,.91,min(u,1.-u)*brush.z))*.86;
	vec3 cord=dye*(twist+.21*cuff);
	cord+=vec3(.24,.143,.062)*(.32+.68*crest)*(.86+.14*groove);
	cord+=light*vec3(.56,.67,.68)*flash*mix(.71,filament,detail);
	float profile=.69+cuff*.17+.02*groove;
	return vec4(cord,ridge(radius,profile,.10+aa*.65));
}

void fragment(){
	bool cloud=brush.x>7.5 && brush.x<15.5;
	float mode=brush.x-(cloud?8.:.0);
	// 地形、兵器、人物截断弦长。仅使用一次深度读取，薄片也有柔和的交界。
	float z=textureLod(scene_depth,SCREEN_UV,.0).r;
	if(CLIP_SPACE_FAR<-.5)z=z*2.-1.;
	vec4 scene_point=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float scene=-scene_point.z/max(.000001,scene_point.w);
	float height;
	float thick;
	float contact;
	vec2 p;
	if(fluid(brush.x,seam)){
		height=max(.0,1.-wall.x*wall.x);
		thick=sqrt(height);
		contact=smoothstep(.0,max(.015,.61*thickness),scene+VERTEX.z);
		p=wall.xz;
	}else{
		vec3 dir=wall-eye;
		float reach=length(dir);
		dir/=max(.00001,reach);
		// 由近表面开始求球或柱的交弦。局部坐标在 [-1,1] 内，细小笔触
		// 即使离镜头很远，也不必相减两项几乎相等的世界距离平方。
		vec3 radial=cloud?wall:vec3(wall.xy,.0);
		vec3 slope=cloud?dir:vec3(dir.xy,.0);
		float inv=1./max(.0000001,dot(slope,slope));
		float mid=-dot(radial,slope)*inv;
		vec3 foot=radial+mid*slope;
		height=1.-dot(foot,foot);
		if(height<=.0)discard;
		float chord=sqrt(height*inv);
		float start=max(.0,mid-chord);
		float stop=mid+chord;
		if(!cloud){
			float cap=(dir.z<.0?-1.:1.)/max(.0000001,abs(dir.z));
			float a=(-1.-wall.z)*cap;
			float b=(1.-wall.z)*cap;
			start=max(start,min(a,b));
			stop=min(stop,max(a,b));
		}
		if(stop<=start)discard;
		float clipped=min(stop,(scene/max(.00001,-VERTEX.z)-1.)*reach);
		if(clipped<=start)discard;
		thick=clamp((stop-start)*.5,.0,1.);
		contact=smoothstep(.0,.91,(clipped-start)/max(.00001,stop-start));
		vec3 at=wall+dir*(.5*(start+stop));
		p=clamp(at.xz,vec2(-1.),vec2(1.));
	}
	float t=brush.y;
	float aa=min(.28,brush.w*.53);
	float lod=max(.0,log2(max(.01,brush.w*7.)));
	vec3 dye=COLOR.rgb;
	vec4 paint;
	if(mode<.5)paint=steel(p,dye,t,aa,cloud);
	else if(mode<1.5)paint=silt(p,dye,t,lod,thick,cloud);
	else if(mode<2.5)paint=surf(p,dye,t,aa,lod,cloud);
	else if(mode<3.5)paint=blaze(p,dye,t,lod,cloud);
	else if(mode<4.5){
		if(cloud)paint=ink_cloud(p,dye,t,aa,lod,thick);
		else paint=wash(p,dye,t,aa,lod);
	}
	else if(mode<5.5)paint=lightning(p,dye,t,aa,cloud);
	else if(mode<6.5)paint=satin(p,dye,t,aa,cloud);
	else if(mode<7.5)paint=frost(p,dye,t,aa,cloud);
	else paint=hemp(p,dye,t,aa);
	float volume=smoothstep(.0,.41,thick)*smoothstep(.0,.19,height);
	ALBEDO=paint.rgb;
	ALPHA=clamp(paint.a,.0,1.)*COLOR.a*contact*volume*shelter(brush.x,scene_point,INV_VIEW_MATRIX);
}
