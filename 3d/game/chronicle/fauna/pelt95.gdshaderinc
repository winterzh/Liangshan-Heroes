uniform sampler2D comb : repeat_enable, filter_linear_mipmap;
uniform sampler2D hide : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color=vec3(.69,.225,.154);
uniform vec3 bay=vec3(1.);
uniform float pale=0.;
uniform float rain=0.;
uniform float aura=0.;
uniform bool field=false;
uniform int hero_form=0; // 1 Zhu Tong, 2 Yan Shun. Zero keeps the stock pelt.
uniform int summon_mark=0; // 与 body.gd 的 Mark 同序，只在召唤兽上启用。
varying flat int surface;
varying vec2 tc;
void vertex(){
#ifdef WIND_PELT
	gallop_position=VERTEX;
#endif
	surface=int(floor(UV.x));
	tc=vec2((fract(UV.x)-.055)/.89,UV.y);
}

// Ink-gold and spirit summons keep the original high-contrast heraldic bars.
float tiger_stripes(vec2 p,vec2 nap){
	float f=p.x;
	float h=p.y;
	float turn=sin(7.8*f-5.1*h);
	float sweep=f*45.7+turn*1.93+1.52*sin(10.7*h-4.1*f);
	sweep+=.84*sin(16.3*f+7.6*h)+.31*sin(37.7*f-14.*h);
	sweep+=.13*sin(46.*h-13.*f)+nap.x*1.32+nap.y*1.09;
	float aa=clamp(.49*fwidth(sweep),.12,1.3);
	float curl=sin(f*14.1+11.3*h);
	float tip=smoothstep(.444,.698,h+.083*curl+.047*turn);
	float width=.874-.363*tip+.189*sin(23.5*f+3.6*h)+.089*curl;
	float trunk=smoothstep(width-aa-.159,width+aa+.086,cos(sweep));
	float fork=smoothstep(.06,.94,cos(8.6*h+6.21*f));
	float spur=smoothstep(.859-aa*.52,.936+aa*.53,cos(sweep-1.12-1.03*fork));
	float flank=max(trunk,spur*fork)*tip*(1.-smoothstep(.661,.792,f));
	// Filter down to the mean stripe coverage as the torso recedes.
	flank=mix(flank,.335*tip*(1.-smoothstep(.661,.792,f)),smoothstep(.82,1.29,aa));
	float rings=40.7*h+f*7.3+sin(f*23.7)+nap.y;
	float leg=smoothstep(.36,.884,cos(rings))*smoothstep(.12,.256,h)*(1.-smoothstep(.354,.52,h));
	float cheek=smoothstep(.37,.868,cos(f*34.7+52.6*h+sin(h*14.)+nap.y));
	cheek*=smoothstep(.659,.747,f)*(1.-smoothstep(.856,.971,f))*(1.-smoothstep(.877,.948,h));
	float brow=smoothstep(.435,.869,cos(h*87.+2.67*sin(f*19.)+nap.y));
	brow*=smoothstep(.91,.996,h)*smoothstep(.686,.792,f);
	return max(max(flank,.82*leg),max(.89*cheek,.69*brow));
}

float tiger_lock(float distance_m,float width,float blur){
	return 1.-smoothstep(width-blur,width+blur,abs(distance_m));
}

vec2 tiger_comb(vec2 p,float transverse,vec2 body){
	float head=smoothstep(.72,.901,p.x)*smoothstep(.688,.795,p.y)*(1.-step(.99,transverse));
	float x=(transverse-.5)/1.8;
	vec2 face=vec2(1.16*(p.y-p.x),4.12*x+.12*sin(9.*p.y+4.*p.x));
	return mix(body,face,head);
}

