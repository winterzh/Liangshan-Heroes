// 粉土、土层持水、铺地比、明确的雪地主题。三个纹理场均为线性数据。
// clay 的 RG 是高程朝世界 +X/+Z 的负梯度，B 是微地貌和孔隙，A 是干粗糙度。
uniform vec4 climate80=vec4(0.);
uniform vec2 phase80=vec2(0.);
uniform bool village80=false;
uniform bool mixed80=false;
uniform sampler2D clay80 : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 flow80;

// 地图上每米一个顶点。用两个非整数周期拉开土壤、岩层与草根的相位，
// 保证场景、平面反射和远近景使用同一投影。只改变纹理，不移动顶点。
vec2 meander80(vec2 x){
	return .379*sin(x*vec2(.318,.243)+x.yx*vec2(.189,-.276))
		+.174*sin(x*vec2(.447,-.362)+x.yx*vec2(-.313,.409));
}

vec4 clay_sample80(vec2 silt_uv,vec2 dx,vec2 dy){
	// 同步主层视差。瓦砾下的微裂隙与上面的粒面不再随镜头相对滑动。
	mat2 rot=mat2(vec2(.3826834,.9238795),vec2(-.9238795,.3826834));
	float scale_ratio=1.60092213; // (.244 * 2.56 m)⁻¹
	vec4 sample80=textureGrad(clay80,rot*silt_uv*scale_ratio,rot*dx*scale_ratio,rot*dy*scale_ratio);
	sample80-=vec4(.5,.5,.489,.523);
	sample80.rg=transpose(rot)*sample80.rg;
	return sample80;
}

// UV2.x 是到军路边缘的有符号米数。用屏幕微分还原沿地面的横向，
// 从而让辙槽两侧的高光随行路方向转弯。路口平坦处梯度自然趋零。
vec2 crossfall80(vec2 dx,vec2 dy,vec2 metres){
	float jac=dx.x*dy.y-dx.y*dy.x;
	vec2 span=vec2(metres.x*dy.y-metres.y*dx.y,metres.y*dx.x-metres.x*dy.x);
	return span*sign(jac)*inversesqrt(dot(span,span)+.074*jac*jac+.00000000000001);
}

// 草丛根脚露土，阴凉处保留腐殖质和枯叶。矮草与泥路用同一组土粒的
// 真实凹凸穿插，靠近道路的碎石嵌在湿泥中，压实后的场院留细灰。
void verge80(vec4 clay,vec4 mud,vec4 leaf,vec2 drift,vec2 fleck,
		float duff,float subsoil,float moisture,float grit,float tread,float earth,vec2 deposit,bool herbs,
		inout vec3 grass,inout vec3 lane){
	float debris=deposit.x;
	float ochre=deposit.y;
	float chalk=smoothstep(.063,.263,.73*mud.a+.446*mud.b-.43*clay.a+.36*grit);
	float crevice=smoothstep(.179,.414,-clay.b-.35*clay.a+.24*drift.y);
	if(herbs){
		float root=smoothstep(.163,.418,clay.a+.46*clay.b-.14*leaf.b);
		vec3 topsoil=mix(vec3(.073,.052,.033),vec3(.162,.106,.055),ochre);
		topsoil=mix(topsoil,vec3(.044,.033,.021),duff*.79);
		topsoil*=1.+.736*mud.b+.462*clay.b+.348*drift.y+.283*grit;
		topsoil=mix(topsoil,vec3(.141,.082,.039)*(1.+.55*clay.b),.659*root);
		grass*=mix(vec3(1.018,.931,.809),vec3(1.102,.957,.763),ochre);
		grass=mix(grass,topsoil,subsoil*(.636+.198*duff));
		float straw=smoothstep(.096,.391,leaf.a+.387*leaf.b+.197*fleck.x);
		grass=mix(grass,vec3(.172,.118,.055)*(1.+.93*leaf.b),straw*(.211+.354*duff));
		grass*=1.-.112*moisture+.356*grit;
	}
	lane*=mix(vec3(.783,.814,.771),vec3(1.107,.953,.705),ochre);
	lane*=1.-.178*moisture-.139*tread+.411*clay.b+.231*grit;
	lane=mix(lane,vec3(.178,.127,.074)*(1.+.534*mud.b+.646*clay.b+.431*drift.x),.682*earth);
	lane*=1.-(.173+.22*ochre)*crevice;
	vec3 flake=mix(vec3(.149,.144,.131),vec3(.239,.206,.147),ochre);
	lane=mix(lane,flake*(1.+.69*mud.b+.449*clay.b),chalk*(.638-.355*earth-.228*tread)*debris);
}

