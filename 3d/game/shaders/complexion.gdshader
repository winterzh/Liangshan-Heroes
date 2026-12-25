shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley, sss_mode_skin;
#include "res://shaders/prelight.gdshaderinc"
uniform sampler2D pores : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tones : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
// The three close Mengzhou charts store signed slope, pigment and perfusion.
// They already share the real lid and lip coordinates. Do not shift their UV
// a second time with the portrait approximation used for secondary actors.
uniform sampler2D anatomy90 : filter_linear_mipmap_anisotropic,repeat_disable;
uniform int study90=0;
uniform vec3 socket92=vec3(33.1,105.98,.104);
uniform vec4 lived91=vec4(0.); // sun, age, beard, grey
uniform float age=1.0;
uniform int persona=0;
uniform vec4 anchor=vec4(378.,266.,3.02,110.);
uniform vec4 contour=vec4(65.,414.,497.,618.);
uniform float wash=1.;
varying vec2 skin_uv;
varying vec2 chart;

void vertex(){
	vec2 p=vec2((UV.x-.5)*192.,(1.-UV.y)*234.);
	float z=p.y;
	chart=p;
	float y=mix(contour.w,contour.z,z/44.);
	y=mix(y,mix(contour.z,contour.y,(z-44.)/26.5),smoothstep(40.,48.,z));
	y=mix(y,mix(contour.y,anchor.y,(z-70.5)/(anchor.w-70.5)),smoothstep(67.,74.,z));
	y=mix(y,mix(anchor.y,contour.x,(z-anchor.w)/(176.-anchor.w)),smoothstep(anchor.w-5.,anchor.w+4.,z));
	float wid=anchor.z-.159*smoothstep(30.,68.,abs(p.x));
	float offset=persona==0 ? -3.2 : (persona==1 ? 1. : -.93);
	float centre=anchor.x + offset*smoothstep(123.,174.,z);
	float xx=p.x*wid;
	xx+=xx*(.043*exp(-abs(z-76.)*.076)-.063*exp(-abs(z-39.)*.08));
	skin_uv=vec2(centre+xx,y)/vec2(2172.,724.);
}
uniform float shift=0.0;
uniform float cloak_dusk=0.;

