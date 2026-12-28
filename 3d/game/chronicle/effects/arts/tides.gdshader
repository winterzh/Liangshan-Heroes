shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled, depth_draw_never;

#include "res://chronicle/effects/arts/shelter.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(.42,.73,-.54);

varying flat vec4 run;
varying vec3 water_pos;
varying vec3 water_normal;
varying vec4 flow;
varying vec4 form;

// 沿实际地势铺浪。顶点只把本地截面弯进水流，浪形不随相机转。
void vertex(){
	run=INSTANCE_CUSTOM;
	bool crescent=run.x>4.5;
	float kind=crescent?1.:run.x;
	float age=run.y;
	float bow=run.z;
	float seed=run.w;
	float span=length(MODEL_MATRIX[0].xyz);
	float height=length(MODEL_MATRIX[1].xyz);
	float width=length(MODEL_MATRIX[2].xyz);
	vec2 side=MODEL_MATRIX[0].xz/span;
	vec2 ahead=MODEL_MATRIX[2].xz/width;
	mat2 frame=mat2(side,ahead);
	vec3 origin=MODEL_MATRIX[3].xyz;
	float s=UV.x;
	float v=min(1.,UV.y);
	bool droplet=UV.y>1.5;
	float axis=2.*s-1.;
	float lift=0.;
	vec2 path=vec2(0.);
	vec2 across=vec2(0.,1.);
	vec2 water_uv=vec2(0.);
	float wet=1.;
	float crest=0.;
	float white=0.;
	float lip=0.;
	vec3 n=vec3(0.,1.,0.);
	if(kind>2.5){
		// 薄层在宽涡里填补浪底的间隙。拖人时则内壁陡降，露出下陷的水眼。
		float phase=TAU*s;
		across=vec2(sin(phase),cos(phase));
		float swirl=phase-v*3.64;
		float backwash=sin(swirl*3.+age*2.3+seed);
		float inner=sin(swirl*6.+v*8.-age*5.);
		vec2 local=across*span*v;
		vec2 stir=textureLod(grain,(local*.58+vec2(seed,age*.92))/64.,0.).xy-.5;
		float edge=1.+.052*backwash+.115*stir.x;
		path=local*edge;
		float wall=smoothstep(.055,.59,v)*(1.-smoothstep(.64,1.,v));
		float trough=kind>3.5?wall:smoothstep(.028,.47,v);
		white=backwash*.56+inner*.3+stir.x*.68;
		lift=height*trough*(.79+.34*white);
		float grade=kind>3.5?(.82-1.75*v+.27*inner)*wall:.17*white;
		vec2 lean=frame*across*(-grade);
		n=normalize(vec3(lean.x,1.,lean.y));
		wet=smoothstep(.055,.245,v)*(1.-smoothstep(.63,1.,v));
		crest=trough;
		water_uv=local+vec2(-across.y,across.x)*(age*1.86+v*1.65);
		// 这两类共用网格的圆盘截面，飞沫六个顶点在同一点收起。
		if(droplet)wet=0.;
	}else{
		float along=s*2.*span;
		float taper=1.;
		float breadth=width;
		float detail=1.;
		if(kind<.5){
			// 阿基米德螺旋的法线朝向来流，允许浪唇越过前壁而不穿过涡心。
			float phase=bow*s;
			vec2 ray=vec2(sin(phase),cos(phase));
			float radius=span*(.078+.922*s);
			vec2 tangent=normalize(ray*.922+vec2(ray.y,-ray.x)*((.078+.922*s)*bow));
			across=vec2(tangent.y,-tangent.x);
			path=ray*radius;
			taper=smoothstep(0.,.23,s)*(1.-smoothstep(.72,1.,s));
			breadth*=min(.24+.76*taper,radius*.47/width);
			// 演武台的螺旋只有一米多宽。缩短涌浪和泡沫纹理的波长，保留近景细浪。
			detail=mix(2.65,1.,smoothstep(1.85,5.,span));
			along=detail*span*s*(.95+1.29*s);
		}else if(crescent){
			// 水刀以施力点为圆心，半角与扇区命中判定共用。弧长坐标让纹理沿浪头连贯。
			float phase=axis*bow;
			across=vec2(sin(phase),cos(phase));
			path=across*span;
			taper=1.-smoothstep(.51,1.,abs(axis));
			breadth*=.21+.79*taper;
			// 展台上缩小飞沫和纹理的波长，战场远景保留原有密度。
			detail=mix(2.44,1.,smoothstep(1.35,2.75,span));
			along=span*(phase+bow)*detail;
		}else if(kind<1.5){
			// 双翼后收的排浪，弧度以米计，浪脚顺着翼尖偏转。
			path=vec2(axis*span,-bow*axis*axis);
			across=normalize(vec2(2.*axis*bow,span));
			taper=1.-smoothstep(.44,1.,abs(axis));
			breadth*=.34+.66*taper;
		}else{
			// 同心冲浪要在首尾采到相同的起伏，避免一条突兀的竖缝。
			float phase=TAU*s;
			across=vec2(sin(phase),cos(phase));
			path=across*span;
			breadth=min(breadth,span*.52);
			along=span*phase;
		}
		vec2 bank=textureLod(grain,(path*(1.37*detail)+vec2(seed+age*1.31,-age*1.62))/64.,0.).xy-.5;
		float rolling=kind>1.5?TAU*s*5.:along*1.35;
		float chop=kind>1.5?TAU*s*13.:along*2.93;
		float breaker=sin(rolling+seed+age*4.1+bank.x*.86);
		float wind=sin(chop+seed*2.4-age*6.4);
		white=.55*breaker+.27*wind+.8*bank.y;
		float curl=.5+.5*sin(seed+age*8.4+breaker*1.27+wind*.61);
		float h=height*(.23+.77*taper)*(.84+.22*white+.13*bank.x);
		vec2 section=droplet?vec2(.15,.974):UV2;
		crest=section.y;
		float prow=crest*crest*(.156*curl-.085+.087*breaker+.096*bank.x);
		float offset=section.x+prow+.083*bank.x+.042*wind;
		float tongue=droplet?1.:smoothstep(.38,.55,v)*(1.-smoothstep(.55,.71,v));
		lip=tongue;
		path+=across*breadth*offset;
		lift=h*crest*(1.-.22*tongue*curl);
		wet=smoothstep(0.,.41,taper)*smoothstep(.0,.48,1.-abs(section.x));
		vec2 slope=NORMAL.xy;
		vec2 face=frame*across;
		vec2 tilt=-face*slope.y*h+vec2(-face.y,face.x)*(.11*breaker+.14*wind)*crest;
		n=normalize(vec3(tilt.x,(slope.x+prow*slope.y*1.65)*breadth,tilt.y));
		water_uv=vec2(along+age*1.68,(v-.39)*(breadth*2.2+h)*detail-age*2.56);
		if(kind>1.5)water_uv=path+across*(age*1.48);
		if(droplet){
			float life=fract(UV2.x+age*(1.26+.61*UV2.y)+seed*.17);
			float arc=4.*life*(1.-life);
			float size=(.016+.046*UV2.y)*min(1.32,.65*height+.23)*arc;
			vec2 outward=across*(.58+.42*UV2.y)+vec2(across.y,-across.x)*(.51*UV2.x-.255);
			if(kind<.5 || (crescent && detail>1.)){
				size*=.88/detail;
				outward*=.93/detail;
				wet*=smoothstep(.07,.69,UV2.x+bank.x*.43);
			}
			path+=outward*life*(.57+.41*height)+VERTEX.xz*size;
			lift=h*(.89*(1.-life)+arc*(.28+.39*UV2.y))+size*VERTEX.y*1.42;
			path+=outward*VERTEX.y*size*(1.-2.*life);
			wet*=arc;
			vec2 glint=frame*VERTEX.xz;
			n=vec3(glint.x,VERTEX.y,glint.y);
		}
	}
	vec2 xz=origin.xz+frame*path;
	float y=max(.018,floor_at(xz,false))+.056+lift;
	water_pos=vec3(xz.x,y,xz.y);
	water_normal=n;
	flow=vec4(water_uv,crest,wet);
	form=vec4(white,lip,frame*across);
	VERTEX=vec3(path.x/span,(y-origin.y)/height,path.y/width);
}