// The medial tuft divides as it travels up the forehead. Uneven, swept
// branches die out above the temple instead of closing around the white brow.
float tiger_head(vec2 p,float x,vec2 nap,float pixel){
	float f=p.x;
	float h=p.y;
	float u=abs(x);
	float blur=clamp(.0026+.52*pixel,.003,.017);
	float d=.742*(h-.898)+.671*(1.024-f)+.008*nap.x+.005*nap.y;
	float arc=.004*sin(48.*x)+.003*sin(82.*x+1.77);
	float low=.029+.433*u+.009*sin(59.*u)+arc;
	float mid=.083+.301*u+.009*sin(67.*u-.48)-arc;
	float top=.144+.158*u+.013*sin(49.*u+1.42)+arc;
	float central=abs(x+.003*sin(64.*d)+.004*nap.y);
	float fork=.027*smoothstep(.073,.186,d);
	float stem=tiger_lock(central-fork,.011+.003*sin(37.*d),blur);
	stem*=smoothstep(-.01,.037,d)*(1.-smoothstep(.157,.217,d));
	float wing=tiger_lock(d-low,.012-.048*u,blur)*(1.-smoothstep(.062,.134,u));
	float split=tiger_lock(d-mid,.009+.006*sin(27.*u),blur)*(1.-smoothstep(.092,.171,u));
	float crest=tiger_lock(d-top,.012+.004*sin(48.*x+.6),blur)*(1.-smoothstep(.085,.161,u));
	float crown=max(max(wing,split),max(stem,crest))*smoothstep(.897,.926,h);
	// Curved temple, cheek and jaw sweeps wrap from the outer canthus around
	// the zygomatic arch. Their roots stay in front of the overlapping ruff.
	float cheek=.78*(1.023-f)+.63*(u-.095);
	float hook=.018*smoothstep(.004,.056,cheek)-.031*smoothstep(.067,.129,cheek)
		+.061*smoothstep(.119,.217,cheek);
	float level=h+.009*nap.x+.005*nap.y+.003*sin(49.*x);
	float temple=tiger_lock(level-.878-.88*hook-.034*smoothstep(.103,.163,cheek),.013,blur);
	temple*=smoothstep(.028,.088,cheek);
	float sweep=tiger_lock(level-.817-hook-.006*sin(43.*cheek),.010+.006*smoothstep(.03,.09,cheek),blur);
	sweep*=smoothstep(-.022,.051,cheek);
	float chin=tiger_lock(level-.761-.71*hook+.007*sin(62.*cheek),.011,blur);
	chin*=smoothstep(.028,.104,cheek)*(1.-smoothstep(.135,.202,cheek));
	float side=max(temple,max(sweep,chin))*smoothstep(.813,.896,f)*smoothstep(.066,.112,u);
	float marks=max(crown,side);
	// At tactical scale, filter the fork into a small dark patch above the
	// eyes. A sub-pixel line must not wink on and off in a running animation.
	float mass=.38*smoothstep(.896,.953,h)*(1.-smoothstep(.054,.154,u));
	mass+=.22*smoothstep(.082,.155,u)*(1.-smoothstep(.037,.091,abs(h-.836)));
	return mix(marks,mass,smoothstep(.013,.042,pixel))*smoothstep(.751,.848,f);
}

