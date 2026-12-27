shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// 甲板、船槽和木排沿真实木料纵向取纹。风干的中央与船舷水痕跨越拼接边界。
uniform sampler2D wood_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pine : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D water_marks : filter_linear_mipmap, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D blossom : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float emblem_radius=3.43;
uniform bool raft=false;
uniform bool footway=false;
varying vec2 sawn;
varying flat vec2 along;
uniform vec2 origin;
varying vec3 metre;
varying vec3 world_normal;
varying vec2 end_uv;
varying flat float variation;
varying flat float wood;

void vertex(){
	metre=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	end_uv=vec2((fract(UV.x)-.11)/.78,UV.y);
	// 渡板的长边沿局部 Z，桥随水路转向。让纹理、倒角和法线也跟着转。
	along=footway?normalize(MODEL_MATRIX[2].xz):vec2(1.,0.);
	sawn=vec2(dot(metre.xz,along),dot(metre.xz,vec2(-along.y,along.x)));
	if(footway){
		end_uv=vec2(1.-end_uv.y,1.-end_uv.x);
	}
	wood=floor(UV.x);
	vec2 pontoon=MODEL_MATRIX[3].xz;
	variation=fract(sin(dot(pontoon,vec2(.42,1.117))+COLOR.r*111.77)*476.813);
}

