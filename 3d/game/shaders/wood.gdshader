shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/near_lens80.gdshaderinc"
// The integer part of U encodes a material on each single-surface building module.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planking : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 chart_extent=vec2(120.);
instance uniform float scorch=0.;
instance uniform vec4 joinery_range=vec4(0.);
#include "res://shaders/relief.gdshaderinc"
uniform bool deep_relief=true;
uniform bool hull=false;
uniform float rain=0.;
uniform float night=0.;
uniform vec2 market_air90=vec2(.0);
uniform vec3 focus=vec3(0.);
uniform bool block=false;
varying vec3 wp;
varying vec3 pos;
varying vec3 local_normal;
varying flat int material_key;
varying flat float occluding;
varying flat float pillar_bay79;

#include "res://shaders/prelight.gdshaderinc"
#include "res://shaders/patina79.gdshaderinc"
#include "res://shaders/craft80.gdshaderinc"

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Exported V < -0.5 only on free hems. Pin the seam, not the whole
	// screen. Both sides and the hem cord follow the same world wave.
	if(craft80==7. && UV.y<-.5){
		float weight90=clamp(-1.-UV.y,0.,1.);
		UV.y+=2.;
		float t90=market_air90.x;
		float puff90=sin(dot(wp.xz,vec2(.65,-.37))-t90*1.92);
		float wave90=.56*sin(wp.x*3.11+wp.z*2.54-t90*3.52)+.44*puff90;
		float shift90=(.019+.035*market_air90.y)*weight90*weight90;
		VERTEX+=shift90*vec3(puff90*.23,wave90*wave90*.20,wave90+.42);
		wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	}
	pos=VERTEX;
	local_normal=NORMAL;
	material_key=int(floor(UV.x));
	occluding=0.;
	pillar_bay79=0.;
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	if(hall_age79>.5 && material_key==10 && joinery_range.w==0. && abs(NORMAL.y)<.03){
		// The two six-post rows retain the lathe's U around each shaft.
		// The radius varies from 12 to 13.6 cm with the entasis.
		float bay=floor(pos.x/1.734)+.5;
		vec2 post=vec2(pos.x-1.734*bay,pos.z-sign(pos.z)*2.39268);
		float radius=dot(post,NORMAL.xz);
		if(pos.y>.876 && pos.y<3.95 && radius>.107 && radius<.143
				&& abs(dot(post,vec2(NORMAL.z,-NORMAL.x)))<.014){
			pillar_bay79=bay;
		}
	}
	if(joinery_range.w>0.){
		// The same object must use the same fade in every shadow cascade.
		float d=distance((MODEL_MATRIX*vec4(joinery_range.xyz,1.)).xyz,viewer80.xyz);
		float offset=fract(UV.x);
		if(craft80>=0. && material_key==11 && (offset<.084 || offset>.917)){
			// Tuck the short lips under the principal roof instead of putting
			// a screen-door pattern across uninterrupted terraces of clay.
			// Ease in at different distances along the roof, avoiding a single
			// glint across an entire row. Vertices stay below the same crest.
			float phase=sin(2.738*(VERTEX.x+VERTEX.z)+VERTEX.y*1.73);
			float approach=clamp((d/joinery_range.w-.704)/.28,0.,1.);
			float seat=approach*(.30+.32*approach+.38*approach*approach
				+phase*.28*(1.-approach));
			// Occlusion increases as the pan sinks into shadow under a rib.
			float rim=smoothstep(.0,.37,seat);
			COLOR.rgb*=1.-rim*(offset<.084?.27:.10);
			VERTEX.y-=seat*(offset<.084?.054:.061);
			wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		}else{
			occluding=smoothstep(joinery_range.w*.792,joinery_range.w-.08,d);
			// An Age layer has one fade for the whole instance. Once every
			// sample is discarded, avoid rasterising it in depth and colour.
			// Never collapse a mixed roof mesh with separate seated clay lips.
			if(craft80<0. && occluding>=1.){VERTEX=joinery_range.xyz;}
		}
	}
}

