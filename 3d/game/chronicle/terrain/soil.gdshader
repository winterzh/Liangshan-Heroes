shader_type spatial;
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
uniform float arid;
uniform float wooded;
uniform float rain;
uniform float wind;
uniform float air_time;
#include "res://chronicle/terrain/contact79.gdshaderinc"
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
void vertex(){
	p=VERTEX;
	local_normal=NORMAL;
	shoulder=UV2;
	course=UV;
	flow80=defense?vec2(0.):meander80(p.xz+phase80);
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
void fragment(){
	vec2 x=p.xz;
	float range_m=length(VERTEX);
	float far_view=smoothstep(8.,36.,range_m);
	vec2 dx80=dFdx(x), dy80=dFdy(x);
	vec2 span80=abs(dx80)+abs(dy80);
	vec2 wall=abs(x-.5*extent)-.5*extent;
	float boundary=max(wall.x,wall.y);
	float inside=1.-smoothstep(0.,6.,boundary);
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
	vec2 slope=defense?vec2(.251,.139)*macro+vec2(.054,.027)*drift:
		flow80+vec2(.327,.069)*macro+vec2(.052,.014)*drift;
	vec2 mud_coord=(local80+slope+(defense?.061:.051)*macro.yx)*.244;
	vec2 stone_coord=(local80+.23*slope-.46*flow80.yx)*.162;
	vec2 slab_base=stone_coord;
	vec2 mdx=dFdx(mud_coord), mdy=dFdy(mud_coord);
	vec2 sdx=dFdx(stone_coord), sdy=dFdy(stone_coord);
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
	if(!defense && climate80.x>.0){
		clay=clay_sample80(mud_coord,mdx,mdy);
	}
	mat2 rotate=mat2(vec2(.7986,.6018),vec2(-.6018,.7986));
	vec4 leaf=texture(thatch,rotate*(local80-slope)*.289)-.5;
	vec2 uv=(x+.85*macro+.36*drift+.184*fleck)/extent;
	vec4 route=texture(routes,uv)*inside;
	vec4 cover_mask;
	float pressure=0., wet_marks=0., chips=0., litter=0.;
	if(exercise_masks){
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
	float grit=.31*macro.x+.251*drift.y+.18*fleck.y;
	float sun_weed=smoothstep(-.36,.36,.91*macro.x+.357*drift.y+.172*fleck.x);
	float paving=clamp(route.g+cover_mask.w*.25,0.,1.);
	float town=0.;
	float yard=smoothstep(.3,.8,cover_mask.w);
	float packed_earth=0.;
	if(defense){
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
	}
	vec3 nh=normalize(local_normal);
	float cliff=max(1.-smoothstep(.54,.937,nh.y+grit*.12),cover_mask.g*.632);
	float shore_blend=1.-smoothstep(.211,.591,p.y+.117*drift.x+.133*mud.a);
	// At .77 the coast is at least 2.647 m inland. Even the maximum
	// ripple shift (.449 m) leaves wave above the last flat (2.161 m).
	// Keep the same gradients, resolution and POM steps at visible rock.
	bool foreshore=defense && COLOR.r<.77;
	bool beach80=!defense && p.y<.611;
	bool exposed=town>0. || cliff>0. || shore_blend>0. || beach80 || (defense && (yard>0. || foreshore));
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
	vec4 field79=sample_contact79(x/extent,inside);
	float canopy79=shoulder.y*(1.-field79.b);
	float duff80=.0;
	float moisture80=.0;
	float debris80=1.;
	if(defense){
		rut=(1.-smoothstep(.031,.171,abs(rut_axis-1.04)))*(.71+.42*drift.x);
		rut+=pressure*(.56+.37*fleck.y);
		float offset=course.x+.118*macro.y+.129*drift.x+.047*fleck.y;
		bearing=1.-smoothstep(1.226,2.94,offset);
		float edge=abs(offset-(.841+.063*sin(course.y*.49+drift.y)));
		grooves=1.-smoothstep(.027,.148+.061*far_view,edge+.126*leaf.b);
		grooves*=.67+.324*sin(course.y*.217)+.37*mud.b;
		grooves*=1.-smoothstep(34.,72.,range_m);
		rut=clamp(.572*rut+.861*grooves,.0,1.);
		landing=bearing*smoothstep(65.1,70.8,x.x)*(1.-smoothstep(74.,77.7,x.x))*smoothstep(55.,60.2,x.y);
		track=max(track,max(bearing*.842,landing*.917));
		damp=max(damp,.696*landing);
		gravel+=.137*verge+.137*pressure;
		// Warm bare banks emerge between matted grass and a compacted lane.
		// Stone and straw stick out of the track, not across its packed centre.
		grit_depth=.392*grit_pair.x+.314*grit_pair.y+.643*mud.b+.146*fleck.y;
		float bank=max(verge,4.*track*(1.-track));
		track=clamp(track+bank*(.393*mud.a+.283*grit_depth-.643*leaf.b),.0,1.);
		gravel+=bank*.329*smoothstep(.052,.238,grit_depth+.36*mud.a);
		subsoil=smoothstep(.095,.453,.875*drift.y-.519*fleck.x+.248*macro.r+.412*leaf.a-.28*leaf.b);
		subsoil=max(subsoil,bank*.458);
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
	bool herbs=defense || max(max(track,town),field)<1.;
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
	if(defense){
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
		lane*=vec3(.984,.951,.934)*(1.+grit_depth*(.64-.247*far_view));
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
	}
	vec3 pigment=mix(grass,lane,track);
	vec2 relief=mix(transpose(rotate)*leaf.rg*.92,mud.rg*(1.-.37*rut),track);
	if(defense){
		float loose=(1.-track)*subsoil;
		relief=relief*(1.261-.365*loose-.144*far_view)+mud.rg*(loose*.579);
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
		float groove=.5+.5*sin(furrow);
		vec3 barley=mix(vec3(.159,.122,.066),vec3(.294,.268,.095),.47+.633*macro.x+.333*drift.x);
		barley*=1.+.91*leaf.b+.171*grit+(.12-.271*groove)*(1.-.6*far_view);
		if(!defense){
			float hollows=smoothstep(.498,.97,groove+.743*mud.b+.521*drift.x+.372*clay.b);
			barley=mix(barley,lane*(.817-.16*rain),(.498+.276*rain)*hollows);
			relief=mix(relief,mud.rg+clay.rg*.493,hollows*field);
		}
		pigment=mix(pigment,barley,field);
		relief+=field*cos(furrow)*vec2(.042,.077);
	}
	vec3 flagstone=vec3(0.);
	float joint_depth=0.;
	float paving_wear=0.;
	if(defense){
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
	}
	if(defense && yard>0.){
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
	if(defense){
		pigment=mix(pigment,vec3(.172,.132,.076)*(1.+1.49*mud.b+.77*grit),.522*landing);
		pigment*=1.-.116*grooves;
		relief+=mud.rg*.28*grooves;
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
	if(!defense){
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
	float marsh=max(damp,tideline);
	float surface_bed=mud.a;
	if(defense){
		// Water stays below the high faces, following the same B channel
		// used by height_intersection rather than the buried clay texture.
		surface_bed=mix(mud.a,.873*rock.b+.121*rock.a,town)-.27*joint_depth;
	}else{
		float silt_z=.645*mud.b+.224*clay.b+.131*mud.a;
		float masonry_z=.678*rock.b+.184*clay.b+.173*rock.a;
		surface_bed=mix(silt_z,masonry_z,town)-.392*joint_depth-.087*packed_earth;
	}
	surface_bed+=wear81.x*.76;
	float pool=smoothstep(.92,.996,nh.y)*smoothstep(.069,.39,-.75*drift.r-.65*surface_bed+.29*rut+.26*wet_marks);
	float wet=clamp(.604*rain+.714*marsh+pool*(rain*.36+damp*.32),0.,1.);
	float film80=.0;
	if(defense){
		// A film collects in hoof marks and cracked stone before reaching
		// the raised faces. Retain rough patches between slick patches.
		float low=clamp(.74*joint_depth+.422*rut+.219*subsoil-.827*grit_depth,.0,1.);
		wet=clamp(wet+rain*(.427*low-.078*paving_wear+.11*town*pool),.0,1.);
	}else{
		float low=clamp(.131+.661*joint_depth+.27*rut+.28*subsoil-.693*surface_bed,.0,1.);
		float seep=moisture80*(.191+.32*pool)+.321*wet_marks+.26*swash80;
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
	if(defense){
		micro_height=mix(micro_height,.826*rock.b+.174*grit_depth,max(cliff,town)*(1.-joint_depth));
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
	float snow_cover=.0;
	if(!defense && climate80.w>.0){
		snow_cover=snow80(canopy79,p.y,nh.y,town,track,rut,wet,macro,drift,clay,mud,pigment,relief);
	}
	relief*=mix(1.24,.478,far_view)*(1.-.607*wet*pool);
	vec3 delta=(VIEW_MATRIX*vec4(relief.x,shale_dir.y*cliff,relief.y,0.)).xyz;
	NORMAL=normalize(NORMAL+delta-NORMAL*dot(NORMAL,delta));
	// Dynamic occlusion from the ground-contact boxes, limited to revealed ground.
	float contact=texture(foundations,x/extent).r*inside;
	float rooted79=ground_contact79(field79,range_m,contact,town,track,wet,leaf,mud,fleck,pigment);
	float fallen79=.0;
	if(defense){fallen79=hall_litter79(x,span80,range_m,mud,leaf,pigment);}
	pigment*=max(.45,canopy79)*surface_daylight(p);
	pigment*=1.-contact*vec3(.497,.459,.381);
	float seen=mix(texture(sight,x/extent).r,.32,smoothstep(.0,8.,boundary));
	float aperture=1.;
	if (valley_baked) {
		vec4 field=texture(valley_transfer,x/extent);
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
	if(defense){
		ROUGHNESS=clamp(ROUGHNESS-.141*paving_wear+.083*joint_depth+.14*grit_depth-.095*pool*wet,.184,.975);
		AO*=(1.-.267*joint_depth)*(1.-rooted79*aperture)*(1.-.53*fallen79);
	}else{
		float gloss=.163*paving_wear+.036*packed_earth+.092*pool*wet+.076*swash80+.153*film80;
		float granular=.218*clay.a*(1.-cliff)+.078*joint_depth+.051*subsoil;
		ROUGHNESS=clamp(mix(ROUGHNESS+granular-gloss,.762+.136*clay.a,snow_cover),.184,.975);
		AO*=(1.-(.256*joint_depth+.062*subsoil)*(1.-.64*snow_cover))*(1.-rooted79*aperture);
	}
	ROUGHNESS=clamp(ROUGHNESS+wear81.y*(1.-film80)*(1.-snow_cover),.184,.975);
	AO_LIGHT_AFFECT=.183;
	// Cool haze over unscouted terrain, without revealing hidden agents.
	EMISSION=vec3(.006,.013,.021)*(1.-seen);
	SPECULAR=seen*(.186+.064*mineral+.151*wet);
	if(defense){
		SPECULAR+=seen*wet*.124*pool;
	}else{
		// sunlight79 converts to F0 = .16 S². Water tends to .0204,
		// polished ceramic to .033. Both daylight and lamps use this value.
		float dry_f0=mix(.264,.411,mineral)+.046*paving_wear;
		SPECULAR=seen*mix(mix(dry_f0,.357,wet),.332,snow_cover);
	}
	RECEIVE_SUN(p);
}