// 以两排为一组放线，组内横缝移位，再按不同长度配对铺砌。每对砖
// 总长不变，中缝偏移形成短砖和整料。只需逐排、逐对各一组随机数。
// 返回 RG 石心局部坐标（米），B 窑色，A 缺损种子。
vec4 paving_piece80(vec2 metre,float depth,float stream,out vec2 half_size){
	float band=.5*metre.y/depth;
	float mason=random(vec2(floor(band),stream));
	float split_y=.414+.172*mason;
	float y=fract(band);
	float top=step(split_y,y);
	float length_x=depth*(1.68+.609*fract(6.17*mason+.372*top));
	float pair=.5*(metre.x/length_x+.5*top+.612*(mason-.5));
	float seed=random(vec2(floor(pair),2.*floor(band)+top));
	float split_x=.301+.398*seed;
	float x=fract(pair);
	float right=step(split_x,x);
	vec2 size=vec2(length_x,depth);
	vec2 local=vec2(2.*x-split_x-right,2.*y-split_y-top)*size;
	half_size=vec2(mix(split_x,1.-split_x,right),mix(split_y,1.-split_y,top))*size;
	float face=fract(seed*(14.713+8.353*right));
	return vec4(local,face,fract(face*19.61));
}

// 分别积分砖缝在像素两轴上的长度。窄缝按占比逐渐融入胎土，圆角
// 斜率在像素盖过内外两面时抵消。损伤和边线始终跟随原有视差。
vec3 paving_lip80(vec2 local,vec2 d,vec2 aa,float joint,float chip,vec2 cant){
	vec2 line=clamp(min(vec2(joint),.5*(aa+joint-d))/aa,vec2(.0),vec2(1.));
	vec2 span=aa+.017;
	vec2 rim=max(vec2(.0),min(min(1.43*d,vec2(.021)),span-abs(d-joint-.005)))/span;
	vec2 slope=sign(local)*rim*(.239+.105*chip+cant*1.61)+cant;
	return vec3(slope,max(line.x,line.y));
}

// 江州用短砖，北地用长砖。宽面与边角的松动程度按每块的支点变化。
vec4 kiln80(vec2 x,vec2 footprint,vec4 clay,vec4 rock,vec2 grit){
	float width=.343-.092*climate80.y;
	x.y+=.033*rock.a;
	vec2 half_size;
	vec4 piece=paving_piece80(x,width,84.12,half_size);
	vec2 d=half_size-abs(piece.xy);
	vec2 aa=min(footprint*.534+.003,vec2(.24));
	float loose=clamp((.199-piece.w)*6.4,.0,1.);
	float corner=clamp(1.-14.5*(d.x+d.y),.0,1.);
	float chip=clamp(.097-1.726*clay.b-1.257*rock.a+.863*grit.x,.0,1.);
	float joint=.0046+.0049*loose+.013*chip+corner*(.015+.047*chip+.045*loose);
	vec2 cant=(vec2(piece.z,fract(piece.z*11.78))-.5)*(.023+.072*loose);
	vec3 edge=paving_lip80(piece.xy,d,aa,joint,chip,cant);
	float far_cell=smoothstep(.274,.856,max(.701*footprint.x,footprint.y)/width);
	// 老裂沿石边伸入，断面两侧稍有高差。宽度低于像素时按覆盖率着色。
	if(piece.w<.134 && far_cell<.97){
		float shear=fract(piece.z*31.46)*1.34-.67;
		float fault=piece.x+piece.y*shear+.29*abs(piece.y+.02)+.016*grit.x+.032*clay.b+.013*rock.b;
		fault+=.218*(fract(piece.z*68.1)-.5);
		float span=aa.x+aa.y*abs(shear);
		float crack=clamp(min(.0038,.5*(span+.0038-abs(fault)))/span,.0,1.);
		crack*=clamp(.592-4.38*piece.y+.349*rock.a,.0,1.);
		edge.z=max(edge.z,crack);
		edge.xy-=vec2(1.,shear)*clamp(fault/span,-1.,1.)*.183*crack;
	}
	float pigment=piece.z+.148*loose-.179*chip+.268*grit.x;
	return vec4(edge.xy*(1.-far_cell),mix(edge.z,.086,far_cell),mix(clamp(pigment,.0,1.),.5,far_cell));
}

