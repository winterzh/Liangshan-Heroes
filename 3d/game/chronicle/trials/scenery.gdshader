shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// R 为离路心的距离场，G 为靠近石墙、树干的接触遮蔽，B 为河岸湿土。可战斗的台地始终在 Y=0。
uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D thatch : filter_linear_mipmap, repeat_enable;
uniform sampler2D silt : filter_linear_mipmap, repeat_enable;
uniform sampler2D shale : filter_linear_mipmap, repeat_enable;
uniform int season;
uniform bool hills = false;
uniform vec2 shift;
varying vec2 metre;
varying float bank;

void vertex() {
	// 路网和岸线均以本块地形的局部中心为准，战场平移不移动水岸。
	metre = VERTEX.xz + vec2(12., 7.);
	// 纵深营地与外围村舍留出实地。所有可行走区域都在同一高度。
	float east = season == 1 ? 55. : season == 2 ? 50. : 51.;
	float distance_m = max(-15. - metre.y, metre.x - east);
	float ripple = .53 * sin(metre.x * .731 + metre.y * .318) + .422 * cos(metre.y * 1.19 - metre.x * .385);
	float fringe = smoothstep(.12, 2.83, distance_m + .56 * ripple);
	float shoal = smoothstep(.11, 1.66, distance_m);
	// 水岸下倾前给壁垒、门楼、竹丛留出实地。
	VERTEX.y = -.98 * fringe - .29 * shoal;
	bank = -VERTEX.y;
	if (hills) {
		vec2 p = metre - vec2(12., 7.);
		float r = length(p);
		float edge = r + 1.23 * sin(p.x * .44 + p.y * .21) + .96 * cos(p.y * .57) + .48 * ripple;
		float rise = smoothstep(62., 84., edge);
		float ridge = 6.2 + 2.2 * cos(p.x * .228) + 2.58 * sin(.18 * p.y + p.x * .084) + .83 * ripple;
		VERTEX.y = -3.2 * (1. - smoothstep(51.5, 57.2, edge)) + .106 * ripple + rise * ridge;
		bank = -VERTEX.y;
	}
}

float random(vec2 cell) {
	vec3 a = fract(cell.xyx * vec3(.1031, .11369, .13787));
	a += dot(a, a.yzx + 19.19);
	return fract((a.x + a.y) * a.z);
}

#include "res://chronicle/terrain/paving_piece80.gdshaderinc"
#include "res://chronicle/terrain/ground126.gdshaderinc"
#include "res://chronicle/terrain/track81.gdshaderinc"

// 复用街市的放线、咬合和抗锯齿。石心、斜面与接缝分层，庭院边缘换作横向压边石。
vec3 court(vec2 p, vec4 rock, vec4 dirt, vec4 grainstone, float road, float detail, vec2 macro, vec2 grit, float signet, out vec2 slope, out float shine) {
	vec2 footprint=clamp(fwidth(p),vec2(.003),vec2(.29));
	vec2 warp=.014*rock.ba+.036*dirt.ab+.026*grit;
	float course=season==2?.53:.48;
	vec2 piece_size;
	vec4 brick=paving_piece80(p+warp,course,42.75,piece_size);
	vec2 distance_to_edge=piece_size-abs(brick.xy);
	vec2 aa=footprint*.56+vec2(.0025);
	float loose=smoothstep(.72,.996,brick.w);
	float depression=clamp(.43+2.16*grit.x+1.46*rock.a-.88*dirt.b+.71*grainstone.a,.0,1.);
	float chips=smoothstep(.39,.96,depression);
	float corner=1.-smoothstep(.025,.131,distance_to_edge.x+distance_to_edge.y);
	float joint=.007+.014*chips+.008*loose+corner*(.016+.038*chips+.053*loose);
	vec2 cant=(vec2(brick.z,fract(brick.z*11.78))-.5)*(.037+.045*loose);
	vec3 edge=paving_lip80(brick.xy,distance_to_edge,aa,joint,chips,cant);
	float d=min(distance_to_edge.x,distance_to_edge.y);
	float inset=max(footprint.x,footprint.y);
	float bed=edge.z;
	float lip=1.-smoothstep(.0,.013+inset*.5,abs(d-joint-.018));
	float moss=smoothstep(.22,.73,.24*grainstone.a+.24*grainstone.b+1.34*macro.g+.74*rock.a+.29*grit.y+.21);
	moss*=1.-smoothstep(.03,.1+chips*.16+.39*moss,d);
	moss*=1.-road*.78;
	float slab=clamp(.118+.694*brick.z+.318*macro.y+.195*grit.x,.0,1.);
	vec3 stone=mix(vec3(.079,.092,.099),vec3(.205,.223,.206),slab);
	vec3 ash=season==2?vec3(.159,.173,.16):vec3(.252,.218,.18);
	stone=mix(stone,ash,road*(.24+.2*brick.z));
	stone*=schist126(grainstone,detail);
	stone*=1.+.53*rock.b+.26*dirt.a;
	stone=mix(stone,stone*vec3(.52,.79,.46),moss*.79);
	stone*=1.+lip*(.072+.128*chips);
	stone=mix(stone,stone*vec3(.72,.795,.844),signet);
	vec3 sand=mix(vec3(.032,.026,.021),vec3(.052,.081,.031),moss);
	stone=mix(stone,sand*(1.+dirt.b+.38*grainstone.b),bed*.94);
	slope=edge.xy*1.23+(rock.rg*.45+grainstone.rg*.94)*(1.-.74*bed);
	shine=(road*(.51+.39*brick.w)+.113*slab)*(1.-.73*bed);
	return stone;
}