// stock.Sculpt bakes forward and vertical metres into UV and the transverse
// rest coordinate into vertex alpha. Older pelts and separate digits have 1.
float tiger_pelt(vec2 p,vec2 nap,vec4 pigment){
	float f=p.x;
	float h=p.y;
	float pixel=max(fwidth(f),fwidth(h));
	float x=(pigment.a-.5)/1.8;
	float head_pixel=max(pixel,fwidth(x));
	float pale_fur=smoothstep(.48,.76,pigment.g/max(.04,pigment.r));
	float down=clamp((.908-h)*2.61,.0,1.12);
	float turn=1.01*smoothstep(.184,.577,f)+.96*smoothstep(-.61,-.29,f)-1.09;
	float sweep=6.87*f+.173*sin(9.7*f+.38)+.059*sin(22.6*f+1.12);
	sweep+=turn*down*down+.19*sin(12.4*h-3.51*f)+.119*sin(16.3*f+11.7*h);
	sweep+=.198*down*sin(14.81*f+1.48)+.062*sin(24.*h+10.*f);
	// The warmer ribs and the chestnut crest move the stripe off the sagittal
	// plane. Keep noise out of the width derivative to avoid a flickering edge.
	sweep+=.32*(pigment.r-.52)+.026*sin(41.*h-4.1*f);
	float footprint=fwidth(sweep);
	float aa=clamp(.45*footprint,.017,.14);
	sweep+=.089*nap.x+.046*nap.y;
	float rib=floor(sweep+.5);
	float d=sweep-rib;
	vec3 seed=fract(rib*vec3(.382,.693,.271)+vec3(.23,.42,.078));
	float end=.373+.239*seed.x;
	float tip=smoothstep(end,end+.116+.058*seed.z,h+.026*sin(24.7*f));
	float root=smoothstep(.59,.916,h+.038*sin(18.8*f));
	float width=(.056+.11*seed.y+.058*root+.036*sin(24.*h+9.*f))*tip;
	float trunk=1.-smoothstep(width-aa-.026,width+aa+.017,abs(d));
	// Some branches split on the way down, others rejoin before the belly.
	float join=smoothstep(.518,.886,h);
	float gap=mix(join,1.-join,step(.48,seed.z));
	float split=(.064+.286*gap+.027*sin(39.*h+rib))*sign(seed.y-.52);
	float taper=1.-smoothstep(.068,.253,abs(h-.598-.16*seed.y));
	float fork=(.081+.024*seed.x)*taper;
	float spur=(1.-smoothstep(fork-aa,fork+aa,abs(d-split)))*taper;
	float flank=max(trunk,spur*smoothstep(.098,.497,seed.x))*tip;
	flank=mix(flank,.303*tip,smoothstep(.25,.74,footprint));
	flank*=1.-smoothstep(.663,.791,f);
	if(f>.751 && h>.67 && pigment.a<.99){
		return max(flank,tiger_head(p,x,nap,head_pixel));
	}
	// Short tilted hooks above the wrist and hock. Keep the paws clear.
	float band=6.53*h+.74*f+.218*sin(11.6*f)+.077*sin(29.*f+12.*h)+nap.y*.099;
	float leg=1.-smoothstep(.054-aa,.145+aa,abs(fract(band+.5)-.5));
	leg*=smoothstep(.162,.294,h)*(1.-smoothstep(.366,.533,h));
	leg*=.45+.48*smoothstep(-.63,.71,sin(21.*f+11.*h));
	float detail=leg*(1.-smoothstep(.029,.083,pixel));
	return max(flank,detail)*mix(1.,.43,pale_fur);
}

vec3 leopard_seed(vec3 cell){
	vec3 s=fract(cell*vec3(.1031,.103,.0973)+.137);
	s+=dot(s,s.yzx+33.33);
	return fract((s.xxy+s.yzz)*s.zyx);
}

// 肋侧沿胸廓展开。每个环斑从四邻中取最近的偏心点，由断开的弧和棕色斑心组成。
// 第一通道给黑毛，第二通道给斑心。不对离散编号求导，远处按实际像素覆盖滤去开口。
vec2 leopard_flank(vec2 q,float footprint,vec2 nap){
	if(footprint>=.736){return vec2(.184,.102);}
	vec2 cell=floor(q);
	vec2 local=fract(q);
	float nearest=8.;
	vec2 v=vec2(.0);
	vec3 seed=vec3(.0);
	for(int j=0;j<2;j++){
		for(int i=0;i<2;i++){
			vec2 k=vec2(float(i),float(j));
			vec3 s=leopard_seed(vec3(cell+k,7.16));
			vec2 delta=local-k-.59*(s.xy-.5);
			float dist=dot(delta,delta)/(1.+.87*s.z);
			if(dist<nearest){
				nearest=dist;
				v=delta;
				seed=s;
			}
		}
	}
	vec2 axis=seed.xy-vec2(.493,.571);
	axis=dot(axis,axis)<.00001?vec2(1.,.0):normalize(axis);
	vec2 d=vec2(dot(v,axis),dot(v,vec2(-axis.y,axis.x)));
	d*=vec2(.867+.33*seed.y,1.15-.28*seed.y);
	float r=length(d);
	vec2 ray=d/max(.001,r);
	float pair=2.*ray.x*ray.y;
	float petals=ray.x*(4.*ray.x*ray.x-3.);
	float outer=.246+.185*seed.z+.028*pair+.025*petals+.046*nap.x;
	float inner=outer*(.46+.176*seed.y+.109*pair)-.015*petals;
	float aa=clamp(.021+.47*footprint,.024,.155);
	float coat=1.-smoothstep(outer-aa,outer+aa,r);
	float hollow=1.-smoothstep(inner-aa,inner+aa,r+.038*ray.y);
	hollow*=smoothstep(.05,.32,seed.z);
	// Scalloped groups of two or three marks, open towards different sides.
	float opening=.29+.53*seed.x;
	float gap=smoothstep(opening-.117-aa,opening+.089+aa,ray.y+.248*pair);
	float broken=smoothstep(-.824-aa,-.35+aa,petals+.45*pair+.58*seed.y);
	float arcs=mix(1.,(1.-gap)*broken,smoothstep(.113,.367,seed.z));
	vec2 pigment=vec2(coat*(1.-hollow)*arcs,coat*hollow);
	return mix(pigment,vec2(.184,.102),smoothstep(.214,.736,footprint));
}

