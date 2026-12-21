// Weather follows the actual timber frame, wet foot and courses below the eaves.
// Sign separates raised fittings from their parent and the old retractable roof lips.
instance uniform float craft80 = 0.;

void finish80(int key, float family, vec3 p, vec3 n, float altitude, vec3 shade,
		vec2 grain_uv, vec2 dx, vec2 dy, float footprint, float occlusion,
		inout vec4 detail, inout vec3 color, inout float strength, inout float rough,
		inout float spec, inout float metal, inout float water) {
	float close=1.-smoothstep(.023,.084,footprint);
	if(close<.001){return;}
	bool shore=family==3. || family==4.;
	float soaked=shore?1.-smoothstep(-.085,.45,altitude+.093*(shade.r-detail.a)):0.;
	float exposed=clamp(1.-occlusion,0.,1.);
	float sky=clamp(.42+.58*n.y,0.,1.);
	float fibre_delta=detail.b-.5;
	float pore=detail.a-.5;
	if(key==10 || key<10){
		// Polish along a board, dry raised fibres across it. Fine relief stops
		// below pixel scale and the same contact remains beneath the rain film.
		vec2 f=vec2(1.38,2.31);
		vec4 fiber=textureGrad(wood_data,grain_uv*f+vec2(.281,.719),dx*f,dy*f);
		vec3 old=color;
		float before=rough,shine=spec,film=water;
		old_lacquer79(p,shade,detail,fiber,occlusion,color,rough,spec,water);
		float fade=close*(shore?.62:(family==5.?.51:.72));
		color=mix(old,color,fade);
		rough=mix(before,rough,fade);
		spec=mix(shine,spec,fade);
		water=mix(film,water,fade);
		float silvery=smoothstep(.518,.86,.508*fiber.b+.307*detail.a+.185*shade.b);
		float polish=exposed*silvery*(.27+.73*sky);
		float grey=dot(color,vec3(.213,.715,.072));
		color=mix(color,grey*vec3(1.37,1.21,.998),close*(.33*polish+.13*soaked));
		color*=1.+close*((fiber.b-.5)*.309+.083*polish-.156*soaked);
		rough+=close*(.076*(fiber.a-.5)-.092*polish);
		strength=mix(strength,.651,close);
		detail.rg+=close*(fiber.rg-.5)*.39;
	}else if(key==11 || key==12 || key==13){
		// Water deposits minerals on stepped limestone and creeps under clay
		// courses. The field is continuous across gables, posts and parapets.
		vec2 scale=key==11?vec2(2.381,2.616):vec2(2.615,2.471);
		vec4 grit=textureGrad(rock_data,grain_uv*scale+vec2(.243,.375),dx*scale,dy*scale);
		float recess=1.-smoothstep(.234,.56,.49*detail.b+.31*grit.a+.20*shade.r);
		float salt=smoothstep(.61,.804,.41*detail.a+.37*grit.b+.22*shade.b);
		float rim=clamp(salt*sky+.65*salt*exposed,0.,1.);
		float stain=clamp(recess*(.62+.32*occlusion+.23*water)+soaked*.26,0.,1.);
		float edge=close*(key==11?.5:.74);
		color*=1.+edge*(.19*rim-.179*stain+.319*(grit.b-.5)+.208*pore);
		color=mix(color,vec3(.104,.104,.063),edge*stain*smoothstep(.57,.856,shade.g)*.23);
		rough+=edge*(.105*recess+.149*(grit.a-.5)-.067*rim);
		spec+=edge*(.025*rim-.02*recess);
		strength=mix(strength,key==12?.344:.661,close);
		detail.rg+=edge*(grit.rg-.5)*.495;
		water=clamp(water+edge*(.11*stain+.239*soaked),0.,1.);
	}else if(key==14 || key==20){
		float pit=smoothstep(.492,.769,shade.g*.248+detail.a*.546+.206*detail.b);
		float worn=smoothstep(.559,.831,detail.b*.76+shade.r*.24)*(1.-pit);
		vec3 patina=key==14?vec3(.059,.135,.107):vec3(.125,.053,.021);
		float tarnish=close*pit*(.273+.264*occlusion+.265*soaked);
		color=mix(color,patina,tarnish);
		color*=1.+close*worn*.18;
		rough+=.184*tarnish-.066*close*worn;
		metal*=1.-.734*tarnish;
		strength+=.17*close*(.52+pit);
	}else if(key==17 || key==16){
		// Resolve the two threads only when they cover several samples.
		float weave=1.-smoothstep(.0017,.0064,footprint);
		vec2 uv=(abs(n.y)>.63?p.xz:(abs(n.x)>.63?p.zy:p.xy))*vec2(568.,692.);
		float strand=cos(uv.x+.26*sin(uv.y))*sin(uv.y);
		color*=1.+.137*weave*strand+close*(.109*fibre_delta+.074*pore);
		rough=mix(rough,.84+.065*weave*strand,close*.64);
		strength=mix(strength,.247,close);
	}
}
