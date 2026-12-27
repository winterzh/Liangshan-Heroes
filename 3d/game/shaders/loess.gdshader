shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// All authored maps are linear data. RG store slope along world X, Z, centred at 0.5.
// UV2.x is the signed road margin in metres. UV2.y is occlusion at roots and walls.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform sampler2D silt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thatch : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shale : filter_linear_mipmap, repeat_enable;
uniform sampler2D trails : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://chronicle/terrain/ground126.gdshaderinc"
#include "res://effects/climate/rain_contact84.gdshaderinc"
uniform float rain = 0.;
uniform float drop_time = 0.;
uniform sampler2D rooftops : hint_default_black, filter_nearest, repeat_disable;
uniform float gust = 0.;
uniform float air_time = 0.;
varying vec3 wp;
varying vec3 topography;
varying vec2 meadow;

void vertex() {
	wp=VERTEX;
	topography=NORMAL;
	meadow=UV2;
}

// Bounded, offset impact in each cell. Only evaluated in close, rainy views.
vec2 drizzle(vec2 p,float time) {
	vec2 cell=floor(p);
	vec3 k=fract(cell.xyx*vec3(.1359,.1037,.1061));
	k+=dot(k,k.yxz+27.87);
	vec3 seed=fract((k.xxy+k.yzz)*k.zyx);
	vec2 local=fract(p)-(.31+.38*seed.xy);
	float d=length(local);
	float age=fract(seed.z+.61*time);
	float rim=d-.576*age;
	float arc=sin(41.*rim)*exp(-abs(rim)*18.)*(1.-smoothstep(.22,.49,age));
	return local*(arc/max(.025,d));
}