// 头部、脊背和四肢的小实斑取静态三维切面，避免同一条纹穿过整个额头。
float leopard_spots(vec3 q,float footprint,vec2 nap){
	if(footprint>=.59){return .104;}
	vec3 seed=leopard_seed(floor(q));
	vec3 d=fract(q)-.5+.244*(seed.yzx-.5);
	d.x+=.29*(seed.z-.5)*d.y;
	float r=length(d*vec3(.974+.161*seed.y,1.068-.16*seed.z,1.));
	float radius=.218+.133*seed.x+.059*nap.y;
	float aa=clamp(.026+.45*footprint,.03,.159);
	float ink=1.-smoothstep(radius-aa,radius+aa,r);
	return mix(ink,.104,smoothstep(.201,.59,footprint));
}

vec2 leopard_rosettes(vec2 p,float transverse,vec2 nap){
	float f=p.x;
	float h=p.y;
	float x=transverse<.99?(transverse-.5)/1.8:.0;
	float u=abs(x);
	float head=smoothstep(.587,.832,f)*smoothstep(.559,.758,h);
	float ridge=smoothstep(.713,.869,h)*(1.-smoothstep(.079,.171,u));
	float limb=(1.-smoothstep(.352,.569,h))*smoothstep(.17,.362,abs(f));
	float fine=max(head,max(ridge,limb));
	// 胸廓接缝在腹白正中，额头用原始颅骨坐标，跟随收短后的口鼻一起变形。
	float wrap=.212*sign(x)*atan(u+.00001,h-.651-.024*sin(4.8*f));
	vec2 q=vec2(8.64*f,9.61*wrap);
	q+=.217*sin(q.yx*1.17+q*.73)+.108*sin(q*1.83-q.yx*.86);
	q=vec2(.91*q.x-.414*q.y,.414*q.x+.91*q.y);
	vec2 filter_size=fwidth(q);
	float footprint=max(filter_size.x,filter_size.y);
	q+=.078*nap;
	vec3 rest=vec3(f-.722,x,h-.864);
	vec3 s=vec3(dot(rest,vec3(.8,.48,-.36)),dot(rest,vec3(-.6,.64,-.48)),
		dot(rest,vec3(.0,.6,.8)));
	s*=15.8+11.8*head+3.1*limb;
	s+=.127*sin(1.47*s.yzx+.803*s.zxy)+vec3(1.46,.77,3.02);
	vec3 spread=fwidth(s);
	float px=max(spread.x,max(spread.y,spread.z));
	vec2 marks=vec2(.0);
	if(fine<1.){
		marks=leopard_flank(q,footprint,nap);
		marks*=max(smoothstep(.009,.074,u),smoothstep(.586,.684,h));
	}
	if(fine>.0){
		float dots=leopard_spots(s,px,nap);
		// Leave the eye rim, bridge of the nose, whisker pads and toes clear.
		float eye=length(vec3((u-.092)/.072,(f-1.005)/.073,(h-.884)/.05));
		float snout=smoothstep(.983,1.064,f)*(1.-smoothstep(.843,.911,h));
		dots*=smoothstep(.61,1.24,eye)*(1.-snout)*smoothstep(.079,.183,h);
		marks=mix(marks,vec2(dots,.0),fine);
	}
	return marks;
}