// 每个院落的压边料横竖换向，按实际尺寸分段。RG 是到两侧的距离，B 是边石磨损。
vec4 margin126(vec2 station,vec2 half_size,vec2 noise,float side) {
	vec2 hit=abs(station)-half_size;
	bool end=hit.x>hit.y;
	// 边石的长度略大于宽度两倍，角部以对角相接。
	float u=end?station.y:station.x;
	float index=floor(u/1.18+.5);
	float mottling=random(vec2(index+42.*side,end?8.19:38.05));
	float v=max(hit.x,hit.y)+.208+.027*(mottling-.5);
	return vec4(u-index*1.18+.026*noise.x,v+.045*noise.y,mottling,end?sign(station.x):2.*sign(station.y));
}

void border_stone126(vec3 frame,vec2 span,vec2 grainstone,vec2 grime,vec4 marble,float road,vec2 footprint,inout vec3 slab,inout vec2 tilt,inout float shine) {
	float w=max(footprint.x,footprint.y);
	float edge=max(.0,.257-abs(frame.y));
	float chips=smoothstep(-.12,.26,grime.y+marble.a+.26*(frame.z-.5));
	float weather=smoothstep(.01,.23,edge+.096*grime.x+.78*marble.b);
	float band=1.-smoothstep(.249-.031*chips,.26+.45*w,abs(frame.y));
	vec2 cut=vec2(.59,.257)-abs(frame.xy);
	float seal=min(cut.x,cut.y);
	float groove=1.-smoothstep(.002,.022+.34*w,abs(abs(frame.y)-.17));
	float join=1.-smoothstep(.004,.029+.57*w,seal-.009*chips);
	float lip=1.-smoothstep(.0,.024+.67*w,abs(seal-.047));
	float drab=.793+.298*frame.z+.159*grime.x+.36*grainstone.x+.34*marble.b;
	vec3 granite=mix(vec3(.096,.119,.129),vec3(.173,.186,.169),frame.z)*drab;
	granite*=1.+.175*lip-.648*join;
	granite*=1.-.18*groove*(.53+chips);
	// 营墙脚下细嵌一对凿菱，磨光的路口只剩浅印。
	float bevel=abs(abs(frame.x)*.671+abs(frame.y)-.131);
	float point=(1.-smoothstep(.009,.022+.34*w,bevel))*(1.-road*.818);
	if(season==2){
		granite=mix(granite,vec3(.277,.208,.114)*drab,point*.652);
	}
	slab=mix(slab,granite,band*(.899+.101*weather));
	vec2 rim=span*sign(frame.y)*(.175*lip+.139*join);
	tilt=mix(tilt,rim+marble.rg*.76,band);
	shine=mix(shine,(.13+.37*weather)*(.61+.32*road),band);
}