#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	if(occluding>0.){
		// Screen-space coverage preserves depth and ordering. No additional
		// pass or semi-transparent layer, also in reflections.
		float gate=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
		if(occluding>=gate){discard;}
	}
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float vis=texture(sight,wp.xz/chart_extent).r;
	vec3 diffuse=prelight_transfer(UV2,COLOR.a);
	float shelter=1.-dot(diffuse,vec3(.233,.686,.081));
	vec3 c=COLOR.rgb*mix(vec3(1.),transferred_chroma(diffuse),.44);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	vec3 n=normalize(local_normal);
	vec3 a=abs(n);
	bool legacy=material_key<10;
	bool top=a.y>max(a.x,a.z);
	vec2 flat_uv=top?pos.xz:(a.x>a.z?pos.zy:pos.xy);
	bool paper=material_key==16;
	bool light=material_key==15;
	bool bronze=material_key==14;
	bool roof=material_key==11;
	bool ore91=material_key==19 && abs(craft80)==5.;
	bool stone=material_key==13 || ore91;
	bool wall=material_key==12;
	// A damaged hall reuses the fleet's hull material for scorch. Keep
	// the same timbers and ground contact under the accumulating soot.
	bool hall=hall_age79>.5 && !legacy;
	bool moss=material_key==18;
	bool iron=material_key==20;
	bool market90=craft80==7. && material_key>=21;
	bool tent91=abs(craft80)==8. && material_key==17;
	bool rock=roof||stone||wall||moss||iron||market90||tent91;
	bool upright=material_key==10 && !top && abs(pos.y)>.05 && a.z<.987;
	bool pillar=pillar_bay79!=0.;
	if(hall && material_key==10 && !top){
		bool doors=abs(pos.z-1.692)<.184 && abs(pos.x)<.976 && pos.y<3.424;
		upright=upright || pillar || doors;
	}
	bool front_rail=hall && top && abs(pos.z-2.732)<.065 && abs(pos.x)>1.89 && pos.y<1.41;
	bool across=(upright || top) && !front_rail;
	vec2 timber=vec2(pos.x+pos.z*.119,pos.y+.27*pos.z);
	if(a.x>.71 && !top){timber=vec2(pos.z+pos.x*.23,pos.y+pos.x*.038);}
	if(upright){timber=flat_uv.yx;}
	if(top){timber=front_rail?pos.xz:pos.zx;}
	if(legacy && hull){timber=vec2(pos.z+pos.x*.145,pos.y+pos.x*.064);}
	vec2 veins=flat_uv*.42+vec2(wp.x*.019,wp.z*.014);
	vec3 field=texture(grain,vec2(wp.x+wp.z*.187,wp.y+wp.z*.855)*.093).rgb;
	vec4 data;
	vec2 aligned=rock ? veins:timber*vec2(.419,.623);
	if(tent91){
		// Use slant length on the canvas slopes instead of stretching plank grain across linen.
		aligned=(a.z>.71?pos.xy:vec2(pos.z,pos.y*1.233))*vec2(.513,.587);
	}
	if(market90){
		// Blender partitions canvas, fired glaze and dough into separate U bands.
		// Keep the seam in UV space. Do not project oak grain through these surfaces.
		aligned=material_key==21?vec2(fract(UV.x)*2.12,UV.y)*.94:veins*3.01;
	}
	if(pillar){
		aligned=vec2(pos.y*.419,(fract(UV.x)-.11)/.78)
			+vec2(.353,.223)*pillar_bay79+vec2(.293,.374)*sign(pos.z);
	}
	vec2 dx=dFdx(aligned), dy=dFdy(aligned);
	float close_amount=1.-smoothstep(4.,13.5,length(VERTEX));
	if (deep_relief && close_amount>0. && (stone || wall || roof || material_key==10)) {
		vec3 ray=normalize(transpose(mat3(VIEW_MATRIX*MODEL_MATRIX))*VIEW);
		float facing=abs(dot(n,ray));
		vec2 projected=top?ray.xz:(a.x>a.z?ray.zy:ray.xy);
		vec2 travel=close_amount*projected/max(.27,facing);
		if(rock) {
			aligned=height_intersection(rock_data,aligned,travel*(stone?.0086:.004),facing,dx,dy);
		} else {
			if(across) { travel=travel.yx; }
			if(pillar){
				travel=vec2(ray.y,dot(ray.xz,vec2(n.z,-n.x))*1.93)
					*close_amount/max(.27,facing);
			}
			aligned=height_intersection(wood_data,aligned,travel*vec2(.0022,.0031),facing,dx,dy);
		}
	}
	if(rock){
		data=textureGrad(rock_data,aligned,dx,dy);
	}else{
		data=textureGrad(wood_data,aligned,dx,dy);
	}
	float pattern=data.b-.5;
	float weathered=data.a-.5;
	float abrasion=smoothstep(.57,.942,.5*field.g+data.a*.68);
	float wet=(1.-smoothstep(-.003,.362,wp.y))*.74+rain*.57;
	float splashes=1.-smoothstep(.036,.91,pos.y+.19*field.g-.26*field.r);
	float dust=mix(.837,1.126,field.r);
	float rough=.691;
	float metal=.0;
	float strength=.271;
	float shine=roof?.268:(stone?.213:.238);
	float damper=clamp(wet+.066*splashes,.0,1.);
	vec3 glow=vec3(0.);
	if(wall){
		c*=vec3(.942,.953,.946)*(.933+.294*pattern+.22*weathered);
		c=mix(c,vec3(.151,.143,.093),.426*splashes);
		strength=.141;
		rough=.876;
	}else if(roof){
		c*=vec3(.81,.917,1.108)*(.957+.823*pattern);
		c=mix(c,vec3(.089,.106,.059),.236*abrasion);
		// Rough fired clay varies at the scale of individual tiles.
		float kiln=clamp(.49+weathered*.83+pattern*.47,.0,1.);
		rough=.509+.27*kiln;
		strength=.331;
		c*=mix(vec3(.906,.929,.971),vec3(1.035,1.021,.997),kiln);
		if(joinery_range.w!=0. && craft80>=0.){
			float offset=fract(UV.x);
			bool trough=offset<.084;
			bool roll=offset>.917;
			if(trough || roll){
				float soot=smoothstep(.26,.71,.21*field.r+.5*data.a+.27*field.b);
				vec3 clay=trough?vec3(.485,.455,.422):vec3(.605,.587,.534);
				// This hall has baked contact shadows down both sides of a
				// trough. Avoid painting another full shadow into its clay.
				if(hall){clay=trough?vec3(.674,.665,.642):vec3(.664,.648,.616);}
				c*=clay*mix(1.13,.79,soot);
				c+=vec3(.0057,.0063,.0025)*smoothstep(.613,.892,abrasion);
				rough+=.056;
				strength*=1.18;
			}
		}
		// Fine, uneven mineral flecks break up broad highlights, with the
		// high-frequency layer filtered out before the command camera.
		float grain_weight=1.-smoothstep(7.5,18.,length(VERTEX));
		if(grain_weight>.01){
			vec4 fine=textureGrad(rock_data,veins*5.3+vec2(.378,.713),dx*5.3,dy*5.3);
			float freckle=smoothstep(.42,.749,.41*fine.a+.29*field.b+.30*weathered+.154);
			float salt=smoothstep(.634,.86,.51*fine.b+.32*fine.a+.17*field.g);
			c*=1.+grain_weight*((fine.b-.5)*.61+(fine.a-.5)*.22);
			c=mix(c,vec3(.074,.063,.045),salt*.33*grain_weight);
			c=mix(c,vec3(.023,.031,.016),freckle*.237*grain_weight);
			data.rg+=grain_weight*(fine.rg-.5)*.512;
			rough+=grain_weight*((fine.a-.5)*.327+freckle*.118);
		}
	}else if(ore91){
		// The gold follows the broken quartz. The nail and binding metal
		// still use the forge treatment and the surrounding rock stays matte.
		vec4 ore_grit=textureGrad(rock_data,aligned*3.07,dx*3.07,dy*3.07);
		float scatter91=.49*ore_grit.b+.456*data.a+.327*field.g;
		float exposed91=smoothstep(.379,.754,scatter91);
		float quartz91=smoothstep(.729,.913,.261*data.b+.69*ore_grit.a);
		vec3 host91=vec3(.093,.075,.047)*(.69+.636*data.b);
		c=mix(host91,c*vec3(1.017,.923,.754),.125+.875*exposed91);
		c=mix(c,vec3(.42,.331,.206),quartz91*.733);
		rough=.733-.374*exposed91+.101*quartz91;
		metal=exposed91*(.835-.588*quartz91);
		shine=.336;
		strength=.754;
		data.rg+=.457*(ore_grit.rg-.5);
	}else if(stone){
		c*=vec3(.891,.928,.985)*(.94+.895*pattern);
		c=mix(c,vec3(.063,.088,.046),.327*abrasion);
		rough=.823;
		strength=.527;
	}else if(moss){
		// The folded maple leaves and moss share a detail mesh and tag.
		// Use original linear pigment, before reflected light changes hue.
		float leaf=smoothstep(1.175,1.433,COLOR.r/max(.003,COLOR.g));
		c=mix(c,vec3(dot(c,vec3(.242,.653,.105))),.213-.151*leaf);
		c*=mix(vec3(.626,.802,.983),vec3(.947,.922,.946),leaf)
				*(.936+(1.11-.57*leaf)*pattern+.37*weathered);
		rough=.94-.211*leaf;
		shine=.133+.104*leaf;
		strength=1.38-.92*leaf;
		damper*=.44+.31*leaf;
	}else if(iron){
		// Blackened iron rings and fasteners. Oxide is a dielectric.
		float rust=smoothstep(.624,.822,field.r*.32+data.a*.44+data.b*.24);
		c=mix(c*(.93+.97*pattern),vec3(.126,.048,.018),rust*.85);
		rough=.523+.321*rust+.214*weathered;
		metal=.798*(1.-rust);
		shine=.36;
		strength=.758;
	}else if(hall && material_key==17 && pos.y>2.567 && abs(pos.z-3.033)<.107){
		// The scarlet silk bundles are tied below a dark lacquer bead.
		// Their individual faces catch light more softly than the bead.
		float pendant_scale=abs(pos.x)>2.6?.918:.986;
		float drop=(3.202-pos.y)/pendant_scale;
		float silk=smoothstep(.327,.389,drop);
		c*=vec3(.918,.981,.963)*(1.+.326*pattern+.092*silk);
		rough=mix(.351,.692,silk);
		shine=mix(.398,.277,silk);
		strength=.115;
		damper*=.39;
	}else if(bronze){
		c=mix(c,c*vec3(.285,.586,.544),.52*abrasion)*(.91+.46*pattern);
		metal=.672-.248*abrasion;
		strength=.115;
		rough=.407+.124*abrasion;
	}else if(light || paper){
		c*=1.+.182*pattern;
		rough=.816;
		float k=light ? .091+night*1.67+rain*.411 : .016+night*.391+rain*.104;
		float shade=light?.68+.302*COLOR.r:(.32+.707*smoothstep(.274,.71,field.r))*(.505+.59*COLOR.r);
		if(light && UV.y>=1.9){
			// Light behind silk is less concentrated at the wood rims.
			float center=.960+.167*(field.r-.5)+.12*pattern;
			shade*=center;
		}
		glow=vec3(1.72,.684,.218)*k*shade;
		if(light && !hall){
			// Folds and cane ribs darken the paper near the sides. Keep the
			// illuminated silk amber even when the sky and the road go blue.
			float du=max(length(dx),length(dy));
			float ribs=pow(max(0.,cos(62.83185*(fract(UV.x)-.11)/.78)),5.);
			float profile=1.-smoothstep(.07,.98,abs(n.y));
			float fine=1.-smoothstep(.017,.058,du);
			float flesh=clamp(1.07-.768*COLOR.g,.12,.98);
			vec3 heart=mix(vec3(1.,.847,.689),vec3(1.,.565,.341),flesh);
			float spread=(.56+profile*.407)*(.974+pattern*.228-ribs*.194*fine);
			glow*=heart*spread;
			c*=vec3(1.049,.939,.881)*(.879+profile*.147);
		}else if(paper && !hall){
			// A gently warmer pane under the eaves, with a dimmer return at the frame.
			float across80=clamp((fract(UV.x)-.11)/.78,0.,1.);
			float edge80=smoothstep(.0,.13,min(across80,1.-across80));
			glow*=vec3(1.039,.823,.681)*(.71+.296*edge80+.208*pattern);
		}
		strength=.074;
	}else if(tent91){
		vec2 fold91=a.z>.71?pos.xy:vec2(pos.z,pos.y*1.233);
		float weave91=1.-smoothstep(.0021,.012,max(length(dx),length(dy)));
		vec2 yarn91=sin(fold91*vec2(556.,618.));
		float leak91=clamp(.721*field.b+.36*weathered+.41*pattern,.0,1.);
		float mud91=(1.-smoothstep(.007,.477,pos.y+.078*pattern+.093*weathered))*leak91;
		c=mix(c,c*vec3(.876,.823,.727),.196+.253*leak91);
		c*=1.041+.131*pattern+.114*weathered+.148*weave91*yarn91.x*yarn91.y-.57*mud91;
		data.rg+=yarn91*weave91*.115;
		strength=.136;
		rough=.845+.074*mud91;
		shine=.149;
		damper*=.427;
	}else if(market90){
		float gray90=dot(c,vec3(.241,.638,.121));
		if(material_key==21){
			float age90=clamp(.5+pattern*.61+weathered*.49+.51*(field.g-.5),.0,1.);
			float stain90=1.-smoothstep(.13,.44,age90);
			float sun90=smoothstep(.42,.93,age90)*(.37+.63*a.y);
			float yarn90=1.-smoothstep(.0021,.0065,max(length(dx),length(dy)));
			vec2 linen90=aligned*vec2(783.,911.);
			vec2 warp90=sin(linen90+.46*cos(linen90.yx));
			c=mix(c,gray90*vec3(1.23,1.08,.864),.159+sun90*.31);
			c*=1.063+.26*pattern+.178*weathered-.116*stain90+.147*yarn90*warp90.x*warp90.y;
			c+=vec3(.011,.009,.005)*sun90;
			data.rg+=yarn90*(warp90*.15);
			rough=.837+.047*stain90;
			strength=.218;
			shine=.188;
			damper*=.39;
		}else if(material_key==22){
			float lip90=smoothstep(.64,.976,a.y);
			float fleck90=smoothstep(.624,.907,.614*data.b+.386*data.a);
			c=mix(c*1.16,vec3(.182,.103,.043),.139*fleck90);
			c*=1.01+.117*lip90+.243*pattern;
			rough=.298+.169*fleck90;
			strength=.138;
			shine=.458;
			damper*=.16;
		}else{
			c*=vec3(1.064,1.018,.973)*(1.071+.351*pattern);
			rough=.879;
			strength=.219;
			shine=.173;
		}
	}else{
		c*=vec3(.981,.864,.796)*(.942+pattern*1.12+.216*weathered);
		c=mix(c,c*.79+vec3(.043,.037,.024),.537*abrasion);
		rough=.59+.156*abrasion;
		strength=.452;
		if(top && !hall && !hull && n.y>.67 && (material_key==10 || legacy)){
			// Landing and bridge treads keep the existing tool marks under a
			// longer cut of pine, with worn knots and wet grain in the shade.
			vec2 uv_scale=vec2(.5225,.857);
			vec4 cut=textureGrad(planking,aligned*uv_scale,dx*uv_scale,dy*uv_scale)-vec4(.5,.5,.503,.468);
			c*=clamp(1.+.949*cut.b+vec3(.111,.139,.276)*cut.a,vec3(.471),vec3(1.53));
			rough-=.191*cut.a;
			data.rg+=(across?cut.gr:cut.rg)*1.691;
		}
		if(legacy && hull && c.r>.28 && c.g>.173){
			rough=.81;
			strength=.181;
		}
	}
	vec3 deposit_slope=vec3(0.);
	if(hall){
		vec3 du=dFdx(pos);
		vec3 dv=dFdy(pos);
		float footprint=max(length(du),length(dv));
		if(roof){
			// The wetness field crosses laps, ridges and the transition to
			// the main roof. Only the finer relief follows the parallax UV.
			vec2 weather_uv=vec2(pos.x+.173*pos.z,pos.z-.173*pos.x)*.687;
			vec2 wu=vec2(du.x+.173*du.z,du.z-.173*du.x)*.687;
			vec2 wv=vec2(dv.x+.173*dv.z,dv.z-.173*dv.x)*.687;
			vec4 weather=textureGrad(rock_data,weather_uv,wu,wv);
			fired_clay79(pos,n,footprint,field,data,weather,shelter,c,rough,shine,damper);
			strength=.853;
			vec2 erosion=weather.rg-.5;
			deposit_slope=vec3(erosion.x+.173*erosion.y,0.,.173*erosion.x-erosion.y)*.84;
		}else if(material_key==10){
			// Both samples must meet at the seam of a round column.
			vec2 rotation=vec2(.479,pillar?1.:1.078);
			vec4 fiber=textureGrad(wood_data,aligned*rotation+vec2(.313,.807),dx*rotation,dy*rotation);
			old_lacquer79(pos,field,data,fiber,shelter,c,rough,shine,damper);
			strength=.891;
			data.rg+=(fiber.rg-.5)*.617;
			// The packed slopes are (-dH/du,+dH/dv), see tactile.py.
			if(across){data.rg=vec2(1.)-data.gr;}
		}else if(stone || wall){
			vec4 grit=textureGrad(rock_data,aligned*2.427+vec2(.239,.582),dx*2.427,dy*2.427);
			worn_steps79(pos,n,field,grit,data,shelter,c,rough,shine,damper);
			data.rg+=(grit.rg-.5)*.882;
			strength=stone?1.17:.547;
		}else if(bronze){
			float oxide=smoothstep(.59,.831,.427*field.r+.278*data.b+.295*data.a+.074*shelter);
			c=mix(c*vec3(.858,.875,.946),vec3(.021,.082,.063),oxide*.82);
			metal*=1.-.721*oxide;
			rough+=.228*oxide+.086*weathered;
			strength=.472;
			// Hands polish the lower half of each door ring. Its recessed
			// eight-lobed plate behind it keeps the dull green oxide.
			if(abs(pos.x)<.305 && pos.z>1.67 && pos.z<1.77 && abs(pos.y-2.076)<.14){
				float held=smoothstep(1.723,1.742,pos.z)*(1.-smoothstep(2.008,2.092,pos.y));
				c=mix(c,COLOR.rgb*vec3(1.294,1.251,1.077),held);
				rough=mix(rough,.296+.137*weathered,held);
				metal=mix(metal,.841,held);
			}
		}else if(light){
			// Nine bamboo ribs interrupt the paper halo. The heart of the
			// shade warms first, the edges next to the collars stay dark.
			float throat=1.-smoothstep(.044,.217,abs(pos.y-3.202));
			float ribs=cos(56.54867*(fract(UV.x)-.11)/.78);
			float texture_detail=1.-smoothstep(.014,.067,footprint);
			glow*=mix(vec3(.318,.227,.19),vec3(1.18,1.107,.922),throat)
				*(1.-texture_detail*(.116*ribs-.291*pattern));
			c*=vec3(.918,.926,.893)*(.843+.178*throat);
		}else if(paper){
			// Light passing through the paper softens at the frame and
			// falls off with distance to the lamp behind each window.
			float pane=(fract(UV.x)-.11)/.78;
			float falloff=smoothstep(.0,.109,min(pane,1.-pane));
			float bay_index=floor(pos.x/1.5972+.5);
			float warmth=kiln_batch79(vec2(bay_index+6.,sign(pos.z)+7.));
			float height=pos.y-2.5864;
			if(a.z>.87 && (abs(pos.x)>.763 || pos.z<0.)){
				falloff*=1.-smoothstep(.664,.818,abs(height));
			}
			vec2 dist=vec2((pane-.31-.366*warmth)*1.614,height+.241-.32*warmth);
			float scatter=1./(1.+2.867*dot(dist,dist));
			float pulp=1.+.527*pattern+.146*weathered;
			c*=pulp*(.816+.184*falloff);
			glow*=pulp*(.607+.393*falloff)*(.514+.328*warmth+.459*scatter);
		}
	}
	if(abs(craft80)>.5 && !hall){
		float scale80=max(length(dFdx(pos)),length(dFdy(pos)));
		finish80(material_key,abs(craft80),pos,n,wp.y,field,aligned,dx,dy,scale80,shelter,
				data,c,strength,rough,shine,metal,damper);
	}
	if(hull && scorch>.001){
		float plume=texture(grain,pos.xz*.173+vec2(pos.y*.19,pos.y*.29)).g;
		float soot=smoothstep(.46,.88,.46*plume+.22*field.r+.642*scorch+.092*sin(pos.z*1.67-pos.x*3.1+plume*7.3));
		soot*=smoothstep(.14,.67,pos.y+plume*.27)*smoothstep(0.,.24,scorch);
		c=mix(c,vec3(.008,.011,.016)+c*.063,soot*.968);
		rough+=soot*.134;
	}
	c*=dust*(1.-.428*damper)*(1.-shelter*.161);
	if(!hull || hall || (abs(craft80)>.5 && abs(craft80)!=4.)){c*=.657+.343*smoothstep(.024,1.26,pos.y);}
	vec2 slope=(data.rg-.5)*strength;
	vec3 bump=top?vec3(slope.x,0.,slope.y):(a.x>a.z?vec3(0.,-slope.y,slope.x):vec3(slope.x,-slope.y,0.));
	if(hall){
		if(top){bump.z=-bump.z;}
		if(pillar){bump=vec3(n.z*slope.x,-slope.y,-n.x*slope.x);}
		bump+=deposit_slope*strength;
		// A texture gradient is tangent to the surface. Suppress the
		// normal component and keep local metre scale across buildings.
		bump=(bump-n*dot(n,bump))/max(.01,length(MODEL_MATRIX[0].xyz));
	}
	if(abs(craft80)>.5){
		if(top){bump.z=-bump.z;}
		bump-=n*dot(n,bump);
		// Scaled gates and stretched boardwalks need a unit tangent basis.
		mat3 axes=mat3(VIEW_MATRIX*MODEL_MATRIX);
		bump/=max(vec3(.001),vec3(length(axes[0]),length(axes[1]),length(axes[2])));
	}
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*bump);
	ALBEDO=c*vis*surface_daylight(wp);
	METALLIC=metal;
	ROUGHNESS=clamp(rough+.178*weathered-.269*damper,.218,.972);
	float recess=smoothstep(.046,.303,-pattern);
	float underside=1.-smoothstep(-.56,.027,n.y);
	AO=(1.-min(.42,.185*recess+.145*underside+.102*splashes))*(1.-.705*shelter);
	AO_LIGHT_AFFECT=.245;
	SPECULAR=shine+.139*damper;
	RECEIVE_SUN(wp);
	if(hall && pos.z>1.547 && pos.z<2.727 && pos.y<3.887 && (material_key==10 || wall || paper || bronze)){
		float sun;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS && !defined(GALLERY_OPAQUE)
		sun=beam_gloss.x;
#else
		sun=sky_sunlight(wp);
#endif
		float altitude=inversesqrt(1.+dot(sky_mapping.zw,sky_mapping.zw));
		float clear=clamp(sun*smoothstep(.09,.72,altitude),.0,1.);
		float returned=porch_return79(pos,n,clear,rain,night);
		// Hold the original shadow on direct light as ambient visibility
		// opens. Cloudy skylight is cooler than sunlit limestone.
		AO=mix(AO,1.,returned);
		AO_LIGHT_AFFECT=.245/(1.-returned);
		vec3 bounce=mix(vec3(.857,.987,1.268),vec3(1.103,1.037,.956),clear*(1.-rain));
		ALBEDO*=mix(vec3(1.),bounce,returned);
	}
	// V in 0..1 is author UV. Illuminated buildings carry a square-root
	// irradiance in V=2..7, including visibility from real lanterns and windows.
	// Interpolate the square root, then use the same fog and night as the facade.
	float lamp=smoothstep(.099,.668,night+.235*rain);
	float transport=max(0.,UV.y-2.);
	if(!legacy && transport>0. && transport<5. && min(UV2.x,UV2.y)>.001 && lamp>0.){
		float energy=transport*transport;
		glow+=vec3(2.54,1.30,.535)*c*lamp*energy/(1.+.28*energy);
	}
	EMISSION=vis*(c*.006+glow);
}
