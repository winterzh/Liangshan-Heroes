#include "res://shaders/daylight.gdshaderinc"
render_mode diffuse_burley, specular_schlick_ggx;
// Cell-centred, linear masks. Heights and receiver shadows are in metres.
#include "res://shaders/relief.gdshaderinc"
uniform bool deep_relief=true;
// Linear mesh transport under a unit white sky, independent of solar direction.
// RGB = sqrt(irradiance from two diffuse bounces); A = open sky fraction.
uniform sampler2D valley_transfer : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform bool valley_baked=false;
uniform sampler2D routes : filter_linear, repeat_disable;
uniform sampler2D cover : filter_linear, repeat_disable;
uniform sampler2D details : filter_linear, repeat_disable;
uniform bool exercise_masks=false;
uniform sampler2D foundations : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D silt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thatch : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shale : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 extent;
uniform bool defense=false;
uniform bool riverside91=false;
uniform bool seedbed91=false;
uniform bool fen93=false;
uniform float arid;
uniform float wooded;
uniform float rain;
uniform float drop_time = 0.;
uniform sampler2D rooftops : hint_default_black, filter_nearest, repeat_disable;
#include "res://effects/climate/rain_contact84.gdshaderinc"
#include "res://effects/climate/shower85.gdshaderinc"
uniform float wind;
uniform float air_time;
#include "res://chronicle/terrain/contact79.gdshaderinc"

// Only the immutable map layout is specialized. Keep the original uniforms
// for weather, saves, the low-detail atlas and arbitrary editor terrain.
// Cases without a certified layout take the original runtime branches.
#ifdef HALL96
#define FORT_LANES true
#define PACKED_COVER false
#define FEN_EDGE false
#elif defined(CHAPTER96)
#define FORT_LANES false
#define PACKED_COVER false
#define FEN_EDGE fen93
#else
#define FORT_LANES defense
#define PACKED_COVER exercise_masks
#define FEN_EDGE fen93
#endif