void fragment() {
	vec2 p = metre + shift;
	vec3 print_map = texture(field, (metre + vec2(28., 15.)) / vec2(80., 45.)).rgb;
	vec2 imprint = print_map.rg;
	if (hills) { imprint = vec2(0.); }
	imprint *= 1. - smoothstep(2., 3.6, bank * 4.);
	vec2 cloud = texture(grain, p * .042).rg - .5;
	vec3 motes = texture(grain, mat2(vec2(.114, .158), vec2(-.158, .114)) * p).rgb - .5;
	vec3 grit = texture(grain, (p + .13 * cloud) * .578).rgb - .5;
	vec4 grass = texture(thatch, p * .263).rgba - .5;
	vec4 dirt = texture(silt, p * .28 + .009 * motes.rg).rgba - .5;
	vec4 rock = texture(shale, p * .347).rgba - .5;
	vec2 stone_uv=metre + shift;
	vec2 footprint=fwidth(metre);
	float detail=tooth126(footprint);
	vec4 blades=blade_bed126(p,motes.rg);
	vec4 rubble=river_loam126(p,cloud);
	vec4 marble=split_stone126(stone_uv,motes.gr);
	float line=1.65*(1.-imprint.r);
	float fringe_noise=.39*motes.x+.26*grit.y+.32*grass.a+.27*blades.b-.19*rubble.a;
	float distance_m=line+fringe_noise+.27*cloud.x;
	float road=1.-smoothstep(.621,1.18,distance_m);
	float worn=1.-smoothstep(.548,1.473,distance_m+.13*cloud.y);
	float tread=.029*motes.y+.037*dirt.b+.051*cloud.g+.018*rubble.b;
	float lane=abs(line-.465+tread);
	float rut=(1.-smoothstep(.027,.086+footprint.y*.35,lane))*smoothstep(.203,.639,.451+cloud.g+.68*grit.r);
	float ridge=smoothstep(.062,.117,lane)*(1.-smoothstep(.117,.158,lane));
	float sun=smoothstep(-.486,.534,1.02*cloud.g+.421*motes.r+.207*grit.x+.26*grass.b);
	vec3 low=vec3(.045,.079,.039);
	vec3 high=vec3(.132,.173,.076);
	if(season==0){
		low=vec3(.064,.081,.039);
		high=vec3(.179,.156,.064);
	}else if(season==1){
		low=vec3(.026,.064,.045);
		high=vec3(.113,.153,.063);
	}
	float sprig=smoothstep(.049,.403,blades.a+.57*motes.b+.138*grit.g+.117*cloud.x);
	vec3 turf=mix(low,high,sun);
	turf*=culms126(blades,detail);
	turf*=1.+.54*grass.b+.23*dirt.a+.16*grit.y;
	turf=mix(turf,turf*vec3(1.37,1.16,.72),sprig*.71);
	float path=clamp(.476+.438*cloud.r+.37*motes.y-.316*grit.x,.0,1.);
	vec3 clay=mix(vec3(.13,.086,.051),vec3(.285,.203,.123),path);
	clay*=gravel126(rubble,detail);
	clay*=1.+.65*dirt.b+.37*grit.x-.287*rut+.071*ridge;
	float chips=smoothstep(.128,.348,rubble.a-.037*grit.x+.09*dirt.b);
	clay=mix(clay,clay*vec3(1.097,1.144,1.265),chips);
	// 低洼处发暗，土坡露出碎砾，草地由短草、黄梢和零星荒地打散。
	float sparse=smoothstep(.193,.449,.54*cloud.g-.72*motes.g+.279*grit.g+.167*grass.b-.484*blades.b+.24*imprint.g);
	float dark=smoothstep(.094,.456,.395*cloud.x+.581*motes.x-.373*grit.b-.274*grass.a);
	turf*=1.-.24*dark;
	turf=mix(turf,turf*vec3(1.44,1.21,.68),sparse*.692);
	vec3 dust=mix(clay*.728,clay*vec3(.421,.56,.464),dark);
	turf=mix(turf,dust,sparse*.672);
	float trail=mix(worn,road,.749);
	turf*=1.-.113*smoothstep(.0,.528,imprint.r);
	clay*=1.-.132*smoothstep(.34,.83,imprint.r)*dark;
	vec3 pigment=mix(turf,clay,trail);
	vec2 slope=mix(grass.rg*.69+blades.rg*.574,dirt.rg*.52+rubble.rg*.98,trail);
	if(season==1 && !hills){
		// 营帐前的马道沿拴马处磨出浅泥。断草和石子沿用普通战役原有地材。
		float stall_y=metre.y-.16;
		float stall=round(stall_y/3.12);
		float horse=-26.14-.68*mod(stall,2.);
		vec2 pen=vec2((metre.x-horse)*.41,(stall_y-3.12*stall)*.79);
		float churn=1.-smoothstep(.243,1.171,length(pen)+.237*motes.y+.31*grit.x);
		float walk=1.-smoothstep(.41,2.36,abs(metre.x+26.8)+.266*motes.g+.417*cloud.r);
		float aisle=(1.-smoothstep(.32,1.631,abs(pen.y)+.26*grit.g))*smoothstep(24.,30.,-metre.x);
		float entry=smoothstep(-13.,-9.,metre.y)*(1.-smoothstep(25.,29.,metre.y));
		float paddock=max(.764*walk,max(.83*aisle,churn))*entry;
		float churned=smoothstep(.031,.697,paddock+.137*blades.a+.169*grit.r);
		vec3 mud=mix(clay*vec3(.701,.63,.589),clay*vec3(.54,.484,.47),dark);
		pigment=mix(pigment,mud,churned*.91);
		slope=mix(slope,rubble.rg+dirt.rg*.57,churned);
		vec2 broken=pressed81(metre*.293,dFdx(metre)*.293,dFdy(metre)*.293,
			min(1.,.089+1.363*paddock),churn,motes.rg,grit.rg,dirt.b,slope,pigment);
		pigment*=1.+.379*broken.x;
	}
	vec2 offset=abs(metre-vec2(12.,7.5));
	vec2 margin=offset-vec2(35.,18.5);
	float shine=.0;
	float in_stone=.0;
	if(!hills && (season==2 || season==0)){
		vec2 court_room=offset-vec2(12.4,7.44);
		vec2 camp=abs(offset-vec2(28.,.0))-vec2(6.8,10.3);
		vec2 drill=abs(offset-vec2(.0,14.2))-vec2(9.83,3.9);
		float court_d=min(max(court_room.x,court_room.y),min(max(camp.x,camp.y),max(drill.x,drill.y)));
		vec2 local=metre-vec2(12.,7.5);
		vec4 casing=margin126(local,vec2(12.4,7.44),grit.xy,1.);
		if(max(camp.x,camp.y)<=court_d){
			casing=margin126(local-sign(local)*vec2(28.,.0),vec2(6.8,10.3),grit.xy,2.);
		}
		if(max(drill.x,drill.y)<=court_d){
			casing=margin126(local-sign(local)*vec2(.0,14.2),vec2(9.83,3.9),grit.xy,3.);
		}
		float chipped=smoothstep(.691,.978,casing.z);
		float rough_edge=court_d+.371*grit.x+.284*cloud.r+.417*motes.b+.38*rubble.a;
		in_stone=1.-smoothstep(-.11,.31+.26*chipped,rough_edge);
		float broken=smoothstep(.113,.412,.417*motes.g+.193*grit.y+.227*chipped+.34*grass.b+.28*blades.a);
		in_stone*=1.-.88*broken*smoothstep(-.76,-.036,court_d);
		float signet=1.-smoothstep(.122,.19,abs(court_d+.67));
		vec2 tilts;
		vec3 paving=court(p,rock,dirt,marble,road,detail,cloud,motes.rb,signet,tilts,shine);
		vec2 outward=abs(casing.w)>1.5?vec2(.0,sign(casing.w)):vec2(casing.w,.0);
		border_stone126(casing.xyz,outward,rock.ba,motes.rg,marble,road,footprint,paving,tilts,shine);
		paving*=.974+.218*cloud.g+.138*motes.b;
		pigment=mix(pigment,paving,in_stone);
		slope=mix(slope,tilts,in_stone);
		shine*=in_stone;
	}
	float fringe = smoothstep(.0,.34, bank + .038 * motes.x);
	pigment = mix(pigment, vec3(.131,.108,.072) * (1. + .77 * dirt.b + .49 * rock.a), fringe);
	pigment *= 1. - .36 * smoothstep(.13, .395, bank);
	float border = smoothstep(-1.42, 2.14, max(margin.x, margin.y) + motes.y);
	pigment *= 1. - .39 * border;
	float moisture=hills ? .0 : smoothstep(.0,.92,print_map.b+.36*(motes.r+.65*grass.b)*min(1.,print_map.b*7.));
	vec3 bank_stone=mix(vec3(.081,.061,.043),vec3(.125,.133,.081),sun);
	pigment=mix(pigment,bank_stone*(.92+.38*dirt.a+.94*rock.b+.29*grit.x),moisture);
	slope=mix(slope,rock.rg*.582+rubble.rg*.722,moisture);
	pigment*=mix(vec3(1.),gravel126(rubble,detail),moisture);
	pigment *= 1. - .61 * imprint.g;
	ALBEDO = max(vec3(.002), pigment);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0., slope.y, 0.)).xyz);
	ROUGHNESS = (season == 3 ? .625 : .849) - road * .06 + .126 * dirt.a - .27 * moisture - .235*shine;
	SPECULAR = .251+.137*shine;
	AO = 1. - .44 * imprint.g;
}
