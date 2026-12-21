shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://chronicle/terrain/landmark.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"

// Closed outcrops. Shared with the reflection eye. Keep granite, mineral
// seams and the water line in metre space when scaling a bank instance.
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sight : filter_linear, repeat_disable, hint_default_white;
uniform bool fog_map=false;
uniform bool quarry_beds=false;
// Windblown earth, shaded woodland, and an active shoreline.
uniform vec3 ridge_climate=vec3(0.);
uniform float rain=0.;
uniform float snow=0.;
uniform vec4 region=vec4(0.,0.,120.,120.);
varying vec3 ground;
varying vec3 facing;
varying vec2 fleck;
varying vec3 dip;
varying vec3 split;
varying vec2 joint;

void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float seed=dot(MODEL_MATRIX[3].xz,vec2(12.77,34.57));
	fleck=vec2(.996+.108*sin(seed),.48+.33*cos(21.41*seed));
	// Intersect each mass with the same two sets of geological planes.
	// The inverse transpose preserves their tilt under nonuniform scale.
	dip=normalize(MODEL_NORMAL_MATRIX*vec3(.238,1.,.164));
	split=normalize(MODEL_NORMAL_MATRIX*vec3(.958,.261,-.307));
	vec3 pos=ground-MODEL_MATRIX[3].xyz;
	joint=vec2(dot(pos,dip),dot(pos,split))*vec2(2.36+.77*fleck.y,1.19)+fleck.yx;
}