// long.hide gives every overlapping scale a local UV and a baked value ramp.
// The snout, limbs and whiskers share GOLD with them in the original mesh.
vec3 dragon_scales(vec3 pigment,vec2 st,vec3 grain){
	float ratio=pigment.g/max(.01,pigment.r);
	float belly=smoothstep(.485,.596,ratio);
	float head=smoothstep(.336,.415,ratio)*(1.-belly);
	float wisp=1.-smoothstep(.007,.026,length(pigment-vec3(.5841,.3185,.0908)));
	float split=1.-smoothstep(.005,.018,length(pigment-vec3(.3763,.1022,.0116)));
	float ridge=4.*st.x*(1.-st.x);
	float lip=st.y+.238*(1.-ridge);
	float edge=smoothstep(.67,.953,lip)*(1.-smoothstep(.963,1.16,lip));
	float overlap=smoothstep(.025,.42,st.y)*smoothstep(.0,.47,ridge);
	float luster=clamp((pigment.r-.097)*2.3+grain.r*.434+.098*overlap,.0,1.);
	vec3 jade=mix(vec3(.007,.024,.038),vec3(.031,.193,.173),luster);
	jade*=.663+.337*overlap;
	jade+=vec3(.027,.099,.083)*edge*(.474+ridge*.526);
	jade=mix(jade,vec3(.006,.025,.03),split);
	vec3 pearl=mix(vec3(.137,.223,.186),vec3(.593,.638,.461),smoothstep(.394,.96,pigment.r));
	vec3 scales=mix(jade,pearl*(.813+.187*overlap),belly);
	vec3 muzzle=mix(vec3(.011,.052,.064),vec3(.043,.185,.161),clamp(st.y+grain.b*.39,.0,1.));
	scales=mix(scales,muzzle,head);
	vec3 gold=mix(vec3(.614,.263,.039),vec3(1.,.729,.268),smoothstep(.08,.93,st.y));
	return mix(scales,gold,wisp)*(1.+grain.g*.28);
}