void fragment(){
	vec2 p=metre.xz-origin;
	// 细岸痕、湿木、大面积抛光互不共用周期，接触暗部和岸上墙根沿用同一场地图。
	vec2 contact=texture(field,(p+vec2(28.,15.))/vec2(80.,45.)).rg;
	vec3 weather=texture(water_marks,p*vec2(.041,.069)+vec2(.072,.418)).rgb;
	float large=texture(water_marks,vec2(.0076*p.x+.003*p.y,p.y*.0138)).g;
	vec2 cut=sawn*vec2(.189,.356)+vec2(.84,.95)*variation;
	vec4 grain=texture(wood_data,cut);
	// 板长沿 X。每块木板有自己的纹心和节疤，纹理导数只来自物理坐标，避免接缝跳级。
	vec2 extent=vec2(4.56,1.874);
	vec2 timber_uv=sawn/extent;
	vec2 stamp=vec2(.503,1.773)*variation;
	vec4 heart=textureGrad(pine,timber_uv+stamp,dFdx(timber_uv),dFdy(timber_uv))-vec4(.5,.5,.503,.468);
	vec2 face=min(end_uv,1.-end_uv);
	vec2 w=max(fwidth(end_uv),vec2(.0001));
	vec2 gap=face/w;
	float width=max(.01,fwidth(sawn.y));
	float across=max(.01,fwidth(sawn.x));
	float taper=1.-smoothstep(.0,1.14,min(gap.x,gap.y));
	float fine=1.-smoothstep(.04,.23,width);
	float top=smoothstep(.82,.97,world_normal.y);
	float rail=smoothstep(12.,19.6,abs(p.y-7.5));
	float end=smoothstep(29.,37.,abs(p.x-12.));
	float soaked=clamp(max(rail,end)+.17+.42*(large-.41)+.17*(weather.g-.5),.0,1.);
	float splash=smoothstep(.4,.69,.47*weather.r+.23*weather.g+.32*large+.22*soaked);
	float wet=footway?.326+.236*weather.g:soaked*.54+.46*splash;
	vec3 albedo=COLOR.rgb;
	float rough=.7;
	float spec=.31;
	float metal=.0;
	if(wood<10.5){
		float face_board=step(abs(metre.y-(footway?.0265:0.)),.002)*top;
		// 着色只落在上表面，系索和压条沿用原色。析出的盐渍呈蓝灰色。
		vec3 dye=raft?vec3(.142,.085,.059):vec3(.156,.073,.033);
		dye*=.85+.32*variation;
		dye*=.78+COLOR.g*1.57;
		float pit=clamp(.49*grain.a+.461*grain.b+.267*heart.b,.0,1.);
		float wear=large*.36+weather.g*.19+wet*.31+.4*(pit-.45);
		vec3 salt=raft?vec3(.156,.158,.149):vec3(.247,.191,.122);
		dye=mix(dye,salt,.44*smoothstep(.35,.78,wear));
		float contrasts=.788+.577*smoothstep(.012,.089,width);
		dye*=clamp(1.+contrasts*(.984*heart.b+.224*heart.a*vec3(.42,.84,1.32)),vec3(.431),vec3(1.72));
		dye*=.783+pit*.446+contact.r*.077;
		dye*=mix(vec3(1.),vec3(.53,.69,.86),wet*.94);
		// 甲板受力的边缘收一条细暗缝，斜看和远看时逐步淡出。
		float rim=smoothstep(.12,.91,gap.y)*(1.-smoothstep(.92,1.8,gap.y));
		dye*=1.+fine*(.136*rim-.68*taper);
		float x=face.x/max(w.x,.0001)*across;
		float seat=fract(variation*12.475+floor(end_uv.x+.5)*.183);
		float edge=variation>.37?face.y:abs(end_uv.y-.5)+.238;
		float d=length(vec2(x-.077-.058*seat,(edge-.227-.052*variation)*.391));
		float peg=footway?0.:(1.-smoothstep(.016,.024+.49*width,d))*(.64+.36*seat);
		// 两侧吃水处以亚麻绳填隙，内侧拴钉和易损的端面有沿纤维开裂的细纹。
		float joint=abs(edge-.227-.052*variation+.086*heart.a+.003*sin(x*91.+variation*41.))*.39;
		float check=(1.-smoothstep(.003,.008+.23*width,joint))*(1.-smoothstep(.054,.17+variation*.389,x));
		dye*=1.-fine*(.493*peg+.291*check);
		dye*=1.+.092*peg*fine*(1.-smoothstep(.0,.012+.6*width,abs(d-.021)));
		vec2 carving=vec2(.0);
		float enamel=.0;
		if(!raft){
			// 中军船舷的双道赭漆经过摩擦已经露出木底。只在两侧的外缘留漆。
			float y=abs(p.y-7.5);
			float lacquer=(1.-smoothstep(.031,.064+width,abs(y-15.16)))+.76*(1.-smoothstep(.057,.114+width,abs(y-15.47)));
			float open=smoothstep(.052,.53,.39+heart.b+.61*(weather.b-.5)+.32*(grain.a-.5));
			dye=mix(dye,dye*vec3(1.19,.453,.312),open*lacquer*.907);
			// 金铜丝掐出缠枝葵纹。漆随木纹磨损，压印穿过拼板，保留接缝和钉眼。
			vec2 delta=p-vec2(12.,7.5);
			float side=step(11.5,abs(delta.x));
			delta.x-=sign(delta.x)*23.*side;
			float diameter=2.*mix(emblem_radius,1.93,side);
			vec4 seal=textureGrad(blossom,delta/diameter+.5,dFdx(p)/diameter,dFdy(p)/diameter);
			float base=face_board*(1.-.83*taper)*(1.-.83*peg);
			float sheen=smoothstep(.031,.63,.493+.72*heart.b+.49*(weather.b-.5)+.39*(grain.a-.5));
			enamel=seal.a*base*(.32+.68*open);
			float brass=seal.b*base*(.41+.59*sheen);
			vec3 bronze=mix(vec3(.186,.091,.022),vec3(.652,.361,.107),sheen*.839+.13*variation);
			dye=mix(dye,dye*vec3(1.31,.37,.22)+vec3(.033,.002,.002),enamel*.95);
			dye=mix(dye,bronze,brass);
			carving=base*(seal.rg-.5)*.504;
			metal=.51*brass;
		}
		albedo=mix(albedo,dye,face_board);
		albedo*=.945+.225*(grain.a-.5);
		vec2 bend=vec2((grain.r-.5)*1.391,(grain.g-.5)*1.14)+vec2(1.33,.893)*heart.rg;
		bend.y-=.19*sign(end_uv.y-.5)*rim*fine;
		bend.x+=.215*sign(end_uv.x-.5)*taper*fine;
		bend.y+=.082*(.3+wet)*sin(sawn.y*5.1+variation*12.)*(.6+.42*weather.r);
		bend=(along*bend.x+vec2(-along.y,along.x)*bend.y)*(1.-metal*.71)+carving;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bend.x,0.,bend.y,.0)).xyz*top);
		rough=mix(.79,.337,wet)+.09*(grain.b-.43)-.157*heart.a+.139*taper-.32*metal-.059*enamel;
		spec=.38+.24*wet;
	}else if(wood==14.){
		metal=.33;
		albedo=albedo*.85+vec3(.038,.029,.017);
		rough=.462;
	}
	ALBEDO=albedo*(1.-.59*contact.g);
	ROUGHNESS=clamp(rough,.24,.93);
	SPECULAR=spec;
	METALLIC=metal;
}