void fragment() {
	vec2 uv=vec2(1.-abs(1.-mod(UV.x,2.)),UV.y+shift);
	vec4 data=texture(relief,uv);
	vec4 fleck=texture(pores,uv*vec2(1.35,1.593)+vec2(.167,.692));
	float grain=fleck.b-.504;
	vec2 p=vec2((UV.x-.5)*192.,(1.-uv.y)*234.);
	float offset=abs(p.x);
	vec2 span=fwidth(p);
	float footprint=min(32.,max(span.x,span.y));
	float fine=1.-smoothstep(.54,2.83,footprint);
	// The measured portrait relief ends at the jaw and hairline. Keep
	// micron-scale pores on the side planes without mirroring beard dots
	// through the temple, ear and underside of the chin.
	float face_relief=(1.-smoothstep(48.,91.,abs(chart.x)))*smoothstep(-3.,34.,chart.y);
	data.rg=.5+(data.rg-.5)*mix(.408,1.,face_relief);
	float lines=clamp(data.b-.5,-.48,.46)*.76*mix(.288,1.,face_relief);
	// The relief map also carries beard dots. On youthful chins use
	// the second, whisker-free skin chart for the fine mottling.
	lines*=1.-.84*(1.-smoothstep(.374,.684,age))*(1.-smoothstep(27.,42.,p.y));
	float r=clamp(data.a,.37,.79);
	vec3 transfer=prelight_transfer(UV2,COLOR.a);
	float pocket=clamp(1.-dot(transfer,vec3(.233,.686,.081)),.0,1.);

	// The skin chart is measured in mm above the chin. Shift locks this
	// reference to the actor's eyelids, including the blink attachment.
	float lateral=offset-(study90==1 ? 34.81 : (study90==2 ? 38.12 : (study90==3 ? 32.4 : 33.1)));
	float eye_y=p.y-110.+.47*sign(p.x)-.092*lateral;
	if (study90!=0) {
		float mid=study90==1 ? 108.65 : (study90==2 ? 109.97 : 105.98);
		float rise=study90==1 ? .092 : (study90==2 ? .141 : .104);
		// The individual 91 maps were drawn at the fitted angular centres.
		// Pair the wet edge and occlusion with the same reference in motion.
		if(study90==4){
			mid=socket92.y;
			lateral=abs(chart.x)-socket92.x;
			rise=socket92.z;
		}
		eye_y=chart.y-mid+.518*sign(chart.x)-rise*lateral;
	}
	float arc=lateral*lateral;
	float opening=1.-smoothstep(10.3,18.8,abs(lateral));
	float socket=1.-smoothstep(.226,1.24,arc*.00192+eye_y*eye_y*.00443);
	float lid=length(vec2(lateral*.051,eye_y*.134));
	float lower=eye_y+4.03-.0134*arc;
	float upper=eye_y-4.35+.0126*arc;
	float waterline=opening*(1.-smoothstep(.021,1.272+.57*footprint,abs(lower)))*fine;
	float lash=opening*(1.-smoothstep(.19,2.41,abs(upper)));
	float lid_fold=opening*(1.-smoothstep(.231,1.39+.482*footprint,abs(upper-2.67+grain*1.38)))*fine;
	float trough=opening*(1.-smoothstep(.67,3.76,abs(eye_y+10.86-.0152*arc+grain*.93)));
	float br=abs(p.y-121.1-.205*(offset-13.));
	float brow=(1.-smoothstep(3.2,8.36,br))*smoothstep(4.,13.,offset)*(1.-smoothstep(47.,61.,offset));
	float whisker=(1.-smoothstep(6.82,13.2,abs(p.y-(56.-.463*offset))))*(1.-smoothstep(29.,43.,offset));
	whisker*=smoothstep(.582,.874,age);
	float roots=max(brow,whisker);
	vec2 m=vec2((offset-43.)*.048,(p.y-89.)*.062);
	float cheek=exp(-dot(m,m));
	float sunburn=clamp(.29+cheek*.58+data.a*.3,0.,1.);
	vec3 color=COLOR.rgb*vec3(.927,.897,.853);
	color*=1.+vec3(.93,1.36,1.42)*lines*age;
	color*=mix(vec3(1.),vec3(1.084,.86,.83),sunburn*abs(lines)*3.);

	// Separate the portrait's intrinsic variation from its old lighting.
	// Never resolve a finer mean image than the current projected face.
	vec2 coords=clamp(skin_uv,.001,.999);
	float mip=.5*log2(1.+11.46*footprint*footprint);
	vec3 stain=texture(tones,coords,.21).rgb*vec3(1.042,.997,.959);
	vec3 local_mean=textureLod(tones,coords,max(3.44,mip)).rgb;
	vec3 broad_mean=textureLod(tones,coords,max(5.,mip)).rgb;
	vec3 value=(stain+.018)/(mix(broad_mean,local_mean,.314)+.018);
	float lum=dot(value,vec3(.26,.59,.15));
	vec3 structure=mix(vec3(1.),clamp(value,vec3(.309),vec3(1.76)),.823);
	vec3 pigment=COLOR.rgb*(.67+.33*clamp(stain/vec3(.394,.199,.113),.15,1.5))*structure;
	vec3 tinted=mix(pigment,stain,.271);
	// Only the original owner keeps the temple scar/birthmark. Reused
	// charts contribute pores but not a second set of brows or moustache.
	float own=persona<3 ? smoothstep(.902,.998,wash) : .0;
	float borrowed=(1.-own)*smoothstep(12.,34.,-p.x)*smoothstep(114.,138.,p.y);
	float mask=(1.-smoothstep(48.,72.,abs(chart.x)))*smoothstep(2.,24.,chart.y)*(1.-smoothstep(165.,180.,chart.y));
	mask*=smoothstep(.774,1.352,lid)*(1.-borrowed);
	if(persona>=3){mask*=smoothstep(51.,84.,chart.y);}
	tinted=mix(tinted,stain,brow*(.282+.292*own));
	mask*=1.-max(brow*(.613-.348*own),whisker*(.844-.122*own));
	color=mix(color,tinted*(1.+lines*(.439+.35*age)),mask*wash);
	r+=mask*wash*clamp((1.-lum)*.16,-.114,.136);
	if(!FRONT_FACING){NORMAL=-NORMAL;}

	float bridge=exp(-.009*p.x*p.x-.00128*(p.y-93.)*(p.y-93.));
	float glabella=exp(-.0013*(p.y-136.)*(p.y-136.))*(1.-smoothstep(15.,54.,offset));
	float polish=max(bridge,glabella*.68);
	float stress=clamp(.64*pocket+.39*max(-lines,.0),.0,1.);
	float fold=clamp(-lines*2.35,.0,.78)*smoothstep(.38,1.22,lid);
	float far_face=smoothstep(1.36,7.1,length(VERTEX));
	float tissue=(.596+.404*smoothstep(.21,1.07,lid))*(1.-.584*roots);
	float mature=clamp(.188+.754*age,.3,1.);
	float shade=socket*(.034+.076*stress)+.214*lash+.216*roots*stress+.169*lid_fold;
	// Small capillaries around the lid, a cooler crease under it, and
	// warmer diffuse return from cheek tissue. No iris painted onto lids.
	vec3 blood=mix(vec3(1.),vec3(1.047,.929,.871),clamp(.426*cheek+.36*pocket+.19*bridge,0.,1.));
	color*=blood*mix(vec3(1.),transferred_chroma(transfer),.216);
	float flush=clamp(.29+.94*lines+.76*grain+.715*(fleck.a-.626),.0,1.);
	color*=1.+vec3(.125,-.066,-.097)*flush*(cheek+.52*bridge);
	color*=vec3(1.)-vec3(.086,.143,.103)*trough*mature-vec3(.054,.211,.187)*waterline;
	color*=1.-shade-.161*fold*mature-.218*roots*(.44+stress);
	color*=1.+vec3(.864,.933,1.077)*tissue*grain;
	if (study90!=0) {
		vec2 region=vec2(.5+chart.x/192.,(177.-chart.y)/192.);
		vec4 plane=texture(anatomy90,region)-vec4(.50196);
		float clear=1.-smoothstep(1.39,4.76,footprint);
		float cortex=clear*(.726+.274*tissue);
		float density=plane.b*cortex;
		if(study90==4){
			// Fine cutaneous slopes under a broader plane of cheek colour,
			// faded to the same vertex tint as the back of the head.
			float veil=face_relief*(1.-smoothstep(149.,187.,chart.y));
			float age91=lived91.y;
			float tan91=lived91.x;
			float worn=veil*(.29+.71*clear);
			density*=1.32+.17*age91;
			float socket91=clamp(socket*.59+trough*.34+lid_fold*.77+lash*.43,.0,1.);
			float blue91=clamp(.38*pocket+.31*socket+.31*trough,.0,1.)*age91;
			float beard91=(1.-smoothstep(30.+.35*offset,65.+.31*offset,p.y))*lived91.z;
			color*=vec3(1.)-worn*(blue91*vec3(.16,.126,.059)+socket91*vec3(.147,.187,.219)
					+beard91*vec3(.162,.129,.077));
			float sun_edge=smoothstep(.23,.85,lived91.x);
			color*=vec3(1.)+worn*cheek*mix(vec3(.013,.016,.023),vec3(.072,-.091,-.131),tan91);
			float tender=(1.-smoothstep(.27,.47,age91))*(1.-sun_edge)*cheek;
			color=mix(color,color*vec3(.883,1.031,1.069),tender);
			// Warm light at the nose wing and lower lip. Do not bake a key
			// direction into the facial map.
			float flush91=max(cheek*.52,bridge*.8)*worn;
			color*=vec3(1.)+vec3(.065,-.028,-.038)*flush91;
			plane.rg*=1.33;
			plane.a*=1.08;
			polish+=clear*(.21*bridge+.22*waterline);
		}
		float blood_flow=plane.a*cortex;
		vec3 vascular=vec3(.172,-.456,-.471);
		color*=clamp(vec3(1.)+density*vec3(.914,1.073,1.116)+blood_flow*vascular,vec3(.441),vec3(1.399));
		data.rg+=plane.rg*cortex*.762;
		r+=clamp(-density*.251-.032*blood_flow,-.057,.114);
		// Slightly oily T-zone over dry whisker roots. Keep the light out
		// of the creases and carry a narrow reflection on the lower lid.
		float sweat=study90==2 ? .483 : (study90==1 ? .337 : .211);
		if(study90==4){sweat=.154+.191*lived91.x;}
		polish+=clear*(sweat*max(glabella,bridge)+.761*waterline+.269*cheek);
	}
	ALBEDO=max(vec3(.0001),color)*vec3(.883,.944,.986);
	ALBEDO*=1.+.156*far_face+(.146+.37*far_face)*cloak_dusk;

	// Pores and oil share a height field. Keep a dry slope at beard roots
	// and open the reflected lobe only on the nose, brow ridge and wet rim.
	NORMAL_MAP=vec3(data.rg+(fleck.rg-.5)*tissue*.639,1.);
	NORMAL_MAP_DEPTH=mix(.987,.367,far_face)*(.54+.46*mature)*(.78+.22*fine);
	float dry=clamp(.18+fold+.52*roots+.57*pocket,.0,1.);
	float sheen=polish+.294*cheek+.863*waterline;
	ROUGHNESS=clamp(.253+r*.656-.081*sheen+.126*dry+.257*(fleck.a-.626)*tissue+.046*(1.-fine),.441,.871);
	SPECULAR=.167+.081*sheen-.046*dry;
	RIM=.018+.018*far_face;
	RIM_TINT=.82;
	AO=(1.-.248*fold)*(1.-.449*pocket)*(1.-.133*lash-.087*trough*mature);
	AO_LIGHT_AFFECT=.173;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH=clamp(.113+.092*cheek-.053*fold-.034*pocket-.049*roots,.05,.203);
	#else
	ALBEDO*=mix(vec3(1.),vec3(1.028,.996,.988),cheek*(1.-fold));
	#endif
	BACKLIGHT=color*vec3(.133,.041,.023)*(.92+.38*cheek);
	ALBEDO*=projected_daylight((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