// 檐下的基脚阴影抑制踩光并蓄湿，门前磨平的区域按路辙与土斑分段。
// 泥苔沿缝和剥落的唇口生长。缝深和抛光分别参与后续积水、遮蔽与粗糙度。
void street80(vec4 block,vec4 rock,vec4 clay,vec4 mud,vec2 macro,vec2 drift,
		float town,float wear,float dampness,float distance_fade,vec3 earth,
		inout vec3 pigment,inout vec2 relief,inout float joint_depth,inout float polish){
	float seam=block.b;
	float face=block.a;
	float shelter=clamp((1.-shoulder.y)*2.61,.0,1.);
	float wear_band=.206+.587*wear+.644*macro.x+.762*drift.y+.246*face-.334*shelter;
	float rubbed=smoothstep(.089,.776,wear_band-.41*clay.a+.24*rock.b);
	float chalk=clamp(.473+1.827*macro.y-.919*drift.x+.82*rock.a+.38*clay.b,.0,1.);
	vec3 skin=vec3(.063,.075,.083)+vec3(.068,.049,.023)*face+vec3(.051,.054,.047)*chalk;
	skin.r+=.019*climate80.x;
	float grain80=.501*rock.b+.558*clay.b+.489*mud.b;
	skin*=1.+grain80*(1.-.306*distance_fade)+.072*rubbed-.062*shelter;
	float moss=smoothstep(.27,.744,.45*dampness+.374*shelter-.879*drift.y-.32*rock.b+.31*clay.a-.373*rubbed);
	float lip=max(abs(block.r),abs(block.g));
	float earth_fill=clamp(seam+lip*(.212+.936*moss)+.078*moss*moss,.0,1.);
	vec3 mortar=mix(vec3(.058,.042,.029),vec3(.041,.061,.028),moss);
	mortar*=1.+.914*mud.b+.451*clay.a;
	float sand=clamp(.281-.175*climate80.z+.606*(1.-town)+.35*wear+.452*drift.x-.389*clay.a-.174*dampness,.0,.81);
	skin=mix(skin,earth,.606*sand);
	skin=mix(skin,mortar,.917*earth_fill);
	joint_depth=seam*town;
	polish=rubbed*(1.-earth_fill)*town;
	vec2 surface=rock.rg*(.561-.298*rubbed)+clay.rg*(.549-.269*rubbed);
	relief=mix(relief,block.rg+mix(surface,mud.rg*.69,earth_fill),town);
	pigment=mix(pigment,skin,town);
}

// 岸线以水面 Y=0 为准。花白的沉砂滞留在较高处，暗色湿泥压在根须下。
// 船埠、石崖和铺地只吃少量溅水，绝不会把一整条街改画成沙滩。
float bank80(float height,float flatness,float town,float cliff,float track,float marsh,
		vec2 drift,vec2 fleck,vec4 clay,vec4 mud,vec4 leaf,vec3 stone,
		inout vec3 pigment,inout vec2 relief){
	float level=height+.081*drift.x+.046*fleck.y+.053*mud.b+.024*clay.b;
	float shoal=(1.-smoothstep(.151,.512,level))*smoothstep(.593,.95,flatness);
	shoal*=1.-max(.863*town,.792*cliff);
	float dark=1.-smoothstep(.027,.247+.037*drift.y,level);
	float ridge=1.-smoothstep(.014,.087,abs(level-.195-.032*drift.y));
	float shell=smoothstep(.055,.327,mud.a+.52*clay.b+.262*fleck.x);
	float amber=clamp(.321+.51*climate80.x+.618*drift.y-.318*marsh,.0,1.);
	vec3 bed=mix(vec3(.112,.091,.065),vec3(.247,.179,.097),amber);
	bed=mix(bed,stone*1.22,.513*shell);
	bed*=1.+.814*mud.b+.529*clay.b-.27*dark+.239*fleck.x;
	float wrack=ridge*smoothstep(-.214,.171,.711*leaf.a-.64*drift.x+.644*leaf.b);
	bed=mix(bed,vec3(.063,.061,.028)*(1.+.949*leaf.b+.461*clay.b),.83*wrack);
	pigment=mix(pigment,bed,shoal*(.939-.374*track));
	relief=mix(relief,(mud.rg*.82+clay.rg*.42)*(1.-.43*dark)+leaf.rg*wrack*.61,shoal);
	return shoal*dark;
}

// 明确标成雪地的场景才积雪。车辙、浅滩和踩实过的道路留出融泥。
float snow80(float exposure,float altitude,float slope,float town,float path,float rut,
		float wet,vec2 macro,vec2 drift,vec4 clay,vec4 mud,inout vec3 pigment,inout vec2 relief){
	float cap=smoothstep(.42,.89,slope)*smoothstep(.04,.236,altitude);
	float dust=.75+.51*macro.x+.32*drift.y-.38*town-.46*path-.36*rut-.24*wet;
	float crust=smoothstep(.017,.368,dust+.31*clay.b+.244*mud.a);
	float coat=climate80.w*cap*crust*smoothstep(.31,.92,exposure+.23);
	vec3 snow=mix(vec3(.286,.371,.449),vec3(.673,.728,.742),smoothstep(.14,.83,dust));
	snow*=.98+.163*clay.b+.087*mud.b+.137*drift.x;
	pigment=mix(pigment,snow,coat);
	relief=mix(relief,mud.rg*.214+clay.rg*.216,coat);
	return coat;
}
