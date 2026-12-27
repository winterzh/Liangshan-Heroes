shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// 低频氧化与高频锤点用战场已有的两份材质。局部坐标锁在金属上，随摆动换光。
uniform sampler2D pits : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 rest;
varying vec3 facet;
varying flat vec4 cast;
varying flat float alloy;
varying flat float hanging;

void vertex() {
	cast = INSTANCE_CUSTOM;
	hanging = step(1.5,cast.x);
	cast.x -= 2.0*hanging;
	alloy = floor(UV.x);
	rest = VERTEX;
	facet = NORMAL;
	if (alloy == 4.) {
		// 舌尖相对钟钮的行程大，舌根保持在钟肩内。
		float a = mix(sin(10.9*cast.x+cast.w*4.)*.238,.459,cast.y);
		mat2 swing = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xy = swing*(VERTEX.xy-vec2(.0,.617))+vec2(.0,.617);
		NORMAL.xy = swing*NORMAL.xy;
	} else if (alloy == 9. && cast.y>.0) {
		// 浅渠飞沫共用碎片批次，落水即止。
		vec3 bead = vec3(.86,1.164,.468);
		VERTEX *= bead;
		NORMAL = normalize(NORMAL/bead);
	} else if (alloy == 10. && cast.y>.0) {
		// 钟舌击壁后，六枚莲瓣沿各自下缘翻开。取消埋设时不翻瓣。
		float open = smoothstep(.0,.49,cast.z);
		float a = open*1.24;
		vec2 spoke = normalize(rest.xz);
		mat2 hinge = mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
		vec2 pivot = vec2(.363,.207);
		vec2 wing = pivot + hinge*(vec2(length(rest.xz),rest.y)-pivot);
		VERTEX.xz = spoke*(wing.x+.166*cast.z);
		VERTEX.y = wing.y+.136*open;
		float normal_r = dot(NORMAL.xz,spoke);
		vec2 turn = hinge*vec2(normal_r,NORMAL.y);
		NORMAL.xz += spoke*(turn.x-normal_r);
		NORMAL.y = turn.y;
	} else if (alloy == 11.) {
		// 结固定在兽钮上。两束丝尾稍迟于重钟转向，暂停时保持原状。
		float wave = 9.4*cast.x+cast.w*1.52-2.9*UV.y;
		VERTEX.xz += UV.y*UV.y*(vec2(.049*cos(wave),.034*sin(wave))+vec2(.04,.03)*cast.y);
		VERTEX.y += UV.y*cast.y*.051;
	} else if (alloy >= 12. && alloy <= 14. && cast.y>.0) {
		// 霹雳钉的四刃在钉帽下张开，脱离钉杆后沿原纹路烧尽。
		vec2 spoke = normalize(rest.xz);
		float spread = smoothstep(.0,.54,cast.z);
		VERTEX.xz += spoke*spread*(.205+.63*(1.04-rest.y));
		VERTEX.y += spread*(1.03-rest.y)*.59;
	}
}