void fragment(){
#ifdef WIND_PELT
	float swept=.0;
	if (abs(gust_hide)>.001) {
		float s=gust_boundary(gallop_position,gust_hide);
		if(s<0.){discard;}
		swept=(1.-smoothstep(.0,.108,s))*smoothstep(.0,.157,abs(gust_hide));
	}
#endif
	// A skinned flank can curve past the view tangent while its triangle
	// is still visible. Preserve the tangent component so the underside
	// cannot suddenly pick up the key light as the camera or leg moves.
	float facing=dot(NORMAL,VIEW);
	if(surface==1 || surface==11 || surface==12){
		NORMAL+=VIEW*(2.*max(-facing,0.));
	}else if(facing<0.){
		NORMAL=-NORMAL;
	}
	vec3 base=COLOR.rgb;
	float rough=.726;
	float reflectance=.214;
	float coat=0.;
	float damp=.164;
	if(hero_form==1 && (surface==1 || surface==3 || surface==4)){
		vec2 st=vec2(tc.x,1.-tc.y);
		vec3 grain=texture(comb,st*vec2(.429,.361)+base.rg*.86).rgb-.5;
		if(surface==4){
			base=dragon_scales(base,st,grain);
		}else{
			// Dark, pebbled nose leather and lighter scales on the ankles.
			base=surface==3?vec3(.013,.043,.044):vec3(.048,.138,.13);
			base*=.742+.408*st.y+.31*grain.b;
		}
		rough=.612+.122*grain.r-.064*st.y;
		reflectance=.242;
		damp=.105;
		NORMAL_MAP=vec3(.5+grain.gb*.235,1.);
		NORMAL_MAP_DEPTH=.54;
	}else if(hero_form==1 && (surface==2 || surface==9)){
		float along=1.-tc.y;
		// The tubes run from root to tip in Blender V. Keep the original
		// variation between locks and the dark eyelids and nostrils.
		vec3 strand=texture(hide,vec2(tc.y*.564,tc.x*.42)).rgb-.5;
		if(surface==2){
			float hair=smoothstep(.021,.069,base.r-2.*base.g);
			// The mouth lining and the brow core use unmodulated #803524.
			hair*=smoothstep(.0038,.006,length(base-vec3(.2159,.0356,.0176)));
			float glint=clamp(.141+along*.78+(base.r-.17)*.914+strand.b*.413,.0,1.);
			vec3 ochre=mix(vec3(.184,.043,.009),vec3(.947,.433,.064),glint);
			ochre=mix(ochre,vec3(1.,.76,.296),smoothstep(.651,1.,glint));
			base=mix(base*.608,ochre,hair);
			rough=.754+.136*strand.b;
			coat=.479*hair;
		}else{
			float horn=1.-smoothstep(.175,.308,base.b);
			vec3 amber=mix(vec3(.252,.103,.035),vec3(.955,.75,.39),smoothstep(.0,.808,along));
			base=mix(base,amber,horn);
			rough=.568;
		}
		base*=1.+.39*strand.b;
		NORMAL_MAP=vec3(.5+strand.gr*.326,1.);
		NORMAL_MAP_DEPTH=.592;
	}else if(hero_form==2 && (surface==12 || surface==2)){
		vec2 p=vec2(tc.x*2.31-1.,(1.-tc.y)/.843);
		// The coat sweeps back from the shoulder, then down the legs.
		vec2 flow=vec2(p.x*1.32,p.y*.718-.069*p.x+.026*sin(p.x*6.7+p.y*3.));
		vec2 leg_flow=vec2(-p.y*1.65,p.x*.91+.021*sin(p.y*9.3));
		flow=surface==2?vec2(tc.y*.594,tc.x*.427):mix(leg_flow,flow,smoothstep(.335,.522,p.y));
		if(surface==12){
			flow=tiger_comb(p,COLOR.a,flow*vec2(1.36,4.32))/vec2(1.36,4.32);
		}
		vec3 tufts=texture(comb,flow*vec2(1.36,4.32)).rgb-.5;
		vec3 fur=texture(hide,flow+tufts.rg*vec2(.017,.0036)).rgb-.5;
		float honey=smoothstep(.217,.604,(base.r-base.g)/max(.05,base.r));
		base*=mix(vec3(.989,.99,1.),vec3(.972,.96,.801),honey);
		if(surface==12){
			float marks=tiger_pelt(p,vec2(tufts.g,fur.b+tufts.r),vec4(base,COLOR.a));
			vec3 umber=mix(vec3(.119,.049,.017),vec3(.019,.012,.01),smoothstep(.27,.962,marks));
			base=mix(base,umber,marks*(.941+.073*tufts.g));
		}
		base*=1.+.34*tufts.r+.465*tufts.g+.721*fur.b;
		rough=.857+.137*fur.b;
		reflectance=.156;
		coat=.592;
		damp=.105;
		NORMAL_MAP=vec3(.5+fur.rg*.369+tufts.gb*.18,1.);
		NORMAL_MAP_DEPTH=.786;
	}else if(surface==11){
		base=mix(base*bay,vec3(.674,.605,.484),pale*smoothstep(.026,.112,base.r));
		coat=.32;
		rough=.577;
		reflectance=.28;
	}else if(surface==12 && summon_mark!=0){
		vec2 p=vec2(tc.x*2.31-1.,(1.-tc.y)/.843);
		vec3 nap=texture(comb,tc*vec2(4.37,1.04)).rgb-.5;
		float honey=smoothstep(.16,.64,base.r+.08*nap.g);
		float pale_fur=smoothstep(.47,.72,base.g/max(.04,base.r));
		float liner=smoothstep(.025,.169,base.r);
		vec3 cream=vec3(.832,.698,.494);
		vec3 ink=vec3(.012,.009,.008);
		if(summon_mark==2){
			vec2 flow=tiger_comb(p,COLOR.a,vec2(1.27*p.x,3.62*p.y-.39*p.x));
			nap=texture(comb,flow).rgb-.5;
			vec2 marks=leopard_rosettes(p,COLOR.a,nap.gr);
			vec3 sand=mix(vec3(.236,.081,.021),vec3(.591,.284,.068),honey);
			sand*=1.+.21*nap.r-.085*smoothstep(.692,.921,p.y);
			sand=mix(sand,sand*vec3(.707,.551,.458),marks.y);
			vec3 buff=mix(sand,vec3(.753,.614,.422),pale_fur);
			vec3 umber=mix(vec3(.056,.026,.009),ink,smoothstep(.43,.95,marks.x));
			base=mix(buff,umber,marks.x*(.966-.39*pale_fur));
			reflectance=.163;
			damp=.109;
		}else{
			float bar=tiger_stripes(p,nap.rg);
			if(summon_mark==1){
				vec3 dark=mix(vec3(.014,.011,.012),vec3(.085,.044,.018),honey);
				vec3 gilt=mix(vec3(.429,.164,.019),vec3(.925,.558,.119),honey);
				base=mix(mix(dark,gilt,bar),cream*.78,pale_fur*.89);
			}else{
				// 靛青底毛衬旧铜。只在纹内窄缝透青光，腹部保留偏灰的浅色绒毛。
				vec3 shade=mix(vec3(.009,.008,.019),vec3(.039,.033,.092),honey);
				float band=bar*(.69+.23*honey+.14*nap.r);
				vec3 cloud=mix(vec3(.093,.138,.225),vec3(.267,.412,.424),honey);
				base=mix(shade,cloud,band);
				base=mix(base,vec3(.325,.335,.411),pale_fur*.89);
				float seam=smoothstep(.51,.98,bar)*liner*(.32+.68*honey);
				EMISSION=seam*vec3(.017,.099,.153);
			}
		}
		base=mix(ink,base,liner)*(1.+.34*nap.g);
		coat=.52;
		rough=.786;
	}else if(surface==12){
		vec2 p=vec2(tc.x*2.31-1.,(1.-tc.y)/.843);
		// Stretch the existing grain along the guard hairs and rotate it down
		// the limbs. Its mip chain also filters the fine outline of the stripes.
		vec2 body=vec2(1.17*p.x,4.19*p.y-.48*p.x+.096*sin(7.*p.x+3.*p.y));
		vec2 legs=vec2(-1.68*p.y,3.91*p.x+.17*sin(7.4*p.y));
		vec2 flow=mix(legs,body,smoothstep(.28,.529,p.y));
		vec3 nap=texture(comb,tiger_comb(p,COLOR.a,flow)).rgb-.5;
		float mask=tiger_pelt(p,nap.gr,COLOR);
		float flank=smoothstep(.181,.769,p.y);
		vec3 ginger=base*mix(vec3(.877,.892,.9),vec3(.77,.787,.765),flank);
		vec3 soot=mix(vec3(.091,.039,.015),vec3(.015,.01,.008),smoothstep(.24,.94,mask));
		base=mix(ginger,soot,mask*(.947+.072*nap.g))*(1.+.192*nap.r+.381*nap.g);
		coat=.392;
		rough=.871+.084*nap.g;
		reflectance=.143;
		damp=.104;
	}else if(surface==13 && summon_mark==0){
		// A tiger tail has a longitudinal UV, independent of the shoulder
		// projection. Follow the tip through all LODs, varying successive rings.
		float t=1.-tc.y;
		vec3 nap=texture(comb,vec2(t*1.23,tc.x)).rgb-.5;
		float phase=6.*t+.094*sin(12.7*t)+.036*sin(31.4*t);
		float footprint=fwidth(phase);
		float aa=clamp(.47*footprint,.021,.18);
		float width=.192+.041*sin(18.*t+.7)+.066*t;
		float d=fract(phase+.5+.078*nap.g+.037*nap.r)-.5;
		float ring=tiger_lock(d,width,aa+.019);
		ring=mix(ring,.45,smoothstep(.29,.82,footprint));
		ring=max(ring,smoothstep(.921,.973,t));
		vec3 ochre=mix(vec3(.449,.164,.035),vec3(.673,.363,.101),t);
		base=mix(ochre,vec3(.021,.013,.009),ring)*(1.+.28*nap.r+.49*nap.g);
		// Both end caps use generic UVs. Their solid dark dye and abrupt UV
		// slope distinguish them from the thin mid-tail rings in a distant view.
		float cap=(1.-smoothstep(.019,.036,COLOR.r))*smoothstep(.018,.08,fwidth(t));
		base=mix(base,vec3(.021,.013,.009),cap);
		rough=.867+.087*nap.g;
		reflectance=.154;
		damp=.104;
		coat=.411;
	}else if(surface==1 || surface==2 || surface==13){
		coat=surface==1?.384:.535;
		rough=surface==1?.747:.645;
		if(summon_mark==1){
			base*=mix(vec3(.77,.83,.97),vec3(.92,.72,.49),smoothstep(.033,.389,base.r));
		}else if(summon_mark==3){
			base=mix(vec3(.012,.011,.031),vec3(.218,.245,.319),smoothstep(.016,.61,base.r));
			rough=.819;
		}
	}else if(surface==3){
		rough=.574;
	}else if(surface==4 || surface==5){
		METALLIC=surface==4?.59:.383;
		rough=surface==4?.477:.589;
		if(summon_mark==3 && surface==4){
			vec3 oxide=vec3(.043,.111,.103);
			float verdigris=smoothstep(.13,.35,base.g-base.r*.53);
			base=mix(base*vec3(.801,.651,.515),oxide,verdigris*.67);
			rough=.516+.209*verdigris;
		}
		if(surface==5){
			base=max(base,vec3(.061,.064,.073));
			EMISSION=base*.122;
		}
		reflectance=.348;
	}else if(surface==6){
		base=dye*clamp(.186+base.r*1.87,.236,.923);
		rough=.853;
		coat=.218;
	}else if(surface==8){
		reflectance=.507;
		rough=.211;
		if(summon_mark==3){
			float iris=smoothstep(.11,.383,base.r);
			base=mix(base,vec3(.055,.449,.536),iris);
			EMISSION=vec3(.036,.691,.846)*iris;
		}
	}else if(surface==9){
		rough=.476;
	}else if(surface==10){
		EMISSION=base*1.32;
	}
	if(!field && hero_form==0){
		vec3 fiber=texture(comb,tc*vec2(7.68,1.576)).rgb;
		vec3 fleck=texture(hide,tc*vec2(2.63,4.12)).rgb;
		float dullness=fiber.r-.5;
		float grain=fleck.r-.47;
		float amp=surface==12?.423:((surface==1 || surface==11)?.289:.208);
		base*=1.+amp*dullness+.176*grain;
		rough+=.11*dullness+.098*grain;
		NORMAL_MAP=vec3(.5+(.5-fiber.g)*amp,.5+(.5-fiber.b)*.189,1.);
		NORMAL_MAP_DEPTH=surface==8?.076:(surface==12?.94:.71);
	}
	if(coat>.0){
		float grazing=pow(1.-abs(dot(NORMAL,VIEW)),3.);
		base+=vec3(.092,.073,.054)*grazing*coat;
		BACKLIGHT=base*.227*coat;
	}
	ALBEDO=base*(1.-rain*.199)*.766;
	SPECULAR=reflectance+rain*.139;
	ROUGHNESS=clamp(rough-damp*rain,.146,.974);
	if(aura>.0){
		vec3 rim=summon_mark==3?vec3(.104,.211,.384):vec3(.13,.336,.491);
		EMISSION+=aura*rim*pow(1.-abs(dot(NORMAL,VIEW)),2.4);
	}
#ifdef WIND_PELT
	EMISSION+=vec3(1.46,.718,.169)*swept;
#endif
}