varying vec3 p;
varying vec3 local_normal;
varying vec2 shoulder;
varying vec2 course;
float random(vec2 id){
	vec3 f=fract(id.xyx*vec3(.1031,.11369,.13787));
	f+=dot(f,f.yzx+19.19);
	return fract((f.x+f.y)*f.z);
}
#include "res://chronicle/terrain/soil80.gdshaderinc"
#include "res://chronicle/terrain/track81.gdshaderinc"
#include "res://chronicle/terrain/ground126.gdshaderinc"
#if defined(BANK87) || defined(PROJECT87)
// Map the entire non-uniform outer skirt to the edges of the same atlas.
// Interpolate these coordinates over the original triangles in both passes.
varying vec2 atlas87;
vec2 bed_uv87(vec2 x,vec2 span){
	vec2 h=.5*span;
	vec2 d=x-h;
	vec2 border=max(abs(d)-h,vec2(0.));
	vec2 margin=vec2(111.)-h;
	// The apron from shore_hills.gd fills the last pixel exactly.
	float apron=18.+324.*max(.184,length(span)*.00127);
	vec2 scale=margin*apron/(apron-margin);
	return vec2(.5)+sign(d)*(min(abs(d),h)+scale*border/(scale+border))/222.;
}
#endif
void vertex(){
	p=VERTEX;
#if defined(BANK87) || defined(PROJECT87)
	atlas87=bed_uv87(p.xz,extent);
#endif
#ifdef PROJECT87
	POSITION=vec4(atlas87*2.-1.,.5,1.);
#endif
	local_normal=NORMAL;
	shoulder=UV2;
	course=UV;
	flow80=FORT_LANES?vec2(0.):meander80(p.xz+phase80);
	// Only offset this terrain's depth in the directional shadow atlas.
	// Moving along the light axis preserves its projected outline. Fade the
	// offset out on hills and leave the camera and reflection mesh untouched.
	if (PROJECTION_MATRIX[3][3]>.5 && length(INV_VIEW_MATRIX[3].xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz)>.01) {
		float span=2./max(.001,abs(PROJECTION_MATRIX[0][0]));
		float rate=mix(.0011,.00195,smoothstep(70.,110.,span));
		float bias=min(.24,span*rate)*smoothstep(.94,.985,NORMAL.y);
		VERTEX-=INV_VIEW_MATRIX[2].xyz*bias;
	}
}
#include "res://chronicle/terrain/soil79.gdshaderinc"
#include "res://shaders/sunlight79.gdshaderinc"
#ifdef BANK87
// Low / Forward+ only. Blend out before entering the parallax camera or a storm.
uniform sampler2D dry_earth87 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D dry_slope87 : filter_linear_mipmap_anisotropic, repeat_disable;
#endif
#ifdef MENGZHOU90
#include "res://chronicle/terrain/old_paving90.gdshaderinc"
#endif
#ifdef JIANGZHOU93
#include "res://chronicle/terrain/causeway93.gdshaderinc"
#endif
void fragment(){
#ifdef BANK87
	vec2 limit87=abs(p.xz-.5*extent)-.5*extent;
	float edge87=max(limit87.x,limit87.y);
	vec3 base87=NORMAL;
#ifdef CLEAR87
	const float layer87=1.;
#else
	float layer87=smoothstep(18.,28.,CAMERA_POSITION_WORLD.y)*(1.-smoothstep(.0,.23,rain));
	layer87*=float(shower_count85==0);
	if(layer87<1.){
#endif
#endif
#ifndef CLEAR87
	vec2 x=p.xz;
	float range_m=length(VERTEX);
	float far_view=smoothstep(8.,36.,range_m);
	vec2 dx80=dFdx(x), dy80=dFdy(x);
	vec2 span80=abs(dx80)+abs(dy80);
	vec2 wall=abs(x-.5*extent)-.5*extent;
	float boundary=max(wall.x,wall.y);
	float inside=1.-smoothstep(0.,6.,boundary);
	// These lookups are independent of all parallax intersections.
	// Issue them early and keep derivative operations outside divergent paths.
	vec4 field79=sample_contact79(x/extent,inside);
	vec2 local80=x+phase80;
	vec2 macro=texture(grain,local80*.026).rg-.5;
	vec3 drift_sample=texture(grain,mat2(vec2(.084,.104),vec2(-.104,.084))*local80).rgb-.5;
	vec3 fleck_sample=texture(grain,(local80+.16*macro)*.317).rgb-.5;
	vec2 drift=drift_sample.rg;
	vec2 fleck=fleck_sample.rg;
	// Previously unused B channel: two co-located sizes of crushed stone.
	vec2 grit_pair=vec2(fleck_sample.b,drift_sample.b);
	// Preserve the large patches of soil at commanding distance. Break up
	// the repeated four-metre grass and road pattern with the existing low
	// frequency slope instead of increasing texture frequency.
	// Green contains much finer grain than red. The bank's fine grass
	// and exposed grit need less UV displacement to avoid folded fibres.
	vec2 slope=FORT_LANES?vec2(.251,.139)*macro+vec2(.054,.027)*drift:
		flow80+vec2(.327,.069)*macro+vec2(.052,.014)*drift;
	vec2 mud_coord=(local80+slope+(FORT_LANES?.061:.051)*macro.yx)*.244;
	vec2 stone_coord=(local80+.23*slope-.46*flow80.yx)*.162;
	vec2 slab_base=stone_coord;
	vec2 mdx=dFdx(mud_coord), mdy=dFdy(mud_coord);
	vec2 sdx=dFdx(stone_coord), sdy=dFdy(stone_coord);
	mat2 rotate=mat2(vec2(.7986,.6018),vec2(-.6018,.7986));
	vec4 leaf=texture(thatch,rotate*(local80-slope)*.289)-.5;
	vec2 uv=(x+.85*macro+.36*drift+.184*fleck)/extent;
	vec4 route=texture(routes,uv)*inside;
	vec4 cover_mask;
	float pressure=0., wet_marks=0., chips=0., litter=0.;
	if(PACKED_COVER){
		// Landform verified empty overlays, identical plaza masks and three
		// unused channels. Decode after the same linear filtering and fade.
		cover_mask=vec4(route.ba,.0,route.g);
		route.ba=vec2(0.);
	}else{
		cover_mask=texture(cover,uv)*inside;
		vec4 mark=texture(details,x/extent)*inside;
		pressure=smoothstep(.1,.79,mark.r);
		wet_marks=smoothstep(.05,.94,mark.g);
		chips=smoothstep(.17,.78,mark.b);
		litter=smoothstep(.13,.86,mark.a);
	}
	// Ground-contact occlusion is applied only on revealed ground.
	float contact=texture(foundations,x/extent).r*inside;
	float seen=mix(texture(sight,x/extent).r,.32,smoothstep(.0,8.,boundary));
	vec4 bounce87=vec4(0.);
	if(valley_baked){bounce87=texture(valley_transfer,x/extent);}
	float detail_falloff=(1.-smoothstep(6.5,17.,range_m))*smoothstep(.48,.925,local_normal.y);
	bool parallax=deep_relief && detail_falloff>.0;
	vec2 toward=vec2(0.);
	float facing=0.;
	if (parallax) {
		vec3 to_eye=normalize(CAMERA_POSITION_WORLD-p);
		facing=abs(to_eye.y);
		toward=to_eye.xz*detail_falloff/max(.215,facing);
		mud_coord=height_intersection(silt,mud_coord,toward*.00835,facing,mdx,mdy);
	}
	vec4 mud=textureGrad(silt,mud_coord,mdx,mdy)-.5;
	vec4 clay=vec4(0.);
	if(climate80.x>.0){
		clay=clay_sample80(mud_coord,mdx,mdy);
	}
	float grit=.31*macro.x+.251*drift.y+.18*fleck.y;
	float sun_weed=smoothstep(-.36,.36,.91*macro.x+.357*drift.y+.172*fleck.x);
	float paving=clamp(route.g+cover_mask.w*.25,0.,1.);
	float town=0.;
	float yard=smoothstep(.3,.8,cover_mask.w);
	float packed_earth=0.;
	if(FORT_LANES){
		// A worn edge extends into the verge. Keep full stone courses in the
		// interior and never raise a plaza where the chart has no paving.
		float chips_at_edge=.377*mud.a+.269*grit_pair.x+.262*leaf.b+.156*fleck.y;
		town=smoothstep(.238,.747,paving+.234*grit+chips_at_edge*.74)*smoothstep(.0,.222,paving);
	}else{
		float worn_edge=.17*grit+.23*clay.b+.273*mud.a+.197*leaf.b+.174*drift.y;
		town=smoothstep(.222,.752,paving+worn_edge)*smoothstep(.0,.201,paving);
		if(village80){
			packed_earth=town*(1.-yard);
			town*=yard;
		}
		// A gate or lane retaining only a few paving stones still reads as
		// a road at commanding distance.
		town*=1.-(.5-.314*climate80.z)*route.r;
#ifdef MENGZHOU90
		// Patches of earth intrude where the street ends at the old kiln wall.
		town*=1.-smoothstep(114.69,119.611,x.x+1.91*macro.y+5.121*worn_edge+.577*fleck.x);
#endif
	}
	vec3 nh=normalize(local_normal);
	float cliff=max(1.-smoothstep(.54,.937,nh.y+grit*.12),cover_mask.g*.632);
	float shore_blend=1.-smoothstep(.211,.591,p.y+.117*drift.x+.133*mud.a);
	// At .77 the coast is at least 2.647 m inland. Even the maximum
	// ripple shift (.449 m) leaves wave above the last flat (2.161 m).
	// Keep the same gradients, resolution and POM steps at visible rock.
	bool foreshore=FORT_LANES && COLOR.r<.77;
	bool beach80=!FORT_LANES && p.y<.611;
	bool exposed=town>0. || cliff>0. || shore_blend>0. || beach80 || (FORT_LANES && (yard>0. || foreshore));
	vec4 rock=vec4(0.);
	// Grass, compacted clay and fields consume no shale sample, nor its POM loop.
	// Keep the original parallax step budget on all exposed material.
	if(exposed){
		if(parallax){
			stone_coord=height_intersection(shale,stone_coord,toward*.00407,facing,sdx,sdy);
		}
		rock=textureGrad(shale,stone_coord,sdx,sdy)-.5;
	}
	float field=smoothstep(.25,.7,route.b+.23*grit)*(1.-packed_earth);
	float damp=smoothstep(.11,.81,cover_mask.r+grit*.3);
	float forest=smoothstep(.16,.88,route.a+.22*grit);
	float yellow=smoothstep(.15,.79,cover_mask.b);
	float dry=clamp(arid*.68+yellow*.616,0.,1.);
	float ochre80=climate80.x;
	if(mixed80){
		// A single editor canvas can contain a river town, a dry escarpment and
		// low reeds. Use painted cells and the same metre positions as the game.
		float upland=clamp(yellow+.41*cliff*smoothstep(.73,2.817,p.y),.0,1.);
		float fen=max(damp,shore_blend*.62);
		ochre80=mix(mix(ochre80,.856,upland),.163,fen);
		dry=max(dry,.779*upland)*(1.-.894*fen);
	}
	float gravel=smoothstep(.071,.37,mud.a)+.32*chips;
	// Meandering wheel marks follow distance to the nearest road shoulder.
	float margin=shoulder.x+.639*macro.y+.83*drift.y+.371*fleck.x;
	float track=1.-smoothstep(-.524,.283,margin+1.29*leaf.b-.63*mud.a);
	track=max(track,smoothstep(.36,.75,route.r)*.72);
	float rut_axis=-shoulder.x+.168*drift.x+.074*macro.y;
	float rut=.0;
	float verge=1.-smoothstep(.056,.96,abs(margin));
	float patch=smoothstep(.163,.525,-drift.x-.46*macro.x-.73*leaf.b);
	track=max(track,patch*(.53+dry*.274));
	track=max(track,yellow*.411);
	// Measured wagon wear follows the same centreline as the gameplay road.
	// The east landing is trampled into wet silt, never a road across water.
	float grooves=0.;
	float landing=0.;
	float bearing=0.;
	float grit_depth=0.;
	float subsoil=0.;
	vec2 wheel_tilt=vec2(0.);
	float canopy79=shoulder.y*(1.-field79.b);
	float duff80=.0;
	float moisture80=.0;
	float debris80=1.;
	vec3 pasture84=vec3(0.);
	if(FORT_LANES){
		// GBA are metre-scale grass stands, traffic and sheltered duff.
		// Reuse the bank's vertex stream; neither a decal nor a second ground pass.
		pasture84=vec3(COLOR.gb,1.-COLOR.a)*inside;
		pasture84.x=clamp(pasture84.x*(1.+.92*drift.x+.72*leaf.b-.32*clay.a),.0,1.);
		pasture84.y=clamp(pasture84.y*(1.+.67*mud.a+.42*fleck.x-.39*leaf.b),.0,1.);
		pasture84.z=clamp(pasture84.z*(1.+.62*drift.y+.88*leaf.a+.59*clay.b),.0,1.);
		moisture80=clamp(.29*climate80.y+.471*damp+.162*pasture84.z+.423*wet_marks-.126*dry,.0,1.);
		rut=(1.-smoothstep(.031,.171,abs(rut_axis-1.04)))*(.71+.42*drift.x);
		rut+=pressure*(.56+.37*fleck.y);
		float offset=course.x+.118*macro.y+.129*drift.x+.047*fleck.y;
		bearing=1.-smoothstep(1.226,2.94,offset);
		float axle=offset-(.841+.063*sin(course.y*.49+drift.y));
		float width=.148+.039*moisture80+min(.108,.46*max(span80.x,span80.y));
		grooves=1.-smoothstep(.027,width,abs(axle)+.092*leaf.b);
		grooves*=clamp(.684+.284*sin(course.y*.217)+.37*mud.b-.23*clay.b,.0,1.);
		grooves*=1.-smoothstep(34.,72.,range_m);
		// Reconstruct crossfall from the actual military road, including bends.
		// The two slopes of a rut react oppositely to the sun and share a wet bed.
		vec2 crossfall=crossfall80(dx80,dy80,vec2(dFdx(course.x),dFdy(course.x)));
		wheel_tilt=-crossfall*grooves*clamp(axle/width,-1.,1.)*(.65+.37*moisture80);
		rut=clamp(.572*rut+.861*grooves,.0,1.);
		landing=bearing*smoothstep(65.1,70.8,x.x)*(1.-smoothstep(74.,77.7,x.x))*smoothstep(55.,60.2,x.y);
		track*=1.-.676*pasture84.x;
		track=max(track,max(.929*pasture84.y,max(bearing*.842,landing*.917)));
		damp=max(damp,.696*landing);
		gravel+=.137*verge+.137*pressure;
		// Warm bare banks emerge between matted grass and a compacted lane.
		// Stone and straw stick out of the track, not across its packed centre.
		grit_depth=.392*grit_pair.x+.314*grit_pair.y+.643*mud.b+.146*fleck.y+.334*clay.b;
		float bank=max(verge,4.*track*(1.-track));
		track=clamp(track+bank*(.393*mud.a+.283*grit_depth-.643*leaf.b),.0,1.);
		gravel+=bank*.329*smoothstep(.052,.238,grit_depth+.36*mud.a);
		subsoil=smoothstep(.095,.453,.875*drift.y-.519*fleck.x+.248*macro.r+.412*leaf.a-.28*leaf.b);
		subsoil=max(subsoil,bank*.458)*(1.-.652*pasture84.x);
	}else{
		// Sub-centimetre moisture follows pores and pitched grass. Large-scale
		// retention stays attached to the mapped tree shade and low land.
		duff80=clamp(.61*forest+.33*wooded+.239*litter+1.16*(1.-canopy79),.0,1.);
		moisture80=clamp(.49*climate80.y+.315*duff80+.52*damp+.438*wet_marks-.21*dry,.0,1.);
		if(mixed80){moisture80=max(.804*damp,moisture80*(1.-.58*yellow));}
		float bank=max(verge,4.*track*(1.-track));
		grit_depth=.719*mud.b+.425*clay.b+.213*grit_pair.x+.256*grit_pair.y;
		track=clamp(track+bank*(.34*mud.a+.427*grit_depth-.576*leaf.b),.0,1.);
		track=max(track,packed_earth);
		debris80=.189+.811*smoothstep(-.176,.194,.642*drift.x+.421*macro.r-.281*fleck.y+.261*flow80.y);
		gravel=clamp(gravel*debris80+.33*bank*smoothstep(.073,.194,grit_depth),.0,1.);
		float bare=.632*drift.y-.472*leaf.b+.327*leaf.a-.397*fleck.y+.296*macro.x+.287*clay.b;
		subsoil=max(.481*bank,smoothstep(.011,.386,bare+.247*duff80+.149*dry));
		// A three-cell road is six metres wide. Pair two faint wheel marks on
		// either side instead of drawing one cart with a four-metre axle.
		// Narrow paths retain only the outer scuff. All widths are in metres.
		vec2 d_road=vec2(dFdx(shoulder.x),dFdy(shoulder.x));
		float axle=rut_axis-1.671+.173*flow80.x-.168*flow80.y+.05*fleck.y+.041*mud.a;
		float lateral=abs(axle)-.625;
		float half_w=.119+.073*moisture80;
		float width=half_w+min(.12,.43*max(span80.x,span80.y));
		float groove=1.-smoothstep(.015,width,abs(lateral));
		float marks=.142+.816*smoothstep(-.221,.214,.821*drift.x+.413*flow80.x+.328*macro.y-.371*grit_depth);
		marks*=1.-.38*smoothstep(-.17,.19,axle);
		rut=clamp(groove*marks+pressure*(.618+.291*fleck.y),.0,1.);
		wheel_tilt=crossfall80(dx80,dy80,d_road)*groove*marks*sign(axle)*lateral/width*(.346+.326*moisture80);
	}
	// A fully covered bed contributes no grass colour to the final material.
	bool herbs=FORT_LANES || max(max(track,town),field)<1.;
	vec3 grass=vec3(0.);
	if(herbs){
		grass=mix(vec3(.023,.055,.037),vec3(.084,.138,.063),sun_weed);
		grass=mix(grass,vec3(.192,.147,.071),dry*.69);
		grass=mix(grass,vec3(.04,.113,.078),damp*.652);
		grass=mix(grass,vec3(.123,.102,.057),smoothstep(.041,.412,leaf.a+.123*fleck.y+forest*.11)*(.29+.518*forest));
		grass*=1.+.499*grit+mix(1.32,.607,far_view)*leaf.b+.076*fleck.x;
		float cool=mix(.146,.37,forest)*smoothstep(-.23,.31,-macro.y+drift.x*.28);
		grass*=mix(vec3(1.),vec3(.694,.874,.982),cool);
		grass*=1.-(forest*.136+.081*wooded);
	}
	vec3 lane=mix(vec3(.098,.074,.054),vec3(.179,.145,.104),.5+.35*fleck.r+.51*drift.x+.19*macro.r);
	lane*=mix(vec3(.937,.981,1.018),vec3(1.19,1.049,.84),dry);
	lane=mix(lane,vec3(.196,.181,.146),gravel*(.512-.123*far_view));
	lane*=1.+.56*grit+.214*macro.y+mud.b*(1.-.665*far_view)-.195*rut;
	if(FORT_LANES){
		// Beneath the canopy, green moss and dry grass overlie a dark mineral
		// bed. The individual cast leaves and the root collars remain separate.
		float forest_mat=smoothstep(.005,.212,forest+.731*(1.-canopy79)+.537*damp);
		float blades=smoothstep(.083,.323,leaf.b-.192*leaf.a+.206*fleck.x);
		float straw=smoothstep(.086,.331,leaf.a+.36*leaf.b+.184*drift.y);
		vec3 duff=mix(vec3(.086,.064,.04),vec3(.052,.044,.027),forest_mat);
		duff*=1.+.884*mud.b+.349*drift.y+.322*grit_pair.y;
		grass*=vec3(1.077,.919,.756)*(1.+.438*leaf.b+.243*grit_pair.x+.181*grit_pair.y);
		grass=mix(grass,duff,subsoil*(.616+.251*forest_mat));
		grass=mix(grass,vec3(.154,.156,.064)*(1.+.7*leaf.b),blades*(.366-.167*far_view));
		grass=mix(grass,vec3(.164,.107,.042)*(1.+.915*leaf.b),straw*(.338+.181*forest_mat));
		// Ground and the matching real clumps keep the same outline beyond
		// blade resolution. Warm seed heads on a cool bed, straw in sheltered lee.
		vec3 turf=mix(vec3(.021,.053,.026),vec3(.101,.145,.043),sun_weed);
		turf*=1.+.535*drift.y+.79*leaf.b+.368*grit_pair.y;
		grass=mix(grass,turf,pasture84.x*(.498+.286*far_view));
		vec3 mulch=mix(duff,vec3(.169,.104,.036)*(1.+.65*leaf.a+.82*clay.b),straw);
		grass=mix(grass,mulch,.633*pasture84.z);
		lane*=vec3(.984,.951,.934)*(1.+grit_depth*(.64-.247*far_view));
		lane=mix(lane,vec3(.173,.117,.066)*(1.+.621*mud.b+.563*clay.b+.618*grit),.617*pasture84.y);
		lane*=1.-.177*moisture80-.193*smoothstep(.174,.421,-clay.b-.324*clay.a+.349*drift.y);
		lane*=1.-.171*rut*max(0.,1.-1.41*mud.b);
		// Split flint and its shaded lip follow the silt normals. The
		// dark mineral rim survives in damp gravel beside the pale steps.
		float flint=smoothstep(.079,.308,mud.b+.636*mud.a+.161*grit_pair.x);
		float socket=smoothstep(.127,.378,mud.a*.437-mud.b+.124*grit_pair.y);
		lane*=1.-socket*(.22-.073*far_view);
		lane=mix(lane,vec3(.241,.222,.186)*(1.+.681*mud.b+.281*fleck.y),flint*.424);
	}else{
		verge80(clay,mud,leaf,drift,fleck,duff80,subsoil,moisture80,grit_depth,rut,packed_earth,
			vec2(debris80,ochre80),herbs,grass,lane);
		// Campaign UVs are otherwise vacant. Use the same growth footprint
		// as the stems and rosettes so they still read at the strategy zoom.
		if(herbs && seedbed91){
			float sod=clamp(course.x*(1.+.493*drift.y+.834*leaf.a+.648*leaf.b-.417*clay.b),0.,1.);
			vec3 turf=mix(vec3(.015,.036,.015),vec3(.103,.143,.046),sun_weed);
			vec3 sheaves=vec3(.168,.113,.043)*(.839+.502*leaf.a+.473*fleck.y);
			turf=mix(turf,sheaves,clamp(.366*dry+.769*course.y,0.,1.));
			turf*=1.+.747*leaf.b+.399*drift.y+.411*grit_pair.y;
			grass=mix(grass,turf,sod*(.567+.191*far_view));
			grass*=1.-.167*sod*smoothstep(.041,.492,clay.a-leaf.b);
		}
	}
	vec3 pigment=mix(grass,lane,track);
	vec2 relief=mix(transpose(rotate)*leaf.rg*.92,mud.rg*(1.-.37*rut),track);
	if(FORT_LANES){
		float loose=(1.-track)*subsoil;
		relief=relief*(1.261-.365*loose-.144*far_view)+mud.rg*(loose*.579);
		relief+=clay.rg*(.17+.461*max(track,loose)-.164*pasture84.y);
		grove_path79(x,span80,field79,drift,fleck,mud,leaf,grit_depth,lane,pigment,relief,track,rut);
	}else{
		float loose=(1.-track)*subsoil;
		relief=relief*(1.151-.317*loose-.236*packed_earth)+mud.rg*(loose*.416);
		relief+=clay.rg*(.26+.37*max(track,loose)-.184*packed_earth)+wheel_tilt;
	}
	// Grain and ploughed ridges. Blur only the small furrows at tactical distance.
	if(field>0.){
		float furrow=dot(vec2(.477,.879),x)*8.411+.863*macro.x+.283*drift.x;
		furrow+=.98*flow80.x+.762*flow80.y+.277*clay.b;
		if(seedbed91){
			float bend91=.171*sin(.197*x.x+.281*x.y)+.133*sin(.117*x.y-.34*x.x);
			furrow=(dot(normalize(vec2(.477,.879)),x)-bend91)*8.411+.38*drift.x+.363*clay.b+.23*mud.a;
		}
		float groove=.5+.5*sin(furrow);
		if(seedbed91){
			float intact91=smoothstep(-.53,.36,.644*drift.y+macro.y+.916*leaf.b);
			groove=mix(.474+.461*clay.b+.329*drift.x,groove,.192+.586*intact91);
		}
		vec3 barley=mix(vec3(.159,.122,.066),vec3(.294,.268,.095),.47+.633*macro.x+.333*drift.x);
		barley*=1.+.91*leaf.b+.171*grit+(.12-.271*groove)*(1.-.6*far_view);
		if(!FORT_LANES){
			float hollows=smoothstep(.498,.97,groove+.743*mud.b+.521*drift.x+.372*clay.b);
			barley=mix(barley,lane*(.817-.16*rain),(.498+.276*rain)*hollows);
			// Green seed, warm ears, narrow umber hollows. Suppress the very
			// regular row differences first when pixel coverage falls away.
			vec3 seedbed=mix(vec3(.051,.067,.023),vec3(.204,.163,.057),.452+.394*macro.y+.501*leaf.a);
			seedbed*=1.+.622*leaf.b+.481*grit+.327*drift.x;
			barley=mix(barley,seedbed,clamp(course.x*.557+course.y*.276,0.,1.));
			relief=mix(relief,mud.rg+clay.rg*.493,hollows*field);
			if(seedbed91){
				// A cut plot exposes darker, rougher earth. The live stalks
				// and broken straw place their own shadow into the growth map.
				float roots93=clamp(course.x*(.681+.574*leaf.b+.41*drift.y+.419*grit),.0,1.);
				vec3 loam93=mix(vec3(.071,.052,.031),vec3(.085,.091,.04),clamp(.562+.422*macro.y+.437*drift.y,0.,1.));
				loam93*=1.+.809*mud.b+.526*clay.b+.263*grit_pair.y+.28*drift.y;
				vec3 mulch93=vec3(.192,.132,.044)*(1.+.484*leaf.a+.327*clay.a+.792*leaf.b);
				float broken93=smoothstep(.093,.38,leaf.a+.312*grit_pair.x+.416*leaf.b);
				barley=mix(barley,loam93,.462-.176*roots93+.096*hollows);
				barley=mix(barley,mulch93,(.293+.279*course.y)*broken93);
				barley*=1.-.511*roots93*(.973-.522*groove);
				relief+=field*(leaf.rg*.429+mud.rg*.217);
			}
		}
		pigment=mix(pigment,barley,field);
		relief+=field*cos(furrow)*vec2(.042,.077)*(seedbed91?.31+.429*course.x:1.);
	}
	vec3 flagstone=vec3(0.);
#ifdef MENGZHOU90
	float street_wet90=0.;
#endif
	float joint_depth=0.;
	float paving_wear=0.;
	if(FORT_LANES){
		vec2 footprint=span80;
		if(town>0.){
			// Displaced clay and chipped stone stay registered with their
			// height intersections when viewed from the lower stair.
			vec2 face_shift=(stone_coord-slab_base)*6.17284;
			vec2 slab=x+.017*drift+.014*fleck+.0043*grit_pair+.482*face_shift;
			vec4 block79=court_blocks79(slab,footprint,rock,mud,grit_pair);
			float seam=block79.b;
			joint_depth=seam*town;
			float polish=smoothstep(.019,.451,.719*rock.a+.628*macro.r+.38*drift.x+.62*bearing);
			paving_wear=town*(.62*polish+.38*block79.a)*(1.-seam);
			float dust=clamp(.139+.571*(1.-town)+.217*rut+.339*fleck.y-.277*drift.x,.0,.78);
			float moss=smoothstep(.086,.413,-.537*drift.y-.337*rock.a+.192*macro.x+.414*leaf.b+.264*grit_pair.y+.182*rain);
			vec3 bed_hue=mix(vec3(.067,.051,.037),vec3(.058,.071,.029),moss);
			bed_hue*=.906+.877*mud.b+.364*grit_pair.x;
			flagstone=mix(vec3(.061,.068,.073),vec3(.133,.149,.147),.428+.26*yard+.594*macro.y);
			flagstone*=mix(vec3(.856,.923,.986),vec3(1.192,1.081,.993),block79.a);
			flagstone*=.863+.247*block79.a+.314*grit+(.866*rock.b+.324*mud.b+.207*grit_pair.x)*(1.-.349*far_view);
			flagstone=mix(flagstone,lane,.438*dust);
			flagstone=mix(flagstone,bed_hue,.818*seam);
			pigment=mix(pigment,flagstone,town);
			relief=mix(relief,block79.rg+rock.rg*(.782-.247*polish)+mud.rg*(.189+.334*seam),town);
		}
	}else if(town>.0){
		vec2 slab=x+.012*drift+.009*fleck+.004*grit_pair+2.683*(stone_coord-slab_base);
		vec4 block=kiln80(slab,span80,clay,rock,grit_pair);
		float pressure80=clamp(.55*route.r+.46*rut+.24*yard+.28*pressure,.0,1.);
		street80(block,rock,clay,mud,macro,drift,town,pressure80,climate80.y+.32*rain,
			far_view,lane,pigment,relief,joint_depth,paving_wear);
		if(riverside91){
			// Jiangzhou: the tops are chipped grey clay, slate and lime.
			// Silt and seepage survive between them in the lee of the wall.
			float exposed91=clamp(.612+macro.x*.523+drift.y*.533+.496*clay.b,0.,1.);
			float silt91=smoothstep(.041,.602,.43*joint_depth+.68*mud.a-.372*rock.b+.279*drift.x);
			vec3 blue91=mix(vec3(.469,.551,.617),vec3(.863,.804,.693),exposed91);
			pigment*=mix(vec3(1.),blue91*(1.-.423*silt91),town);
			// Concentrate fines in the drip line. Moisture breaks up in
			// mortar joints and stops with the building's contact stamp.
			float lee91=town*clamp(2.48*contact+.083*drift.y,0.,1.);
			float joint91=clamp(joint_depth+.14*grit_pair.y+.25*mud.b,0.,1.);
			float bloom91=lee91*smoothstep(.128,.685,.42*joint91+.552*macro.y+
				.418*fleck.x+.282*leaf.b-.192*rock.a+.251*rain);
			vec3 lichen91=mix(vec3(.071,.056,.026),vec3(.032,.064,.018),exposed91);
			pigment=mix(pigment*(1.-.207*lee91*(.45+.55*silt91)),lichen91*(.869+.48*grit_pair.x+.35*mud.b),
				bloom91*(.293+.427*joint91));
			relief+=town*(rock.rg*.21+mud.rg*silt91*.437)+bloom91*(clay.rg*.293+mud.rg*.271);
			paving_wear*=1.-.713*bloom91;
			paving_wear*=.349+.531*exposed91*(1.-silt91);
#ifdef JIANGZHOU93
			causeway93(slab,span80,rock,clay,mud,leaf,macro,drift,fleck,grit_pair,contact,town,
				pigment,relief,joint_depth,paving_wear);
#endif
		}
#ifdef MENGZHOU90
		if (x.x>87.) {
			street_wet90=wet_pavers90(slab,span80,town,block,rock,clay,mud,macro,drift,fleck,grit_pair,
				contact,far_view,pigment,relief,joint_depth,paving_wear);
		}
#endif
	}
	if(FORT_LANES && yard>0.){
		// Paired dressed stone kerbs flank the broad line before the hall.
		float forecourt=smoothstep(63.1,67.6,x.y)*(1.-smoothstep(86.8,89.5,x.y))*yard;
		float base=abs(x.x-37.);
		float rim=abs(base-(1.94+.018*drift.y));
		float band=1.-smoothstep(.124,.161+far_view*.093,rim);
		float edge=1.-smoothstep(.013,.042+far_view*.084,abs(rim-.153));
		float joint=1.-smoothstep(.0,.034,abs(fract(x.y*.735+.13)-.5));
		float flat_wear=(1.-smoothstep(1.743,1.83,base))*forecourt;
		vec3 centre=mix(lane,flagstone*.996,.841);
		pigment=mix(pigment,centre,.574*flat_wear);
		pigment=mix(pigment,vec3(.147,.127,.091)*(1.+.93*rock.b+.62*grit-.177*joint),.772*band*forecourt);
		pigment*=1.-.26*edge*forecourt;
		relief+=rock.rg*.183*band*forecourt;
	}
	if(FORT_LANES){
		pigment=mix(pigment,vec3(.172,.132,.076)*(1.+1.49*mud.b+.77*grit),.522*landing);
		pigment*=1.-.116*grooves;
		relief+=(mud.rg*.28*grooves+wheel_tilt)*(1.-town);
	}
	pigment=mix(pigment,vec3(.119,.089,.043)*(1.+1.44*leaf.b),litter*.48);
	pigment*=1.-.059*verge-.12*pressure-.114*wet_marks;
	vec3 shale_dir=vec3(rock.r,.0,rock.g);
	vec2 cliff_uv=vec2(-1.31*dFdx(p.y),-1.31*dFdy(p.y));
	if (nh.y<.954 && exposed){
		vec3 axis=pow(abs(nh),vec3(4.));
		axis/=max(.01,axis.x+axis.y+axis.z);
		// Preserve the lateral gradients on the first fragment of an outcrop.
		vec4 u=textureGrad(shale,vec2(p.z,-p.y*1.31)*.17,
			vec2(dx80.y,cliff_uv.x)*.17,vec2(dy80.y,cliff_uv.y)*.17)-.5;
		vec4 v=textureGrad(shale,vec2(p.x,-p.y*1.31)*.17,
			vec2(dx80.x,cliff_uv.x)*.17,vec2(dy80.x,cliff_uv.y)*.17)-.5;
		rock=axis.y*rock+axis.x*u+axis.z*v;
		shale_dir=axis.y*shale_dir+axis.x*vec3(.0,-u.g,u.r)+axis.z*vec3(v.r,-v.g,.0);
	}
	vec3 stone=mix(vec3(.071,.085,.077),vec3(.189,.191,.154),.477+.81*rock.a+.51*macro.x);
	stone*=1.076+1.572*rock.b+.34*drift.x+.261*macro.y;
	if(!FORT_LANES){
		float mineral_oxide=smoothstep(-.143,.259,.43*macro.y-.49*rock.a+.322*drift.x+.371*clay.b);
		stone*=mix(vec3(.884,.929,.992),vec3(1.207,1.016,.829),ochre80*mineral_oxide);
	}
	pigment=mix(pigment,stone,cliff);
	relief=mix(relief,shale_dir.xz,cliff);
	float shore=shore_blend*(1.-.68*damp)*(1.-.52*track);
	vec3 sand=mix(vec3(.229,.174,.108),stone,.31*gravel+.181);
	sand*=.982+1.07*mud.b+.83*grit;
	pigment=mix(pigment,sand,shore);
	float swash80=.0;
	if(beach80){
		swash80=bank80(p.y,nh.y,town,cliff,track,damp,drift,fleck,clay,mud,leaf,stone,pigment,relief);
	}
	if(foreshore){
		// A changing sand bar and a thin wrack line follow signed distance
		// to the actual shore, including the exposed road at Yazu beach.
		float coast=(COLOR.r-.5)*9.804;
		float wave=coast+.372*drift.r+.251*leaf.b+.161*fleck.y+.114*mud.a;
		float flats=(1.-smoothstep(.297,1.774+.773*macro.r,wave))*(1.-smoothstep(.468,.861,p.y));
		float splash=1.-smoothstep(.162,.759,wave);
		float drift_line=(1.-smoothstep(.067,.282,abs(wave-.621-.221*drift.g)))*smoothstep(-.11,.16,leaf.a-macro.r);
		float speck=smoothstep(.033,.378,mud.a+.253*rock.a+.276*fleck.r);
		vec3 wash=mix(vec3(.213,.171,.104),vec3(.326,.251,.153),.5+.617*macro.g+.713*drift.g);
		wash=mix(wash,vec3(.184,.183,.17),.408*speck);
		wash*=1.+1.51*mud.b+.537*rock.b+.279*fleck.g+.327*drift.r;
		wash=mix(wash,vec3(.126,.11,.065)*(1.+.812*leaf.b+.654*mud.b),.766*drift_line);
		pigment=mix(pigment,wash,.879*flats);
		relief=mix(relief,mud.rg*.993+rock.rg*speck*.723,.591*flats);
		damp=max(damp,splash*.768);
	}
	// Wheel ruts, the grass border and the flat reaches of the bank share
	// one relief sample, displaced by exactly the same parallax as the soil.
	vec2 wear81=vec2(0.);
	if(track_ready81 && range_m<43. && town<1. && cliff<1.){
		float exposed=max(track,.78*subsoil+.19);
		float strength=(1.-town)*(1.-cliff)*(1.-.66*field)*inside
			*(1.-smoothstep(17.,43.,range_m))*smoothstep(-.02,.165,p.y);
		wear81=pressed81(mud_coord,mdx,mdy,strength,exposed,drift,grit_pair,clay.b,relief,pigment);
	}
	float tideline=1.-smoothstep(.011,.261,p.y+.042*fleck.r);
	// Fine mineral lines follow bed elevation rather than painted tile
	// distance. Moisture settles into the lower hollows, leaving dry knobs
	// and traces of green silt above the moving waterline.
	float waterline90=0.;
	if((foreshore || beach80) && p.y<.294){
		float rim90=p.y+.042*fleck.r+.075*drift.r+.034*leaf.b+.018*mud.a;
		float bench90=(1.-smoothstep(.057,.231,rim90))*(1.-.912*cliff)*(1.-track)*(1.-town);
		float stain90=1.-smoothstep(.004,.059,abs(rim90-.076));
		float moss90=smoothstep(-.051,.201,.54*drift.g+.832*leaf.a+.39*rock.a);
		vec3 silt90=mix(vec3(.064,.046,.025),vec3(.052,.071,.026),moss90);
		silt90*=.973+.617*mud.b+.384*fleck.g;
		pigment=mix(pigment,silt90,bench90*(.24+.421*stain90+.212*moss90));
		waterline90=bench90*(.621+.379*stain90);
	}
	float marsh=max(damp,tideline);
	float surface_bed=mud.a;
	if(FORT_LANES){
		// Water stays below the high faces, following the same B channel
		// used by height_intersection rather than the buried clay texture.
		surface_bed=mix(.392*mud.a+.413*mud.b+.195*clay.b,.873*rock.b+.121*rock.a,town)-.27*joint_depth;
	}else{
		float silt_z=.645*mud.b+.224*clay.b+.131*mud.a;
		float masonry_z=.678*rock.b+.184*clay.b+.173*rock.a;
		surface_bed=mix(silt_z,masonry_z,town)-.392*joint_depth-.087*packed_earth;
	}
	surface_bed+=wear81.x*.76;
	float pool=smoothstep(.92,.996,nh.y)*smoothstep(.069,.39,-.75*drift.r-.65*surface_bed+.29*rut+.26*wet_marks);
	if(FEN_EDGE && damp>.0){
		// Low channels stay glossy between higher sedge mats. Derive the
		// irregular edge from the real mud bed in stable ground coordinates.
		float bottom93=1.-smoothstep(.181,.417,p.y+.128*macro.y+.153*drift.x+.063*clay.a);
		float bed93=clamp(course.x*(.853+.337*leaf.b+.562*drift.y),.0,1.);
		float mud93=bottom93*damp*(1.-.893*track);
		float bank93=smoothstep(.22,.762,bed93-.359*mud.a+.272*grit_pair.x);
		vec3 swamp93=mix(vec3(.064,.052,.031),vec3(.036,.065,.018),bank93);
		swamp93*=1.+.622*mud.b+.518*leaf.b+.319*drift.y+.256*grit;
		pigment=mix(pigment,swamp93,mud93*(.438+.282*bank93));
		float film93=smoothstep(.941,.998,nh.y)*(1.-bank93)*mud93;
		float salt93=smoothstep(-.067,.224,-.675*surface_bed-.43*drift.y+.413*fleck.y);
		pool=max(pool,film93*salt93);
		pigment*=1.-.374*film93*salt93;
	}
	float local_film85 = .0;
	if (shower_count85 > 0) {
		local_film85 = shower_film85(x, drift.x+.28*mud.b);
		if (local_film85 > .0) {
			float open85 = 1. - step(.001,textureLod(rooftops,x/extent,0.).r);
			local_film85 *= open85 * (1.-cliff) * (1.-smoothstep(.0,1.,boundary));
			pigment *= 1. - local_film85*vec3(.079,.068,.038);
		}
	}
	float wet=clamp(.604*rain+.714*marsh+pool*(rain*.36+damp*.32),0.,1.);
	wet=max(wet,local_film85*(.67+.283*pool));
	float film80=.0;
	if(FORT_LANES){
		// A film collects in hoof marks and cracked stone before reaching
		// the raised faces. Retain rough patches between slick patches.
		float low=clamp(.74*joint_depth+.422*rut+.219*subsoil-.827*grit_depth,.0,1.);
		wet=clamp(wet+.21*moisture80+rain*(.427*low-.078*paving_wear+.11*town*pool),.0,1.);
		film80=smoothstep(.31,.86,pool)*smoothstep(.452,.867,wet+.13*moisture80);
		relief*=1.-.842*film80;
		pigment*=1.-.168*film80;
	}else{
		float low=clamp(.131+.661*joint_depth+.27*rut+.28*subsoil-.693*surface_bed,.0,1.);
		float seep=moisture80*(.191+.32*pool)+.321*wet_marks+.26*swash80;
#ifdef MENGZHOU90
		seep+=street_wet90*(.582-.324*rain);
#endif
		wet=clamp(wet+seep+rain*(.326*low-.107*paving_wear),.0,1.);
		// The sheen is continuous in a filled rut; dry gravel remains broken.
		film80=smoothstep(.317,.87,pool)*smoothstep(.438,.829,wet+.13*moisture80);
		relief*=1.-.887*film80;
		pigment*=1.-.17*wet-.222*film80;
	}
	pigment=mix(pigment,vec3(.061,.086,.058)*(1.+.86*mud.b),.392*marsh);
	pigment*=1.-.258*wet-.13*tideline;
	// Mineral grains, grooves and wet films respond at different scales.
	// Keep low-frequency breakup at range, attenuate fine slope noise.
	float mineral=max(cliff,max(track,town));
	float micro_height=mix(leaf.b,mud.b,mineral);
	if(FORT_LANES){
		micro_height=mix(micro_height+.199*clay.b,.826*rock.b+.174*grit_depth,max(cliff,town)*(1.-joint_depth));
	}else{
		micro_height=mix(.812*micro_height+.283*clay.b,rock.b,max(cliff,.72*town))-.152*joint_depth;
	}
	micro_height+=wear81.x;
	float cavity=clamp(.36-2.03*micro_height-.71*fleck.r-.42*drift.r,.0,1.);
	float bed=clamp(.57+.63*macro.g+.92*drift.x-.35*mud.a,.0,1.);
	pigment*=mix(1.044,.863,cavity*.56+bed*.44);
	// Slightly cooler flats and warm worn centres leave broad quiet areas
	// between units. Only surface pigments change, never the visibility mask.
	float sheltered=max(forest*.61,clamp(1.-canopy79,.0,.7));
	pigment*=mix(vec3(.962,.977,.992),vec3(.684,.836,.961),sheltered);
	// Ambient colour gathers at the boundary between path and undergrowth.
	// The low frequency shape stays fixed when the camera moves.
	float grass_edge=(1.-town)*(1.-cliff)*(1.-track*.84);
	float pool_sky=smoothstep(-.14,.28,-macro.y+.37*drift.g+.21*macro.x);
	pigment*=mix(vec3(1.),vec3(.751,.91,1.069),pool_sky*grass_edge);
	// Pale road chalk and grass seed heads merge at a distance. Keep the
	// earth a single consistent tone through changing sun and rain.
	float path_value=mix(.353,.242,max(.87*track,town));
	pigment*=1.+path_value*(far_view*.683+.317);
float rough_grain126=.0;
#ifndef PROJECT87
	// Keep tracks, fallen leaves, demolition and fog in their original layers.
	// Each material has a different physical scale. Use the same low frequency
	// flow as its parent bed, including along the wet edge of a road.
	float surface126=tooth126(span80)*(.74+.19*far_view);
	vec4 hay126=blade_bed126(local80-slope,drift);
	vec4 mud126=river_loam126(local80+slope,macro);
	vec4 rock126=split_stone126(local80,drift.yx);
	float stone126=clamp(max(town,.87*cliff),.0,1.);
	float dust126=clamp(max(track,.77*arid)+.27*dry+.081*gravel,.0,1.);
	float coarse126=smoothstep(.017,.39,p.y+.14*macro.y)*(1.-.41*field);
	float cut126=clamp((.154+.84*stone126)*joint_depth,.0,.79);
	vec3 fibres126=culms126(hay126,surface126);
	vec3 grit126=gravel126(mud126,surface126);
	vec3 slabs126=schist126(rock126,surface126);
	// Exposed corners are paler, polished and intermittently chipped. The
	// underlying slope already contains the slight rocking of individual slabs.
	float rim126=smoothstep(.056,.189,length(relief))*town*(1.-cut126);
	float lichen126=smoothstep(.096,.387,.51*rock126.a-.58*drift.y+.335*macro.y+.536*leaf.b+.151*damp);
	float fracture126=smoothstep(.047,.21,-rock126.b+.13*drift.y+.14*clay.a);
	float chalk126=smoothstep(.052,.321,rock126.b+.68*rock126.a-.16*grit_pair.y);
	float tip126=smoothstep(.073,.243,hay126.a+.242*macro.x+.422*drift.g+.46*leaf.b);
	float tuft126=smoothstep(-.073,.263,.481*drift.x-.41*macro.g-.127*damp+.44*hay126.b+.164*leaf.b);
	fibres126*=mix(vec3(.755,.871,.811),vec3(1.153,1.124,.946),tuft126);
	fibres126*=1.+vec3(.273,.084,-.143)*tip126;
	grit126*=1.+.124*gravel-.128*rut-.109*smoothstep(.19,.62,-.77*drift.x-mud126.a);
	slabs126*=1.+.183*rim126+.138*chalk126-.211*fracture126;
	slabs126*=mix(vec3(1.),vec3(.626,.819,.533),lichen126*(cut126+.39*rim126));
	vec3 tone126=mix(mix(fibres126,grit126,dust126),slabs126,stone126);
	tone126*=1.-.296*cut126;
	rough_grain126=mix(.081*hay126.a-.044*tip126,mix(-.134*mud126.a,
		.092*fracture126-.059*chalk126-.091*rim126-.041*paving_wear,stone126),max(dust126,stone126));
	pigment*=mix(vec3(1.),tone126,.52+.48*coarse126);
	vec2 grains126=mix(mix(hay126.rg*.51,mud126.rg*.691,dust126),rock126.rg*.836,stone126);
	relief+=grains126*(.72+.28*coarse126)*(1.-.47*cut126)*(1.-.77*film80);
#endif
	float snow_cover=.0;
	if(!FORT_LANES && climate80.w>.0){
		snow_cover=snow80(canopy79,p.y,nh.y,town,track,rut,wet,macro,drift,clay,mud,pigment,relief);
	}
	relief*=mix(1.24,.478,far_view)*(1.-.607*wet*pool);
	// Newly struck grit darkens first. In ruts, pooling water breaks into tiny moving highlights.
	float droplet84 = .0;
	if ((rain > .42 || local_film85 > .0) && range_m < 64.) {
		float open84 = 1. - step(.001,textureLod(rooftops,x/extent,0.).r);
		float wet84 = max(smoothstep(.42,.94,rain),local_film85) * (1.-smoothstep(20.,64.,range_m)) * open84;
		wet84 *= (1. - cliff) * (1. - snow_cover) * smoothstep(-.02,.11,p.y);
		vec4 hit84 = rain_contact84(x,rain > .42 ? drop_time : shower_time85,min(.118,max(span80.x,span80.y)),wet84);
		float puddle84 = .727*film80 + .41*rut*pool;
		droplet84 = rain_soil84(hit84,max(paving_wear, town),puddle84,pigment,relief);
	}
	vec3 delta=(VIEW_MATRIX*vec4(relief.x,shale_dir.y*cliff,relief.y,0.)).xyz;
	NORMAL=normalize(NORMAL+delta-NORMAL*dot(NORMAL,delta));
	float rooted79=ground_contact79(field79,range_m,contact,town,track,wet,leaf,mud,fleck,pigment);
	float fallen79=.0;
	if(FORT_LANES){fallen79=hall_litter79(x,span80,range_m,mud,leaf,pigment);}
	pigment*=max(.45,canopy79)*surface_daylight(p);
	pigment*=1.-contact*vec3(.497,.459,.381);
	float aperture=1.;
	if (valley_baked) {
		vec4 field=bounce87;
		vec3 return_light=field.rgb*field.rgb;
		vec3 response=vec3(field.a)+return_light;
		float energy=dot(response,vec3(.233,.686,.081));
		// Adhesion to the ground is strongest below sheltered eaves and rocks.
		// The contribution of direct sun and moving shadows stays dynamic.
		aperture=mix(1.,clamp(.208+.792*energy,.18,1.),inside);
		vec3 chroma=clamp((response+.116)/(.116+energy),vec3(.693),vec3(1.306));
		pigment*=mix(vec3(1.),chroma,inside*.74);
	}
	float grey=dot(pigment,vec3(.231,.635,.134));
	ALBEDO=seen*max(vec3(.001),mix(vec3(.83,.97,1.102)*grey,pigment,seen));
	ROUGHNESS=clamp(.895+.192*(cavity-.55)-.109*gravel-.128*town-.061*rut-.292*wet-.249*pool*wet,.268,.962);
	AO=aperture*(1.-.19*cavity-.083*verge-.082*rut)*(1.-.57*contact);
	if(FORT_LANES){
		float pores=.19*clay.a*(1.-max(cliff,town))+.049*pasture84.x-.071*pasture84.y;
		ROUGHNESS=clamp(ROUGHNESS+pores-.141*paving_wear+.083*joint_depth+.14*grit_depth-.095*pool*wet-.114*film80,.184,.975);
		AO*=(1.-.267*joint_depth)*(1.-rooted79*aperture)*(1.-.53*fallen79);
	}else{
		float gloss=.163*paving_wear+.036*packed_earth+.092*pool*wet+.076*swash80+.153*film80;
		float granular=.218*clay.a*(1.-cliff)+.078*joint_depth+.051*subsoil;
		if(riverside91){
			float banks91=town*(1.-.91*rain)*(1.-.826*film80);
			granular+=banks91*(.169+.052*drift.x+.064*joint_depth);
			gloss*=1.-.564*banks91;
		}
		ROUGHNESS=clamp(mix(ROUGHNESS+granular-gloss,.762+.136*clay.a,snow_cover),.184,.975);
		AO*=(1.-(.256*joint_depth+.062*subsoil)*(1.-.64*snow_cover))*(1.-rooted79*aperture);
	}
	ROUGHNESS=clamp(ROUGHNESS+(wear81.y+rough_grain126)*(1.-film80)*(1.-snow_cover)-.169*droplet84,.184,.975);
	// Wet clay has a broad broken highlight. Never form a second
	// specular image of the sun on an irregular bank.
	ROUGHNESS=mix(ROUGHNESS,max(ROUGHNESS,.398+.084*clay.a),waterline90);
	AO_LIGHT_AFFECT=.183;
	// Cool haze over unscouted terrain, without revealing hidden agents.
	EMISSION=vec3(.006,.013,.021)*(1.-seen);
	if(FORT_LANES){
		float dry_f0=mix(.253,.384,mineral)+.049*paving_wear;
		SPECULAR=seen*mix(dry_f0,.357,wet);
	}else{
		// sunlight79 converts to F0 = .16 S². Water tends to .0204,
		// polished ceramic to .033. Both daylight and lamps use this value.
		float dry_f0=mix(.264,.411,mineral)+.046*paving_wear;
		SPECULAR=seen*mix(mix(dry_f0,.357,wet),.332,snow_cover);
	}
#ifdef BANK87
	}
#endif
#endif
#ifdef BANK87
	if(layer87>0.){
		vec2 uv87=p.xz/extent;
		float extent87=1.-smoothstep(0.,6.,edge87);
		vec4 paint87=texture(dry_earth87,atlas87);
		vec4 slope87=texture(dry_slope87,atlas87);
		// Demolition, lumber, fog-of-war and sunlight still follow live data.
		vec4 roots87=sample_contact79(uv87,extent87);
		float pad87=texture(foundations,uv87).r*extent87;
		float vision87=mix(texture(sight,uv87).r,.32,smoothstep(.0,8.,edge87));
		float shadow87=max(.45,shoulder.y*(1.-roots87.b));
		vec3 color87=paint87.rgb*shadow87*(1.-pad87*vec3(.497,.459,.381));
		// On the dry low-cost path the large relief is already in the atlas.
		// The cached dry specular response distinguishes soil from vegetation.
		// Preserve slate for worn paving even when the diffuse colour is warm.
		vec4 crop126=blade_bed126(p.xz,vec2(0.));
		vec4 fleck126=river_loam126(p.xz,vec2(0.));
		vec4 shale126=split_stone126(p.xz,vec2(0.));
		float crop_zone126=1.-smoothstep(.266,.367,slope87.a);
		float canopy126=max(crop_zone126,smoothstep(.001,.041,paint87.g-paint87.r));
		float cover126=(1.-crop_zone126)*(1.-smoothstep(.009,.039,paint87.r-paint87.b));
		float fineness126=.75*tooth126(fwidth(p.xz));
		vec3 dirt126=mix(gravel126(fleck126,fineness126*.745),culms126(crop126,fineness126),canopy126);
		color87*=mix(dirt126,schist126(shale126,fineness126),cover126);
		float grey87=dot(color87,vec3(.231,.635,.134));
		vec3 hue87=vision87*max(vec3(.001),mix(vec3(.83,.97,1.102)*grey87,color87,vision87));
		vec2 tilt87=(slope87.rg-.5)/.87;
		tilt87+=mix(mix(fleck126.rg*.32,crop126.rg*.26,canopy126),shale126.rg*.33,cover126);
		vec3 d87=(VIEW_MATRIX*vec4(tilt87.x,0.,tilt87.y,0.)).xyz;
		vec3 n87=normalize(base87+d87-base87*dot(base87,d87));
		NORMAL=normalize(mix(NORMAL,n87,layer87));
		ALBEDO=mix(ALBEDO,hue87,layer87);
		ROUGHNESS=mix(ROUGHNESS,slope87.b,layer87);
		AO=mix(AO,paint87.a*(1.-.57*pad87),layer87);
		SPECULAR=mix(SPECULAR,vision87*slope87.a,layer87);
		AO_LIGHT_AFFECT=.183;
		EMISSION=vec3(.006,.013,.021)*(1.-vision87);
	}
#endif
	RECEIVE_SUN(p);
}