void fragment() {
	// 翻开的薄瓣两面都能照亮。兼容已在背面反转法线的渲染路径。
	if (dot(NORMAL,VIEW)<.0) NORMAL = -NORMAL;
	bool splinter = alloy == 9.;
	bool spray = splinter && cast.y>.0;
	bool pin = splinter ? cast.w>.5 : ((alloy>=6. && alloy<9.) || alloy>=12.);
	vec3 a = abs(facet);
	vec2 plate = a.y>=a.x && a.y>=a.z ? rest.xz : (a.x>a.z ? rest.zy : rest.xy);
	vec4 dents = texture(pits,plate*3.3+cast.w*.84)-.5;
	vec4 stain = texture(grain,rest.xy*.521+rest.z*vec2(.34,-.21)+cast.w*1.11)-.5;
	vec2 tooth = dents.rg*.51+stain.rg*.18;
	vec3 slope = a.y>=a.x && a.y>=a.z ? vec3(tooth.x,.0,tooth.y) : (a.x>a.z ? vec3(.0,tooth.y,tooth.x) : vec3(tooth,.0));
	vec3 tangent = (VIEW_MATRIX*MODEL_MATRIX*vec4(slope,.0)).xyz/max(.08,length(MODEL_MATRIX[0].xyz));
	NORMAL = normalize(NORMAL+tangent);
	NORMAL = normalize(NORMAL+VIEW*max(.0,.066-dot(NORMAL,VIEW)));
	float charge = cast.x;
	float blow = splinter ? .0 : cast.y;
	float burn = abs(cast.z);
	float heat = .23+.77*charge;
	float wear = clamp(.448+.61*stain.g+.48*stain.b+.49*dents.b+.23*stain.a,.0,1.);
	float rim = 1.-clamp(dot(normalize(VIEW),normalize(NORMAL)),.0,1.);
	float glint = smoothstep(.28,.9,rim);
	vec3 gilt = vec3(1.05,.467,.08);
	vec3 frost = vec3(.113,.529,1.41);
	vec3 ink = COLOR.rgb;
	float metal = .612;
	float rough = .383;
	float shine = .08;
	float glow = .0;
	if (alloy == .0) {
		// 青锈积在腰腹背光的角落，凸出处露出红铜。
		float seam = 1.-smoothstep(.018,.08,min(abs(rest.y-.49),abs(rest.y-.619)));
		float haze = smoothstep(.292,.71,wear+.144*seam);
		ink = mix(vec3(.194,.071,.016),ink,haze)*(1.-seam*.43);
		rough += haze*.129-.058;
		metal -= haze*.247;
		glow = .047*glint*heat;
	} else if (alloy == 1. || alloy == 10.) {
		ink = mix(ink,vec3(.064,.089,.047),.64*smoothstep(.59,.92,wear));
		shine = .119;
		rough -= .088;
		glow = .016+.032*heat+.071*blow;
		if (alloy == 10.) {
			float side = abs(fract(UV.x)-.5)/.375;
			float ridge = 1.-smoothstep(.02,.21,side);
			float cut = 1.-smoothstep(.04,.17,abs(side-.61));
			float bright = smoothstep(.72,.92,side);
			ink *= .72+.82*ridge-.49*cut+.84*bright;
			glow += (.027+.107*charge)*(bright+ridge);
			if (blow>.0) {
				float peel = smoothstep(.0,.49,burn);
				glow += .107+peel*(.26+.47*ridge+.78*bright);
				burn = smoothstep(.54,.97,burn);
			}
		}
	} else if (alloy == 2. || alloy == 14.) {
		metal = .26;
		rough += .184;
		shine = .02;
	} else if (alloy == 3. || alloy == 4.) {
		float thread = 1.-smoothstep(.035,.137,abs(UV.y-.632));
		float pressure = smoothstep(.614,.974,charge);
		glow = .026+.079*heat*heat+thread*(.076+.441*heat+.772*pressure+1.87*blow)+.57*blow;
		shine = .16;
	} else if (alloy == 5. || alloy == 11.) {
		metal = .02;
		rough = .76;
		shine = .017;
		if (alloy==11.) ink *= .762+.417*smoothstep(.4,.9,fract(UV.x));
	} else if (alloy == 6. || alloy == 7. || alloy == 12. || alloy == 13.) {
		glow = (alloy == 7. || alloy == 13.) ? .027+.073*heat+.13*blow : .009;
		rough -= .08;
		shine = .129;
	} else if (alloy == 8.) {
		float sweep = 1.-smoothstep(.037,.218,abs(rest.y-(.286+1.07*charge)));
		glow = .372+.967*heat+2.45*blow+1.01*sweep;
		shine = .26;
	} else if (spray) {
		ink = vec3(.089,.296,.31);
		metal = .39;
		rough = .171;
		shine = .233;
		glow = .166*heat+.227*glint;
	} else {
		ink *= pin ? vec3(.201,.321,.412) : vec3(.657,.303,.053);
		glow = heat*(.141+.92*charge);
		rough = .247;
	}
	vec3 light = (pin && (!splinter || cast.w<.905)) ? frost : gilt;
	if (spray) light = vec3(.513,1.,1.18);
	// 热锋从受力端爬过实物，沿铸纹吃掉边缘。碎片另有各自的弹道。
	if (burn > .0) {
		float wall = rest.y*.82+.133*stain.b+.31*dents.r;
		float boundary = (wall+.14)-1.39*burn;
		if (boundary < .0) discard;
		if (cast.z<.0) glow *= 1.-burn;
		else glow += 1.51*(1.-smoothstep(.0,.13,boundary));
	}
	vec3 tone = light;
	if (alloy == 3.) tone = mix(vec3(1.06,.355,.032),vec3(1.,.761,.342),.36*heat);
	if (alloy == 8.) tone = mix(light,vec3(1.,.966,.786),.31*heat);
	ink *= .768+.44*wear+.227*dents.b;
	ink += light*shine*glint;
	ALBEDO = ink;
	METALLIC = metal;
	ROUGHNESS = clamp(rough+.15*dents.g+.16*stain.b-.07*glint,.216,.864);
	SPECULAR = .54;
	float height = (mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y;
	float sky = smoothstep(.08,.86,height);
	float horizon = 1.-smoothstep(.01,.246,abs(height-.217));
	vec3 reflected = mix(vec3(.035,.017,.004),vec3(.097,.122,.167),sky);
	reflected += horizon*horizon*vec3(.14,.118,.084);
	EMISSION = tone*(glow+.102*blow+glint*.032)+reflected*metal;
	if (hanging>.5) {
		// 腰线逐步发亮，三次落钟各自熄灭。铜面保留暗部和铜锈。
		float lip = 1.-smoothstep(.016,.108,abs(rest.y-.141));
		float travel = 1.-smoothstep(.0,.157,abs(rest.y-(.94-.86*charge)));
		EMISSION += vec3(1.36,.59,.13)*(.094*glint+lip*.52+travel*.133+.17*blow);
		EMISSION += vec3(.082,.355,.37)*glint*(.3+.46*charge);
	}
}