#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	vec3 up=normalize(facing);
	vec3 w=up*up;
	w=w*w;
	w/=dot(w,vec3(1.));
	vec3 p=ground*.457;
	vec4 top=texture(rock,p.xz);
	vec4 east=texture(rock,vec2(p.z,-p.y));
	vec4 north=texture(rock,vec2(p.x,-p.y));
	vec4 mineral=top*w.y+east*w.x+north*w.z;
	vec4 bed=texture(rock,vec2(.146*ground.x+.082*ground.z,.181*ground.y+.029*ground.x-.033*ground.z));
	vec4 grit=texture(rock,vec2(.792*ground.z-.812*ground.x,ground.y+.462*ground.x+.324*ground.z));
	vec3 vein=vec3(top.r-.5,.0,top.g-.5)*w.y
		+vec3(.0,.5-east.g,east.r-.5)*w.x+vec3(north.r-.5,.5-north.g,.0)*w.z;
	float cavity=1.-clamp((UV.x-.1)/.81,0.,1.);
	float seen=fog_map?texture(sight,(ground.xz-region.xy)/region.zw).r:1.;
	vec3 stone;
	vec3 relief;
	if(quarry_beds){
		// The 128-ray bake encodes access to the sky and near-field shelter.
		// Dry undersides are dark, but don't collect a carpet of moss.
		float pocket=min(UV.y,1.45*cavity);
		float ledge=smoothstep(-.17,.79,up.y);
		float ore=bed.a-.58;
		float pits=mineral.b-.52;
		float sand=grit.b-.52;
		float flake=mineral.a-.58;

		// Vary the strata at coarse scale, then erode their edges.
		// Different widths, staggered gaps and cross joints break up the grain.
		// Filter *before* wrapping so subpixel splits disappear in RTS views.
		vec2 course=joint+vec2(.46*ore+.143*flake+.055*sand,
			.348*(bed.b-.52)-.116*flake+.043*sand);
		vec2 footprint=max(fwidth(course),vec2(.0001));
		vec2 site=fract(course+.5)-.5;
		vec2 band=vec2(.044,.022);
		vec2 rim=band+.5*footprint;
		vec2 fade=band/rim*(1.-smoothstep(vec2(.058,.041),vec2(.241,.18),footprint));
		fade*=vec2(1.-smoothstep(.45,.723,bed.b+.32*flake),
			smoothstep(.323,.64,bed.a-.53*pits));
		vec2 groove=(1.-smoothstep(vec2(0.),rim,abs(site)))*fade;
		float cut=max(groove.x,groove.y);
		float seam=(1.-smoothstep(.0,rim.x,abs(site.x-.056)))*fade.x;
		float iron=smoothstep(-.14,.198,ore-.35*flake+.11*(fleck.y-.5));
		stone=COLOR.rgb*fleck.x*mix(vec3(.838,.951,1.051),vec3(1.138,1.006,.84),iron);
		stone*=1.138-.194*cavity-.213*pocket;
		stone*=clamp(1.+1.17*pits+.359*flake+.798*(bed.b-.52)+.617*sand,.35,1.61);
		stone*=1.-.579*cut;
		stone+=seam*vec3(.049,.046,.037);
		// Bedding continues over neighbouring crags. A broad mineral band in
		// world space remains visible as the smaller joints recede.
		float mantle=max(ridge_climate.x,ridge_climate.y);
		if(mantle>0.){
			float bedline=dot(ground,vec3(.154,1.38,.094))+.49*ore+.23*pits;
			float period=fwidth(bedline);
			float strata=sin(bedline*4.27)*.091+sin(bedline*2.39+.85)*.117;
			stone*=1.+strata*mantle*(1.-smoothstep(.19,.64,period))*(1.-.76*ledge);
			float dust=ridge_climate.x*(.43+.38*ledge+.15*pocket)*(1.-.72*rain);
			stone*=mix(vec3(1.),mix(vec3(1.31,1.097,.831),vec3(1.49,1.152,.771),iron),dust);
			stone*=mix(vec3(1.),vec3(.867,.936,.94),ridge_climate.y);
		}

		// Water darkens a narrow broken tide line. Capillary staining extends
		// farther up sheltered fissures. Wet lichen retains a matte response.
		float bank=ground.y-.208*ore-.148*flake-.063*sand-.112*pocket;
		float soak=1.-smoothstep(.021,.241,bank);
		float film=1.-smoothstep(.0,.098,bank);
		float wet=clamp(rain*(.684+.25*ledge+.179*pocket),soak,1.);
		// Salt-pale grit just above the last wave. Do not brighten the wet
		// mirror strip or draw a uniform stripe around every cobble.
		float drift=ridge_climate.z*smoothstep(.098,.141,bank)*(1.-smoothstep(.155,.239,bank));
		stone+=vec3(.026,.023,.019)*drift*smoothstep(.487,.751,mineral.a)*(1.-rain);
		float silver=smoothstep(.751,.904,grit.a+.31*flake+.45*pits);
		stone=mix(stone,vec3(.205,.218,.181),silver*ledge*.422);
		float spores=ore+.49*flake+.43*sand+.285*pocket+.063*cut+.085*soak;
		spores+=ridge_climate.y*(.044+.109*pocket)-.147*ridge_climate.x;
		float moss=smoothstep(.084,.219,spores)*ledge*(1.-.871*film);
		vec3 growth=mix(vec3(.034,.052,.017),vec3(.105,.131,.045),
			smoothstep(-.27,.22,sand+.64*pits-.38*pocket));
		stone=mix(stone,growth,moss*.901);
		stone*=1.-wet*.351-.072*film;
		vec3 grain=vein*1.728+vec3(.75*(bed.r-.5),.94*(bed.g-.5),.513*(bed.r-.5))
			+vec3(1.04*(grit.r-.5),1.12*(grit.g-.5),-.97*(grit.r-.5));
		vec2 bank_normal=-.32*groove*site/rim;
		grain+=dip*bank_normal.x+split*bank_normal.y;
		relief=mat3(VIEW_MATRIX)*(grain*(1.-.224*wet));
		ROUGHNESS=clamp(.783-.39*wet-.066*film+.159*moss-.29*pits+.204*sand+.113*cut,.324,.963);
		SPECULAR=(.242+.158*wet)*(1.-.522*moss-.241*cut)*seen;
		AO=1.-.314*cavity-.182*pocket-.14*cut;
	}else{
		// Escarpment77 uses a 96-ray sky bake and a different UV.y encoding.
		float edge=1.-smoothstep(.22,.387,bed.b+.144*(grit.a-.51));
		float base=smoothstep(-.157,.876,up.y);
		float moss=smoothstep(.644,.837,bed.a+.39*(mineral.a-.5)+.25*(grit.b-.53)+.087*fleck.y)*base;
		float soak=1.-smoothstep(.006,.217,ground.y+.076*(mineral.a-.5)+.037*(grit.b-.5));
		float wet=max(soak,rain*(.821+.117*base));
		vec3 warm=mix(vec3(.856,.935,1.018),vec3(1.111,1.003,.883),smoothstep(.226,.82,bed.a+.237*(fleck.y-.52)));
		stone=COLOR.rgb*fleck.x*warm*(1.137-.327*cavity);
		stone=mix(stone,vec3(.069,.093,.031)*(.85+.426*mineral.a),moss*.775);
		stone*=clamp(.954+1.04*(mineral.b-.5)+.464*(mineral.a-.5)+.911*(bed.b-.5)+.639*(grit.b-.5),.29,1.767);
		stone*=1.-edge*.241-cavity*.121;
		vec3 grain=vein*1.115+vec3(.54*(bed.r-.5),.7*(bed.g-.5),.353*(bed.r-.5))
			+vec3(.71*(grit.r-.5),.66*(grit.g-.5),-.639*(grit.r-.5));
		relief=mat3(VIEW_MATRIX)*(grain*(1.-.3*wet));
		stone*=1.-wet*.373;
		ROUGHNESS=clamp(.832-.397*wet+.047*moss+.16*(grit.b-.5),.33,.965);
		SPECULAR=(.205+.164*wet)*(1.-.62*moss)*seen;
		AO=1.-.438*cavity;
	}
	NORMAL=normalize(NORMAL+relief-NORMAL*dot(NORMAL,relief));
	stone*=surface_daylight(ground);
	ALBEDO=mix(stone,vec3(.72,.77,.69),snow*smoothstep(.35,.95,up.y))*seen;
	RECEIVE_SUN(ground);
	AO_LIGHT_AFFECT=.18;
	EMISSION=stone*.009*seen;
}
