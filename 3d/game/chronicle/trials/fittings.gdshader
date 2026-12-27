shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// 低处的机簧和船上五金共用熟铜、钢与深漆。压边、钉帽、枪锋由几何体接光。
uniform sampler2D rough_iron : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D heartwood : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pitting : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planking : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 anchor;
varying flat float mark;
varying vec3 face;

void vertex(){
	anchor=VERTEX;
	mark=floor(UV.x);
	face=NORMAL;
}

void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 a=abs(face);
	vec2 plane=(a.y>=a.x && a.y>=a.z)?anchor.xz:((a.x>a.z)?anchor.zy:anchor.xy);
	vec4 worn=texture(rough_iron,plane*.622);
	vec4 wood=texture(heartwood,plane*vec2(.292,.46));
	vec3 pigment=COLOR.rgb;
	float metal=.0;
	float rough=.72;
	float spec=.39;
	if(mark==24.){
		// 压石向下吸水，离水最远的唇口有一线风干的白灰。
		vec2 station=(MODEL_MATRIX*vec4(anchor,1.)).xz;
		vec4 grit=texture(pitting,station*.376)-.5;
		float damp=1.-smoothstep(.006,.081,anchor.y+.074*grit.b+.034*grit.a);
		float moss=smoothstep(.057,.233,.18*damp+grit.a+.771*grit.b-.141);
		float worn_lip=smoothstep(.36,.498,abs(anchor.x))*(1.-damp);
		float seam=fract(dot(MODEL_MATRIX[3].xz,vec2(11.26,2.175)));
		pigment=mix(pigment,vec3(.062,.102,.048),moss*.713);
		pigment*=.761+.281*seam+.487*grit.b+.36*(worn.b-.5)+.098*worn_lip;
		pigment*=mix(vec3(1.),vec3(.343,.511,.492),damp);
		rough=.76-.389*damp;
		spec=.289+.132*damp;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(grit.r,.0,grit.g,.0)).xyz*.633);
	}else if(mark==23.){
		// 两舟之间的压板长纹横过船槽，两侧受潮更深。
		float board=floor(anchor.x/.337+.5);
		vec2 cut=anchor.zx*vec2(.668,1.146);
		vec4 ring=textureGrad(planking,cut+vec2(.237,.763)*board,dFdx(cut),dFdy(cut))-vec4(.5,.5,.503,.468);
		vec2 edge=vec2(.1595,.342)-abs(vec2(anchor.x-.337*board,anchor.z));
		float rim=1.-smoothstep(.001,.045,min(edge.x,edge.y));
		float blemish=smoothstep(.083,.336,abs(anchor.z)+.081*ring.a);
		pigment*=.781+.843*ring.b+.071*ring.a-.223*rim-.138*blemish+.327*(wood.a-.5);
		rough=.641+.111*ring.a-.164*blemish;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(ring.g,.0,ring.r,.0)).xyz*.83*abs(face.y));
	}else if(mark==22.){
		// 刷去锈的地方保留轻薄的冷光，边槽积油发黑。
		vec2 brush=vec2(1.14,.279);
		vec4 raw=texture(pitting,anchor.xz*brush)-.5;
		vec2 slot=abs(vec2(fract(anchor.x/.69)-.5,anchor.z));
		float bank=1.-smoothstep(.028,.154,abs(slot.x-.321)+.46*raw.a);
		float lip=smoothstep(.02,.44,slot.x)*(1.-smoothstep(.412,.471,slot.x));
		float oxidation=smoothstep(.032,.267,.851*raw.b+.6*raw.a+.53*(worn.b-.5));
		pigment=mix(pigment,vec3(.154,.061,.024),oxidation*.829);
		pigment*=.651+.382*worn.a+.19*lip-.32*bank+.613*raw.b;
		pigment+=vec3(.024,.019,.014)*smoothstep(.519,.731,abs(face.y))*(1.-bank);
		metal=.498;
		rough=.447+.261*oxidation-.057*lip;
		spec=.49;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(raw.r,.0,raw.g,.0)).xyz*.436*abs(face.y));
	}else if(mark>=18.) {
		vec2 p=anchor.xz;
		float radius=length(p);
		vec4 coal=texture(pitting,p*.289+vec2(.712,.673))-.5;
		vec4 ash=texture(rough_iron,p*vec2(.647,1.274)+vec2(.16,.58));
		float hot=smoothstep(.059,.936,.86-.934*radius+.825*coal.a+1.07*(ash.a-.52)+.52*coal.b);
		float rust=smoothstep(.14,.793,.361+ash.b-.524+.57*(worn.a-.56)-.44*coal.b);
		vec2 slope=coal.rg*.471+(ash.rg-.5)*1.67;
		if(mark==18. || mark==19.){
			bool bronze=mark==19.;
			float wear=clamp(.583+.569*coal.b+.411*coal.a+.327*(ash.b-.6),.0,1.);
			float rim=(1.-smoothstep(.859,1.005,radius))*(1.-smoothstep(.001,.061,abs(fract(p.x/.158+.5)-.5)*.158));
			float seam=1.-smoothstep(.0,.021+.224*fwidth(radius),abs(radius-1.044));
			float heat=hot*max(.0,.86-rim*.647)*(1.-smoothstep(.78,.983,radius));
			vec3 patina=bronze?vec3(.046,.091,.062):vec3(.091,.033,.013);
			pigment=mix(pigment,patina,rust*(bronze?.53:.632));
			pigment*=.512+.684*wear+.58*ash.b-.262*seam;
			pigment+=vec3(.071,.061,.047)*smoothstep(.92,1.,face.y)*wear*wear*float(!bronze);
			float bevel=.096*(1.-abs(dot(VIEW,NORMAL)));
			pigment+=mix(vec3(.91,.893,.863),vec3(1.,.78,.357),float(bronze))*bevel;
			pigment*=1.-.23*rim;
			EMISSION=vec3(.448,.064,.009)*heat;
			metal=bronze?.63:.507;
			rough=.47+.234*rust-.187*wear;
			spec=.48;
			slope*=.55;
		}else{
			float fire=mark==20.?(.22+.78*hot):(.021+.162*hot)*(1.-smoothstep(.025,.063,anchor.y));
			pigment*=.79+ash.a+.573*coal.b;
			EMISSION=mix(vec3(.485,.021,.001),vec3(1.27,.229,.017),hot)*fire;
			rough=.777;
			spec=.262;
		}
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(slope.x,.0,slope.y,.0)).xyz*abs(face.y));
	} else if(mark==14.) {
		float copper=smoothstep(.012,.117,pigment.r-pigment.b);
		float verdigris=smoothstep(.63,.97,worn.b*.34+worn.a*.66)*copper;
		pigment*=.544+.496*worn.b+.254*worn.a;
		pigment=mix(pigment,vec3(.084,.167,.142),verdigris*.52);
		float edge=.012+.064*(1.-abs(dot(VIEW,NORMAL)));
		pigment+=mix(vec3(.84,.968,1.14),vec3(1.21,.913,.56),copper)*edge;
		metal=mix(.417,.381,copper);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(worn.r-.5,.0,worn.g-.5,.0)).xyz*.957*abs(face.y));
		rough=clamp(.32+.165*worn.b+.28*verdigris,.29,.83);
		spec=.51;
	} else if(mark==10. || mark==17.) {
		pigment*=.683+.56*wood.a;
		rough=.68+.19*wood.b;
	} else if(mark==15.) {
		EMISSION=vec3(.77,.103,.014)*(.46+.51*worn.a);
	} else {
		pigment*=.64+.68*worn.a;
		rough=.89;
	}
	ALBEDO=pigment;
	METALLIC=metal;
	SPECULAR=spec;
	ROUGHNESS=rough;
}
