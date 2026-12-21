shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

// Mesh attributes describe the material; the instance supplies only dye and fade.
// Keeping them separate keeps the wood, leather and cutting edge distinguishable.
// X/Y are the transverse axes of weapons pointing toward +Z.
// The tip and nock stay fixed, including for a missile which is about to hit.
uniform float fine_width = 0.;
uniform bool ice_cut = false;
uniform bool rock_cut = false;
varying flat vec4 accent;
varying vec3 object_p;
varying vec4 stock;
varying vec2 finish;
void vertex() {
	accent=INSTANCE_CUSTOM;
	object_p=VERTEX;
	if (fine_width > .0) {
		float meters = min(length(MODELVIEW_MATRIX[0].xyz),length(MODELVIEW_MATRIX[1].xyz));
		float pixels = meters*abs(PROJECTION_MATRIX[1].y)*VIEWPORT_SIZE.y/(2.*max(.03,-MODELVIEW_MATRIX[3].z));
		float thin = 1.-smoothstep(.71,2.27,pixels*fine_width);
		VERTEX.xy*=1.+.39*thin;
	}
	stock=COLOR;
	finish=UV2;
	if (ice_cut) {
		// 冰簇以 +Z 为尖端。复用金属度、粗糙度和染色权重三个插值通道，
		// 给每个切面求折入冰层的方向，不增加其他器物的插值开销。
		vec3 incoming=normalize((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD);
		vec3 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		vec3 ray=refract(incoming,dot(incoming,face)<.0?face:-face,.763);
		finish=vec2(dot(ray,normalize(MODEL_MATRIX[0].xyz)),
			dot(ray,normalize(MODEL_MATRIX[1].xyz)));
		stock.a=dot(ray,normalize(MODEL_MATRIX[2].xyz));
	}
}

void fragment() {
	vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
	vec3 dye=clamp(accent.rgb,vec3(.006),vec3(1.6));
	if (ice_cut) {
		// 大晶柱半径 .161，侧面另有两枚斜晶。原来的五档切面底色决定
		// 各自的薄厚与结霜程度，侧芽的尖端也有霜，不会只有主晶顶端发白。
		vec3 p=vec3(object_p.xy*2.72,object_p.z+.5);
		vec3 inside=p+vec3(finish*.209,stock.a*.082);
		float facing=clamp(abs(dot(n,VIEW)),.0,1.);
		float rim=(1.-facing)*(1.-facing);
		float core=1.-smoothstep(.02,.22,dot(inside.xy,inside.xy));
		float density=(.29+.48*facing+.23*core)*(1.-.42*p.z-.27*stock.r);
		float px=length(fwidth(p));
		float fine=1.-smoothstep(.036,.142,px);
		float layer=dot(inside,vec3(.26,-.19,1.))+.11*abs(inside.x+.6*inside.y);
		float bands=sin(31.*layer+.87*sin(9.*inside.y-6.*inside.x))*fine;
		float buried=1.-smoothstep(.006,.044+min(.04,px),abs(layer-.34));

		// 裂纹沿三个棱柱共享同一物体坐标。背层隔着冰折移，表层分叉不随视线游动。
		float split=dot(p,vec3(-.36,.23,1.))-.49+.22*abs(p.x+.44*p.y-.18);
		float fork=dot(p,vec3(.67,.29,.42))-.27-.24*abs(split+.084);
		float cut=min(abs(split),max(abs(fork),split));
		float crack=(1.-smoothstep(.0,.008+.52*px,cut))*fine;
		crack*=1.-smoothstep(.23,.53,abs(fork)+.52*abs(split));
		float lip=(1.-smoothstep(.0,.024+px,abs(split-.019)))*fine;
		float cap=smoothstep(.69,.99,p.z+.055*bands);
		float frost=(.34*cap+.29*rim+.28*stock.r+.074*(1.+bands))*(1.-.75*density);
		vec3 glass=vec3(.018,.115,.182)+dye*vec3(.17,.31,.34);
		vec3 body=mix(glass,vec3(.007,.048,.094)+.051*dye,density);
		body*=.72+.29*stock.g+.16*p.z+.11*bands-.24*lip;
		float sky=smoothstep(.07,.91,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n)).y);
		vec3 rime=vec3(.52,.78,.86);
		ALBEDO=mix(body,rime,clamp(frost+.58*crack+.16*buried,.0,.8));
		EMISSION=body*.116+rime*(.056*buried+.108*crack+.042*frost+(.039+.15*rim)*sky);
		ROUGHNESS=clamp(.172+.34*frost+.16*crack+.082*density,.17,.61);
		METALLIC=.0;
		SPECULAR=.26;
	} else if (rock_cut) {
		// 泥页岩的矿脉和劈理固定在石上。先保留整块明暗，再按像素足迹收去细纹。
		vec3 p=object_p;
		vec3 q=vec3(p.xy + p.z*vec2(.26,-.38),p.z+.07*p.x);
		float width=max(length(fwidth(q)),.0001);
		float dust=1.-smoothstep(.013,.078,width);
		float vein=1.-smoothstep(.027,.158,width);
		float warp=.032*sin(7.*q.x+3.6*q.y)+.018*cos(11.*q.y+4.5*q.z);
		float layer=q.z+warp+.045*abs(q.y-.24*q.x);
		float split=abs(layer-.061)-.022*abs(q.x);
		float pocket=1.-smoothstep(.0,.016+min(.052,width),abs(split));
		float glint=1.-smoothstep(.0,.014+min(.045,width),abs(split-.035));
		float grit=sin(57.*q.x-13.*layer+sin(37.*q.y))*cos(46.*q.y+24.*layer);
		float seam=sin(77.*layer+1.46*sin(34.*q.x+29.*q.y));
		float height=dust*(.62*grit+.38*seam)+vein*(.27*glint-.83*pocket);
		vec3 slope=dFdx(VERTEX)*dFdx(height)+dFdy(VERTEX)*dFdy(height);
		slope-=n*dot(n,slope);
		n=normalize(n-.078*slope/max(.0001,length(fwidth(VERTEX))));
		vec3 base=mix(stock.rgb,dye*(vec3(.16)+stock.rgb*1.38),stock.a);
		float iron=sin(9.*q.x-6.*q.y+15.*warp)*cos(11.*q.z-2.*q.y);
		base*=1.+iron*vec3(.16,.11,.058)+.104*height-.28*vein*pocket;
		ALBEDO=clamp(base+vec3(.092,.072,.05)*vein*glint,vec3(.002),vec3(.96));
		METALLIC=finish.x;
		ROUGHNESS=clamp(finish.y-.093*vein*glint-.053*height,.57,1.);
		SPECULAR=.25;
		// 受术染色的亮边保留在抛起的剪影上。普通土石不出现金属白边。
		float rim=1.-clamp(abs(dot(VIEW,n)),0.,1.);
		EMISSION=base*.045+dye*(.032+.112*stock.a)*rim*rim*rim;
	} else {
		float edge=pow(1.-clamp(abs(dot(VIEW,n)),0.,1.),3.);
		float metal=clamp(finish.x,0.,1.);
		float polish=clamp(finish.y,.145,.995);
		float weight=clamp(stock.a,0.,1.);
		vec3 base=stock.rgb;
		vec3 tinted=mix(base, dye * (vec3(.21)+base*1.35),weight);
		// Retire the fine, lengthwise machining marks when they drop below a pixel.
		float s=object_p.x*71.+object_p.y*93.+object_p.z*5.5;
		float band=(1.-smoothstep(.17,.52,fwidth(s)))*sin(6.28318*s+.39*sin(object_p.z*27.));
		// Dark tempered steel still takes the sky reflection, but the darkened
		// body and satin finish must survive a sunlit shore or a pale stone road.
		float temper=metal*(1.-smoothstep(.06,.35,max(max(dye.r,dye.g),dye.b)));
		float forged=metal*(1.-smoothstep(.09,.25,dot(base,vec3(.21,.715,.075))));
		vec3 cell=object_p*vec3(37.,41.,18.);
		float ripple=sin(cell.x+cos(cell.z)*2.3)*cos(cell.y+sin(cell.z)*1.9);
		float detail=1.-smoothstep(.6,2.45,length(fwidth(cell)));
		float oxide=detail*ripple*forged;
		float seam=(1.-polish)*metal;
		tinted*=1.-.34*temper;
		ALBEDO=clamp(tinted*(1.+.061*band+.119*oxide),vec3(.002),vec3(.97));
		ROUGHNESS=clamp(polish+.061*band+.12*temper+.036*forged+.086*oxide,.16,1.);
		METALLIC=metal;
		SPECULAR=.43;
		// A narrow reflected glint on polished edges keeps the silhouette at RTS scale.
		EMISSION=tinted*(.032+.17*weight)+edge*(dye*(.09+.26*weight)+vec3(.19,.21,.24)*seam*(1.-.74*forged));
	}
	NORMAL=n;
	ALPHA=clamp(accent.a,0.,1.);
}