void fragment(){
	float age=run.y;
	float seed=run.w;
	float kind=run.x>4.5?1.:run.x;
	vec3 eye=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 sun=normalize(sun_dir+vec3(0.,.09,0.));
	vec3 n=normalize(water_normal);
	if(dot(n,eye)<0.)n=-n;
	vec3 color=COLOR.rgb;
	float opacity=COLOR.a*flow.w;
	if(UV.y>1.5){
		float light=.46+.54*max(0.,dot(n,sun));
		color=mix(vec3(.225,.52,.58),vec3(1.,1.14,1.12),light);
		if(kind<.5 || run.x>4.5){
			// 以视线到水珠中心的距离柔化棱角，只有朝阳一侧留一星反光。
			float rim=length(cross(water_normal,eye));
			opacity*=.79*(1.-smoothstep(.24,.71,rim));
			color=mix(vec3(.111,.419,.514),vec3(.89,1.,.99),light*light);
		}
	}else{
		vec2 river=flow.xy+vec2(seed*2.9,-seed);
		vec4 meander=texture(grain,river*vec2(.84,1.26)/64.);
		vec2 laces=river+(.72*meander.xy-.36);
		vec4 chop=texture(grain,(laces*vec2(2.7,6.4)+vec2(1.42*age,seed))/64.);
		vec4 bubbles=texture(grain,(laces*17.+chop.rg+vec2(0.,age*2.21))/64.);
		vec2 across=form.zw;
		vec2 ripple=across*((chop.g-.5)*.37+(meander.a-.5)*.26)+vec2(-across.y,across.x)*((chop.r-.5)*.27+(bubbles.g-.5)*.14);
		n=normalize(n+vec3(ripple.x,.085*(chop.b-.5),ripple.y));
		float facing=clamp(dot(eye,n),0.,1.);
		float fr=.052+.84*pow(1.-facing,3.6);
		// 折射光在水腹内偏移采样，水底焦散与表面走向分离，无需另抓屏幕。
		vec3 refracted=refract(-eye,n,.751);
		vec2 bed=water_pos.xz+refracted.xz*(.49+flow.z*1.31)+ripple;
		vec2 net=texture(grain,(bed*2.2+vec2(age,-age*.41)+seed)/64.).gb;
		float caustic=1.-smoothstep(.011,.136,abs(net.r-net.g));
		float diffuse=clamp(.48+.52*dot(n,sun),0.,1.);
		float cover=1.-smoothstep(.71,.84,UV.y);
		float under=kind<2.5?smoothstep(.54,.64,UV.y)*cover:0.;
		float depth=.5+.5*meander.g;
		vec3 dark=color*(.24+.34*depth);
		vec3 clear=color*(.88+.44*diffuse)+vec3(.011,.039,.044);
		vec3 body=mix(dark,clear,clamp(.19+flow.z*.55+.29*diffuse+.23*(chop.r-.5),0.,1.));
		body+=vec3(.064,.119,.11)*caustic*(.23+.77*flow.z);
		vec3 reflected=reflect(-eye,n);
		vec3 sky=mix(vec3(.128,.25,.29),vec3(.49,.65,.72),smoothstep(-.32,.82,reflected.y));
		color=mix(body,sky,fr)*(1.-.57*under);
		float glint=max(0.,dot(reflected,sun));
		color+=vec3(1.,.96,.78)*(.31*pow(glint,27.)+.82*pow(glint,151.));
		// 峰顶泡沫受破碎程度、风剪和孔隙共同控制。浪脚只留断续的回沫线。
		float vein=.52*meander.r+.31*chop.b+.17*bubbles.a;
		float peak=flow.z+.56*(vein-.5)+.14*form.x+.15*form.y;
		float foam=smoothstep(.856,1.098,peak);
		float lace=smoothstep(.55,.84,vein+.22*chop.g)*smoothstep(.73,.95,UV.y);
		if(kind>2.5){
			float swirl=kind>3.5?.55:.84;
			foam=smoothstep(swirl,swirl+.35,vein+.48*form.x);
			lace=0.;
			color*=kind>3.5?.58+.59*flow.z:.86;
		}
		float holes=1.-.83*smoothstep(.53,.85,bubbles.r+.22*chop.g-.1);
		float spume=clamp((foam+.52*lace)*holes,0.,1.);
		color=mix(color,vec3(.76,.927,.898)*(.77+.34*bubbles.b),spume);
		float foam_edge=smoothstep(.29,.85,flow.w+.34*meander.g);
		opacity*=foam_edge*clamp(.35+.39*flow.z+.16*vein+.31*spume,.0,.99);
		if(kind<.5)opacity*=.58+.42*smoothstep(.02,.59,flow.z);
	}
	ALBEDO=color;
	if(fract(run.x)>.0001){
		float depth_at=textureLod(scene_depth,SCREEN_UV,.0).r;
		if(CLIP_SPACE_FAR<-.5)depth_at=depth_at*2.-1.;
		vec4 observed=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth_at,1.);
		opacity*=shelter(run.x,observed,INV_VIEW_MATRIX);
	}
	ALPHA=opacity;
}