void fragment() {
	vec2 p=wp.xz;
	float up=topography.y;
	float range_m=length(VERTEX);
	float tactical=smoothstep(7.,32.,range_m);
	vec2 chart=p/120.;
	vec2 swell=texture(grain,p*.0237).rg-.5;
	vec2 patchwork=texture(grain,mat2(vec2(.074,.092),vec2(-.092,.074))*p).rg-.5;
	// Warp only the small repeatable fields. Wheel grooves remain anchored to the map.
	vec2 warp=.342*swell.yx+.103*patchwork;
	vec4 soil=texture(silt,(p+warp)/3.91);
	mat2 turn=mat2(vec2(.8660254,.5),vec2(-.5,.8660254));
	vec4 leaf=texture(thatch,turn*(p-.84*warp)/3.19);
	// Project bedrock along the dominant axes. Restrict the two face samples
	// to slopes, with gradients from the continuous surface on both sides.
	vec3 quarry=(wp+vec3(warp.x,.0,warp.y)*.41)/6.26;
	vec4 rock=texture(shale,quarry.xz);
	vec3 fault=vec3(rock.r-.502,0.,rock.g-.502);
	vec3 mapped=quarry*vec3(1.,-1.46,1.)+vec3(.39,.21,.63);
	vec3 dU=dFdx(mapped);
	vec3 dV=dFdy(mapped);
	if(up<.956){
		vec3 w=max(abs(topography)-vec3(.107),vec3(.0));
		w*=w;
		w*=w;
		w/=max(.001,w.x+w.y+w.z);
		vec4 face_x=textureGrad(shale,mapped.zy,dU.zy,dV.zy);
		vec4 face_z=textureGrad(shale,mapped.xy,dU.xy,dV.xy);
		rock.ba=face_x.ba*w.x+face_z.ba*w.z+rock.ba*w.y;
		fault=fault*w.y+vec3(0.,.502-face_x.g,face_x.r-.502)*w.x
			+vec3(face_z.r-.502,.502-face_z.g,0.)*w.z;
	}
	vec4 mark=texture(trails,chart);
	vec2 chips=texture(grain,(p+warp*.49)*.296).rg-.5;
	patchwork*=1.-.224*tactical;
	chips*=1.-.38*tactical;
	float clod=(soil.b-.5)*(1.-.29*tactical);
	float litter=(leaf.b-.5)*(1.-.21*tactical);
	float grain_height=soil.a-.429;
	float pebbles=smoothstep(.116,.426,grain_height);
	float pale=smoothstep(.227,.862,leaf.a);
	float pressure=clamp((mark.a-.502)*2.,0.,1.);
	float worn=clamp(.577+1.15*chips.g+1.73*patchwork.r-.37*swell.x-2.*grain_height,.109,1.);
	worn*=1.-.29*tactical;
	// Coarser stones are rubbed flat where a wheel frequently passes.
	float packed=pressure*pebbles;
	clod*=1.-.49*packed;
	float raw_margin=meadow.x+.69*swell.g+1.66*patchwork.r+.64*chips.r;
	float margin=raw_margin+1.46*litter-.48*grain_height+.296*chips.g;
	float track=1.-smoothstep(-.55,.28,margin);
	float verge=1.-smoothstep(.1,1.04,abs(raw_margin+.03));
	float turf=smoothstep(-.293,.41,.62*swell.x+.64*patchwork.g+.25*chips.g);
	// Broken edges: tufts reappear on sparse ground, and damp soil shows between them.
	float bare=smoothstep(.215,.48,-patchwork.r+.181*chips.g-.71*litter);
	track=max(track,bare*.64);
	track=mix(track,1.,pressure*.47);
	float ash=smoothstep(-.08,.77,swell.g+.66*patchwork.r+.277*grain_height);
	vec3 dry=mix(vec3(.194,.142,.083),vec3(.286,.226,.155),.41+.24*turf+.50*chips.r);
	dry=mix(dry,vec3(.147,.126,.093),ash*.66);
	dry*=1.02+.27*swell.r+.301*patchwork.g+.232*chips.g+1.011*clod;
	dry=mix(dry,vec3(.216,.207,.173)*(1.+1.1*clod),pebbles*(.62-.33*pressure));
	dry*=1.+worn*(1.26*(mark.b-.502)-.04*pressure)+.069*pressure;
	vec3 green=mix(vec3(.066,.111,.054),vec3(.166,.193,.099),turf);
	green=mix(green,vec3(.198,.168,.074),pale*.348);
	green*=1.009+.326*swell.g+.304*patchwork.r+.19*chips.r+1.323*litter;
	vec3 ground=mix(green,dry,track);
	ground*=1.-verge*(.061-.115*litter);
	vec2 relief=mix(transpose(turn)*(leaf.rg-.5)*.83,(soil.rg-.5)*(.96-.374*packed),track);
	relief+=(.46+.95*worn)*(mark.rg-.502);
	// Exposed shale on the escarpment, salt-stained sediment at the water line.
	float stone=1.-smoothstep(.622,.904,up+.156*chips.g+.104*patchwork.r+.213*(rock.b-.48));
	stone*=1.-.227*smoothstep(.595,.859,rock.a+.48*patchwork.r+.177*swell.g);
	vec3 slate=mix(vec3(.041,.067,.076),vec3(.152,.169,.146),rock.a+.31*swell.g);
	slate*=.725+.248*swell.x+.31*patchwork.g+1.54*(rock.b-.282);
	ground=mix(ground,slate,stone);
	relief=mix(relief,fault.xz*1.049,stone);
	float contour=wp.y+.221*patchwork.x+.084*chips.g+.106*grain_height;
	float bank=(1.-smoothstep(.25,.889,contour))*(1.-.63*track);
	float tide=1.-smoothstep(.028,.292,contour);
	float waterline=1.-smoothstep(.04,.22,wp.y+.043*chips.x);
	float gravel=smoothstep(.27,.674,rock.b+.16*chips.r)*.51;
	vec3 sand=mix(vec3(.264,.204,.127),vec3(.337,.305,.211),gravel);
	sand=mix(sand,slate,pebbles*.58+gravel*.31);
	sand*=.883+.341*swell.x+.281*patchwork.r+.23*chips.g+1.058*clod;
	ground=mix(ground,sand,bank);
	ground=mix(ground,vec3(.089,.129,.123)*(.93+.81*clod),waterline*.648);
	relief=mix(relief,(soil.rg-.5)*.841+(rock.rg-.5)*gravel,bank);
	float hand126=tooth126(fwidth(p))*.82;
	vec4 stems126=blade_bed126(p,patchwork);
	vec4 clod126=river_loam126(p,swell);
	vec4 chips126=split_stone126(p,swell.yx);
	float path126=max(bank,track);
	vec3 earth126=mix(culms126(stems126,hand126),gravel126(clod126,hand126),path126);
	ground*=mix(earth126,schist126(chips126,hand126),stone);
	relief+=mix(mix(.451*stems126.rg,.678*clod126.rg,path126),chips126.rg*.64,stone);
	// Rain collects on the flat lane, in wheel ruts and at the edge of the lake.
	float pool=smoothstep(.935,.999,up)*max(track,bank);
	float basin=-.81*patchwork.g-.38*chips.r-.734*grain_height+.42*pressure+.21*swell.x;
	float film=pool*smoothstep(.059,.363,basin)*smoothstep(.17,.869,rain);
	float wet=clamp(max(.69*rain,tide)+.276*film,0.,1.);
	ground*=1.-.255*wet-.121*tide;
	relief*=1.-.913*film;
	float droplet84 = .0;
	vec2 span84 = fwidth(p);
	if (rain>.42 && range_m<64.) {
		float open84 = 1. - step(.001,textureLod(rooftops,chart,0.).r);
		float weight84 = smoothstep(.42,.94,rain) * (1.-smoothstep(20.,64.,range_m)) * open84;
		weight84 *= smoothstep(-.02,.11,wp.y) * smoothstep(.51,.92,up);
		vec4 hit84 = rain_contact84(p,drop_time,min(.118,max(span84.x,span84.y)),weight84);
		droplet84 = rain_soil84(hit84,stone,film,ground,relief);
	}
	if(rain>.17 && range_m<16.) {
		relief+=drizzle(p*4.23,air_time)*film*.074*(1.-smoothstep(9.,16.,range_m));
	}
	float dampen=mix(1.,.44,tactical);
	vec3 relief_view=(VIEW_MATRIX*vec4(relief.x,fault.y*stone*1.16,relief.y,0.)).xyz*dampen;
	NORMAL=normalize(NORMAL+relief_view-NORMAL*dot(NORMAL,relief_view));
	float cloud=texture(grain,p*.013-vec2(air_time*.003,air_time*.00065)).r;
	ground*=meadow.y*(1.-(.13+.146*gust)*smoothstep(.49,.82,cloud));
	vec2 fringe=abs(p-vec2(60.))-60.;
	float vis=mix(texture(sight,chart).r,.34,smoothstep(0.,9.,max(fringe.x,fringe.y)));
	float grey=dot(ground,vec3(.225,.654,.121));
	ALBEDO=max(mix(vec3(.84,.96,1.09)*grey,ground,vis),vec3(.001))*vis;
	ROUGHNESS=clamp(.919-.137*pebbles-.091*stone-.064*pressure-.292*wet-.282*film-.156*droplet84,.383-.115*droplet84,.96);
	SPECULAR=vis*(.112+.096*wet+.083*film);
	EMISSION=vec3(.0015,.006,.008)*(1.-vis);
}
