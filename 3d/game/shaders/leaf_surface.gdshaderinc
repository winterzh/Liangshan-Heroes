#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
uniform sampler2D periderm : filter_linear_mipmap, repeat_enable;
uniform sampler2D bark : filter_linear_mipmap, repeat_enable;
#if !defined(GALLERY_OPAQUE) && !defined(TREE_SOLID81)
instance uniform float crown_mix=0.;
uniform float shore_limit80=0.;
varying flat float shore_fade80;
#endif
uniform float air_time=0.;
uniform float rain=0.;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#if !defined(GALLERY_OPAQUE) && !defined(TREE_SOLID81)
#include "res://chronicle/terrain/landmark.gdshaderinc"
#endif
uniform float wind : hint_range(0.,1.) = 0.;
uniform float softness = .1;
uniform float snow = 0.;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform bool fog_map = false;
uniform bool lilypad = false;
uniform bool swell90 = false;
uniform float current90 = -1.;
#include "res://shaders/swell90.gdshaderinc"
uniform vec3 focus=vec3(0.);
uniform bool survey_woods=false;
uniform vec4 region = vec4(0.,0.,120.,120.);
varying vec3 surface_pos;
varying float variation;
// Height, outer-branch sky exposure and ground contact in the stem's rest pose.
varying vec3 crown;
#if !defined(GALLERY_OPAQUE) && !defined(TREE_SOLID81)
// The lens clearance is shared by the whole camera, never chosen per stem.
varying flat float lens_reach_sq;
#endif
varying vec3 face;

#include "res://shaders/wind87.gdshaderinc"
void vertex(){
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	if(lilypad && UV.x>23.98 && UV.x<25.02){
		// Per-leaf lateral growth about the attachment point. The five
		// positions are the actual local axes of marsh80.py, in Godot XZ.
		float instance90=dot(MODEL_MATRIX[3].xz,vec2(2.349,-1.175));
		if(UV.y>31.5){
			// The blossom, the bud and the seed capsule age on separate
			// stems. Use the patch translation, common to geometry, sun,
			// reflection and both LODs. No camera- or time-based choice.
			float organ90=floor((UV.y-31.75)*.125);
			UV.y-=32.+8.*organ90;
			bool petal90=UV.y>1.5 && UV.y<3.5;
			float flush90=.5+.5*sin(instance90*1.871);
			float age90=.5+.5*sin(instance90*.5686);
			float open90=smoothstep(.036,.86,age90);
			float side90=sin(instance90*.916+organ90*2.14);
			vec2 hub90=organ90<.5?vec2(-.012,-.006):
				organ90<1.5?vec2(-.135,-.085):vec2(.188,.123);
			float root90=clamp((VERTEX.y+.135)/.201,0.,1.);
			float spread90=1.;
			float grow90=1.;
			if(organ90<.5){
				spread90=mix(.372,1.,open90);
				grow90=.846+.152*side90;
				// Young sepals still cup the unopened heart.
				if(petal90){
					float rim90=smoothstep(.0,1.,UV.y-2.);
					VERTEX.y+=rim90*(.068*(1.-open90)+.01*side90);
				}
			}else if(organ90<1.5){
				float bud90=smoothstep(-.914,.58,cos(instance90*1.29));
				grow90=.732+.258*bud90;
				spread90=.763+.221*bud90;
			}else{
				float pod90=smoothstep(.091,.814,age90+.17*side90);
				grow90=.352+.642*pod90;
				spread90=.478+.514*pod90;
				COLOR.rgb*=mix(vec3(.65,.923,.586),vec3(.921,.737,.697),age90);
			}
			// Shear from the buried end so the top remains seated.
			vec2 lean90=vec2(-.028*side90,.031*sin(instance90+organ90));
			VERTEX.xz=hub90+(VERTEX.xz-hub90)*spread90+lean90*root90;
			VERTEX.y=(VERTEX.y+.135)*grow90-.135;
			NORMAL.xz/=spread90;
			NORMAL.y=(NORMAL.y-dot(lean90,NORMAL.xz)*(1.-step(.999,root90))/.201)/grow90;
			NORMAL=normalize(NORMAL);
			if(petal90){
				float blush90=smoothstep(.38,1.,UV.y-2.);
				vec3 white90=vec3(1.012,.922,.773)*(.662+.338*(1.-blush90));
				COLOR.rgb=mix(COLOR.rgb*vec3(1.109,.898,.986),white90,
					smoothstep(.6,1.,flush90)*(organ90<.5?(.521+.186*blush90):.237*blush90));
			}
			wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		}else if(UV.y>9.5){
			int part90=int(floor((UV.y-9.75)*.25));
			vec2 hub90=part90==0?vec2(.417,.051):part90==1?vec2(-.314,-.287):
				part90==2?vec2(-.015,.338):part90==3?vec2(.159,-.293):vec2(-.421,.138);
			float along90=UV.y-10.-4.*float(part90);
			bool stem90=along90>1.5;
			float surface90=stem90?clamp(along90-2.,0.,1.):1.;
			UV.y=stem90?along90+2.:along90;
			float seed90=sin(instance90*2.4+float(part90)*2.39);
			float age90=.5+.5*sin(instance90+float(part90)*13.781);
			float upright90=smoothstep(.426,.962,seed90);
			float size90=1.-.157*age90-.394*upright90;
			vec2 arm90=VERTEX.xz-hub90;
			VERTEX.xz=hub90+arm90*size90+vec2(hub90.y,-hub90.x)*(.216*seed90*surface90);
			VERTEX.y+=surface90*(upright90*.069 + (.19*seed90*arm90.x+.076*arm90.y));
			if(!stem90){
				NORMAL=normalize(NORMAL-vec3(.19*seed90,0.,.076)*NORMAL.y/size90);
				float autumn90=smoothstep(.48,.997,age90)*smoothstep(-.59,.18,seed90);
				COLOR.rgb*=mix(vec3(.701,.931,1.142),vec3(1.59,1.047,.711),age90);
				COLOR.rgb=mix(COLOR.rgb,vec3(.174,.108,.031),autumn90*.692*smoothstep(.326,1.,along90));
			}
			wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		}
	}
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float height=smoothstep(.66,4.6,VERTEX.y);
	crown=vec3(height,clamp(.62*height+.49*smoothstep(.34,1.86,length(VERTEX.xz)),0.,1.),
		1.-smoothstep(.025,.68,VERTEX.y));
#if !defined(GALLERY_OPAQUE) && !defined(TREE_SOLID81)
	// Leave the projection and motion vectors intact. Only the main view
	// has a lens clearance. Neither the sun nor the lake gets a cutout.
	shore_fade80=0.;
	if(shore_limit80>0.){
		// Shore visibility follows the viewer, never a shadow camera.
		float d=length(MODEL_MATRIX[3].xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
		shore_fade80=smoothstep(shore_limit80,shore_limit80+8.,d);
	}
	lens_reach_sq=0.;
	vec3 eye_delta=INV_VIEW_MATRIX[3].xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	if(!IN_SHADOW_PASS && fog_map && !lilypad && softness>0. && softness<.21 && CAMERA_POSITION_WORLD.y>0.
			&& PROJECTION_MATRIX[3].w<.5 && dot(eye_delta,eye_delta)<.0001){
		vec3 ray=focus-CAMERA_POSITION_WORLD;
		// On a low orbit the same branch sweeps much farther across the
		// frame. Hand back the original clearance by the command angle.
		// TreeDepth uses both outer radii (plus a one centimetre guard).
		float reach90=mix(5.6,3.2,smoothstep(.182,.513,abs(INV_VIEW_MATRIX[2].y)));
		lens_reach_sq=clamp(.222*dot(ray,ray),.0625,reach90*reach90);
	}
#endif
	float phase = dot(wp.xz, vec2(-.71,-.32));
	float t=air_time*1.49+wind*.737;
	vec2 motion = crown_wind87(phase,t,VERTEX.y,softness,wind);
#ifdef CROWN80
	if(fog_map && !survey_woods && !lilypad && softness>.041 && softness<.102){
		vec4 seasonal=woodland80(COLOR.rgb,MODEL_MATRIX[3].xz,UV,softness,crown,phase*4.69+t*3.67);
		COLOR.rgb=seasonal.rgb;
		motion+=vec2(-.28,.96)*seasonal.a*(.0016+.0061*wind);
	}
#endif
	// The opaque broadleaf charts put the folded spine at u=10.5. Their
	// outside vertices include the short notches on the maple and elm.
	// Interpolating a vertex mark follows those contours even when their
	// widths differ. Reuse the unused colour component, never ALPHA.
	if(!IN_SHADOW_PASS && !lilypad && softness>.06 && softness<.16){
		COLOR.a=step(.018,abs(UV.x-10.5));
	}
	if(lilypad && swell90){
		float flow=current90>=0.?current90:air_time*(.72+.95*wind);
		// Average the short components over the metre-scale water grid.
		// The rooted stem base never moves. Folded leaves roll with the
		// wave slope instead of translating the entire cluster as a unit.
		vec3 phase90=basin_phase90(wp.xz,flow);
		vec3 amp=basin_amplitude90(wind,rain)*vec3(.862,.897,.786);
		float bob=dot(sin(phase90),amp);
		float span90=max(.01,length(MODEL_MATRIX[1].xyz));
		float float90=smoothstep(-.126,.003,VERTEX.y);
		VERTEX.y+=bob*float90/span90;
		wp.y+=bob*float90;
		vec3 tilt90=-cos(phase90)*amp;
		face=normalize(face+face.y*vec3(dot(tilt90,BASIN_KX),0.,dot(tilt90,BASIN_KZ)));
	}
	VERTEX += crown_bend87(motion,mat3(MODEL_MATRIX));
	surface_pos=wp;
	variation=.95+.085*sin(dot(MODEL_MATRIX[3].xz,vec2(342.23,5.91)));
}
#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"

// Return pigment coverage and the two slopes of the same filtered ridge.
// UV spans the full width. The signed side coordinate spans -1..1.
vec3 side_veins(float side,float along,vec2 footprint){
	float across=abs(side);
	float line;
	vec2 gradient;
	if(softness<.08){
		// Bisectors of the three folded lobes in broadleaf79.py.
		// Keep the sign to shade the lit flank opposite the shaded one.
		float v=along-.363;
		float slope=v<-.1585*across?-.324:(v<.284*across?.007:.561);
		line=v-slope*across;
		gradient=vec2(-2.*slope*sign(side),1.);
	}else if(softness<.11){
		// Willow secondaries curve gently toward the apex.
		line=(fract((along-across*(.151-.05*across))*8.)-.5)*.125;
		gradient=vec2(-(.302-.2*across)*sign(side),1.);
	}else{
		// Parallel bamboo veins, rolled across the narrow axis only.
		line=(fract(side*4.)-.5)*.125;
		gradient=vec2(1.,0.);
	}
	float pixel=dot(abs(gradient),footprint);
	float width=(softness<.08?.019:.011)*(1.-.59*across);
	float u=clamp(line/(width+.48*pixel),-1.,1.);
	float ridge=(1.-smoothstep(.015,.067,pixel))*(1.-smoothstep(.0,1.,abs(u)))*width/max(width,pixel);
	return vec3(ridge,gradient*(.246*u*ridge));
}

// One folded pine spray has two geometric tips at (u=.26/.74, v=0).
// Track each tapered half's centreline so the needle grooves converge
// at that tip. Return pigment gain and the signed slope of the bundle.
vec2 needle_fibres(float side,float tip,vec2 dx,vec2 dy){
	float lower=min(1.,tip/.468);
	float upper=min(1.,(1.-tip)/.532);
	float span=max(.025,min(lower,upper));
	float centre=.5*lower-.02*(1.-upper);
	float u=(abs(side)-centre)/span;
	float cycle=u*2.19+(side<0.?.318:.167)+.184*tip;
	// Measure the phase gradient across the needle. A steep slope along
	// its length alone should not smear the groove on a grazing blade.
	float dv=tip<.468?(.5+u)/.468:(-.02-u)/.532;
	vec2 grad=vec2(2.*sign(side),dv)*(2.19/span)-vec2(0.,.184);
	float pixel=length(vec2(dot(grad,dx),dot(grad,dy)));
	float fade=1.-smoothstep(.224,.506,pixel);
	float flute=fract(cycle)-.5;
	float crest=1.-smoothstep(.0,.212,abs(flute));
	float gap=smoothstep(.238,.492,abs(flute));
	return fade*vec2(.14+.187*crest-.713*gap,.963*flute*sign(side)*(1.-gap));
}

void fragment(){
	// Take derivatives before cutouts. The UV islands for nearby leaf blades
	// and bark need not agree across a quad straddling an occlusion edge.
	vec2 dx=dFdx(UV);
	vec2 dy=dFdy(UV);
	vec2 footprint=abs(dx)+abs(dy);
	vec2 bark_uv=vec2(surface_pos.y,surface_pos.x*.882+surface_pos.z*.729)*vec2(.21,.753);
	vec2 bark_dx=dFdx(bark_uv);
	vec2 bark_dy=dFdy(bark_uv);
#if !defined(GALLERY_OPAQUE) && !defined(TREE_SOLID81)
	vec2 coverage_pixel=FRAGCOORD.xy;
	if(IN_SHADOW_PASS && (crown_mix!=0. || shore_fade80>0.)){
		// A shadow atlas tile moves with its split. Give every sample on
		// the same light ray the same threshold across both meshes, even
		// if they intercept the ray at different heights. For the sun
		// remove the light camera translation, leaving the light plane
		// in metres. A point or spot light uses its local ray direction.
		if(PROJECTION_MATRIX[3].w>.5){
			coverage_pixel=floor((VERTEX.xy-VIEW_MATRIX[3].xy)*96.);
		}else{
			coverage_pixel=floor(VERTEX.xy*(768./max(.001,length(VERTEX))));
		}
	}
	if(shore_fade80>.0 && fract(52.982*fract(dot(coverage_pixel,vec2(.06711056,.00583715))))<shore_fade80){discard;}
	if(crown_mix!=0.){
		// The two meshes cover complementary pixels. Transpose the
		// pattern so the actor mask cannot suppress one LOD selectively.
		float n=fract(52.982*fract(dot(coverage_pixel.yx,vec2(.06711056,.00583715))));
		if((n<abs(crown_mix))!=(crown_mix>0.)){discard;}
	}
	if(!lilypad && softness>0. && softness<.21){
		if(lens_reach_sq>0.){
			// Test the wind-deformed fragment in camera space. The near
			// relief has no dependence on cursor position or actor count.
			float lens=0.;
			float d2=dot(VERTEX,VERTEX);
			if(d2<lens_reach_sq){
				// Full coverage beside the optical centre prevents stacked
				// leaves leaving speckles in front of a moving silhouette.
				// Use the depth of the lens, not a constant per-leaf opacity.
				vec2 off80=(SCREEN_UV-vec2(.5,.529))*vec2(1.19,1.);
				float axis80=1.-smoothstep(.073,.69,length(off80));
				float extent80=mix(.467,.997,axis80);
				lens=1.-smoothstep(extent80-.354,extent80,d2/lens_reach_sq);
			}
			float actor=landmark_coverage(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z);
			if(actor>0. || lens>0.){
				// Keep the outer wood and leaf silhouette; multiple remaining
				// dither layers would make a face inscrutable under a canopy.
				bool wood=(UV.x>4.8 && UV.x<8.1) || (UV.x>11.8 && UV.x<15.2);
				float rim=max(1.-smoothstep(.0,.26,crown.x),smoothstep(.74,.98,crown.x));
				float cut=actor*(wood?.66:.85)*(1.-.39*rim);
				// Only the front part of the actor cone fills in completely.
				// Taper coverage on the outer branches as the camera pans.
				if(actor>.002){
					// Tie the feather to clusters of leaves in their undeformed
					// position. This breaks up perfect circles without a new
					// screen-space random pattern on every frame.
					vec2 grove=sin(vec2(dot(surface_pos,vec3(7.3,10.4,5.8)),
						dot(surface_pos,vec3(-16.4,8.1,19.54))));
					float branch=.14*grove.x+.087*grove.y+.091*face.y;
					float spot=smoothstep(.225,.854,actor);
					float peel=.522+branch*(wood?.52:1.);
					float taper=smoothstep(peel-.141,peel+.141,actor);
					cut=mix(.42*cut,taper,.67+.33*spot);
					cut=max(cut,smoothstep(.685,.883,actor));
				}
				cut=max(cut,lens);
				float n=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
				if(n<cut){discard;}
			}
		}
	}else if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
#endif
	vec3 tint=COLOR.rgb*variation;
	float alpha = fog_map ? texture(sight,(surface_pos.xz-region.xy)/region.zw).r : 1.;
	float h=face.y;
	vec3 grain=vec3(0.);
	float wet=rain;
	float range_m=length(VERTEX);
	float closeup=1.-smoothstep(4.5,25.,range_m);
	float gloss=.213;
	float texture_roughness=.85;
	float cavity=1.;
	vec3 transmission=vec3(0.);
	vec3 up=VIEW_MATRIX[1].xyz;
	if(softness<.001){
		vec3 p=surface_pos*.476;
		vec3 k=abs(face);
		k=k*k;
		vec4 a=texture(rock,p.xz);
		vec4 b=texture(rock,p.zy*vec2(1.,-1.));
		vec4 c=texture(rock,p.xy*vec2(1.,-1.));
		vec4 s=a*k.y+b*k.x+c*k.z-.5;
		vec4 chisel=texture(rock,vec2(p.x-p.z*.424,p.z+p.y)*.357);
		grain=vec3(a.r-.5,.0,a.g-.5)*k.y+vec3(.0,.5-b.g,b.r-.5)*k.x+vec3(c.r-.5,.5-c.g,.0)*k.z;
		tint*=max(.31,.973+1.135*s.b+.54*s.a+.675*(chisel.b-.5));
		tint=mix(tint,vec3(.061,.078,.026),smoothstep(.61,.946,chisel.a+.47*s.a)*smoothstep(-.23,.85,h)*.66);
		wet=max(wet,1.-smoothstep(.011,.17,surface_pos.y+(fog_map?.0:.41)+.067*s.a));
		tint*=1.-wet*.412;
		texture_roughness=.884-.198*wet;
		gloss=.17+.146*wet;
	}else if(lilypad){
		if(UV.x>23.98 && UV.x<25.02){
			// marsh80. The twelve folds of each leaf follow the exported
			// polar UV, even where the water and the plant move independently.
			if(UV.y<1.5){
				vec3 n=normalize(face*(face.y<0.?-1.:1.)+vec3(0.,.065,0.));
				h=n.y;
				float radial=UV.y;
				float hub=1.-smoothstep(.012,.155,radial);
				float rim=smoothstep(.902,1.,radial);
				// Midrib width in the leaf plane, integrated over a fragment.
				// Branches curve toward the margin and resolve only at macro
				// scale. Distal fibres fade before their one-pixel limit.
				float sector=fract(12.*(UV.x-24.)+.5)-.5;
				float spoke_px=max(12.*length(vec2(dx.x,dy.x)),.0001);
				float weight=closeup*(1.-smoothstep(.233,.741,spoke_px))*(1.-hub);
				float width=.044+.031*(1.-radial);
				float ridge=(1.-smoothstep(.013,width+.63*spoke_px,abs(sector)));
				float rib=ridge*min(1.,1.68*width/spoke_px);
				float fine_px=6.3*footprint.y+1.43*spoke_px;
				float fork=radial*6.3-abs(sector)*(1.38-.099*cos(13.*radial))-.29*sector*sector;
				float split=abs(fract(fork+.5)-.5);
				float fine=(1.-smoothstep(.19,.63,fine_px))*(1.-smoothstep(.007,.074+.44*fine_px,split));
				float vein=weight*(rib+.41*fine*(1.-1.53*abs(sector)));
				float slope=weight*sign(sector)*rib*min(1.,abs(sector)*34.);
				float outer=sin(UV.x*31.4159+radial*5.);
				float age=(.5+.5*outer)*smoothstep(.937,1.,radial);
				NORMAL=normalize(mat3(VIEW_MATRIX)*n+.159*slope*TANGENT);
				tint*=vec3(.816,.956,1.047)*(1.-.083*wet);
				tint=mix(tint,vec3(.339,.419,.142),.39*hub+.128*rim+.367*age);
				tint+=vec3(.049,.078,.021)*vein;
				texture_roughness=.574-.137*wet+.049*vein-.019*rim;
				gloss=.265+.086*wet;
				cavity=.931-.163*hub;
				transmission=vec3(.101,.175,.071)*(1.-.284*vein);
			}else if(UV.y<3.5){
				// Blush deepens at the tips. Thin rims glow in backlight.
				float rim=smoothstep(.18,.5,abs(UV.x-24.5));
				float petal=UV.y-2.;
				float folds=(1.-smoothstep(.022,.079,footprint.x))*closeup;
				float stria=cos(37.6991*(UV.x-24.5)+1.26*petal);
				tint*=1.+.072*folds*stria;
				tint*=vec3(1.036,.973,.991)*(.889+.188*smoothstep(.06,.791,petal));
				NORMAL=normalize(NORMAL+TANGENT*(.081*stria*folds));
				texture_roughness=.679-.103*wet-.046*rim;
				gloss=.218+.071*wet;
				cavity=.828+.172*petal;
				transmission=vec3(.379,.245,.221)*(.72+.31*rim+.17*petal);
			}else{
				texture_roughness=.787-.115*wet;
				transmission=vec3(.132,.108,.063);
			}
		}else if(tint.g>tint.r){
			// Leaf disks are meshed from the centre outwards. Light their upper side.
			vec3 n=normalize(face*(face.y<0.?-1.:1.)+vec3(0.,.12,0.));
			h=n.y;
			NORMAL=mat3(VIEW_MATRIX)*n;
			tint=mix(tint,vec3(.067,.176,.094),.23)*mix(.89,1.08,h);
			texture_roughness=.644-.131*wet;
			gloss=.289+.093*wet;
			transmission=vec3(.106,.156,.06);
		}else{
			transmission=vec3(.31,.219,.156);
		}
	}else if(softness>.041 && softness<.049 && UV.x>4.8 && UV.x<8.1){
		// Pine trunks/branches only. UV longitudinal arcs stay attached even
		// as wind bends the tree. The smaller limbs have finer scales.
		bool limb=UV.x>6.6;
		// Whole periods across the seam. A second, sheared scale breaks
		// the smooth plates up into smaller curls of peeling bark.
		vec2 arc=limb?vec2(1.,.687):vec2(1.,1.17);
		vec4 skin=textureGrad(periderm,UV*arc,dx*arc,dy*arc);
		vec4 flake=vec4(.5);
		if(!limb && closeup>0.){
			mat2 curl=mat2(vec2(2.,0.),vec2(.207,2.86));
			flake=textureGrad(periderm,curl*UV+vec2(.373,.157),curl*dx,curl*dy);
		}
		float fine_split=(flake.b-.514)*closeup;
		float glaze=smoothstep(.489,.744,skin.a+.263*fine_split);
		float weathering=clamp(.975+(skin.b-.532)*1.41+1.16*fine_split,.309,1.59);
		// Moss clings to damp root flares and collects in deeper cracks.
		float soil=clamp(crown.z*(1.+.749*(skin.a-skin.b)),0.,1.);
		vec3 resin=tint*vec3(.746,.892,1.071);
		vec3 wool=mix(vec3(.117,.124,.104),vec3(.045,.057,.026),soil);
		tint=mix(resin,wool,glaze*.769)*weathering*(1.-.209*wet-.148*soil);
		tint*=mix(vec3(1.),vec3(.689,.944,.73),soil*smoothstep(.204,.541,skin.a));
		vec2 d=(skin.rg-.5)*(limb?.92:1.524)*(.72+.28*closeup);
		d+=(flake.rg-.5)*1.191*closeup;
		NORMAL=normalize(NORMAL+TANGENT*d.x+BINORMAL*d.y);
		texture_roughness=.863-.171*wet-.121*(skin.b-.5)-.083*fine_split+.047*glaze;
		gloss=.196+.108*wet;
		cavity=(.771+.145*crown.x-.197*soil)*(.878+.157*smoothstep(.136,.58,skin.b));
	}else if(softness<.211 && UV.x>11.8 && UV.x<15.2){
		// Broadleaf bark (12..13) and bamboo culms (14..15) use a circular
		// section and longitudinal metres. Cambium and culm fibres follow it.
		bool bamboo=UV.x>13.7;
		vec2 scale=bamboo?vec2(.238,1.):vec2(.466,1.);
		vec4 fibres=textureGrad(bark,UV.yx*scale,dx.yx*scale,dy.yx*scale)-.5;
		float rough_bark=bamboo?.313:.96;
		float foot=crown.z;
		tint*=(1.+(fibres.b*1.01+fibres.a*.46)*rough_bark)*(1.-.233*wet-.205*foot);
		tint*=mix(vec3(1.),vec3(.741,.91,.781),foot*smoothstep(-.16,.22,fibres.a));
		// heartwood uses the image's upward normal convention. After the
		// UV swap its green channel points against the ring tangent.
		vec2 d=vec2(-fibres.g,fibres.r)*rough_bark*(.71+.53*closeup);
		NORMAL=normalize(NORMAL+TANGENT*d.x+BINORMAL*d.y);
		texture_roughness=(bamboo?.634:.836)-.143*wet-.116*fibres.b;
		gloss=(bamboo?.293:.196)+.138*wet;
		cavity=(.84+.12*crown.x-.227*foot)*(.98+.159*fibres.b);
	}else if(softness<.211){
		// Pine fans use 0..1 and point toward v=0. Willow, maple and bamboo
		// blades use 10..11 and v=1 at the tip. Older meshes include untagged
		// woody twigs, so keep their pigment-based separation.
		bool pine=softness>.041 && softness<.049;
		bool tagged=UV.x>9.8 && UV.x<11.2;
		float hue=tint.r-tint.g;
		float ochre=smoothstep(.043,.082,hue);
		// Pine wood is tagged separately, so the dry needles in a spray
		// keep their slender folds without inheriting a bark normal.
		float straw=pine?smoothstep(.002,.043,hue):0.;
		float leaf=(tagged||pine)?1.:1.-smoothstep(-.005,.014,hue)*(1.-ochre);
		if(leaf<.999){
			// Older Ink branches have no cylindrical UV. Keep their world
			// grain registered to the resting pose while the twig bends.
			vec4 s=textureGrad(bark,bark_uv,bark_dx,bark_dy)-.5;
			tint*=1.+(1.-leaf)*(s.b*.863+.326*s.a);
			grain=vec3(-s.g*.837,s.r,-s.g*.61)*(1.-leaf);
		}
		float tip=tagged?UV.y:(pine?1.-UV.y:.53);
		tip=clamp(tip,0.,1.);
		float lit=crown.y;
		float blade_pixel=max(footprint.x,footprint.y);
		float leaf_detail=closeup*(1.-smoothstep(.11,.64,blade_pixel));
		float side=(UV.x-(tagged?10.5:.5))*2.;
		float rib=1.-smoothstep(.0,(tagged?.047:.089)+footprint.x,abs(side));
		float vein=(tagged?1.:(pine?.42:0.))*leaf_detail;
		float base_rib=rib*(1.-tip*.62)*vein;
		float fibre_slope=0.;
		vec3 tilt=.127*up;
		if(tagged && blade_pixel<.14 && closeup>0.){
			float resolved=vein*(1.-smoothstep(.074,.14,blade_pixel));
			float flank=resolved*(1.-rib);
			vec3 fine;
#ifdef CROWN80
			if(fog_map && !survey_woods && softness<.08 && hue<.0){
				// The green elm has oblique teeth rather than maple lobes.
				float lateral=elm_veins80(abs(side),tip,footprint);
				fine=vec3(lateral,.048*side*lateral,0.);
			}else{
				fine=side_veins(side,tip,footprint);
			}
#else
			fine=side_veins(side,tip,footprint);
#endif
			// A thinner, rolled margin passes more backlight than a rib.
			// Dry edges scatter the specular lobe. Both effects taper out
			// before a blade becomes subpixel, including at grazing angles.
			float rim=flank*smoothstep(.631,1.,COLOR.a);
			base_rib+=.872*fine.x*flank-.396*rim;
			fibre_slope=fine.y*flank+.079*rim*side;
			tilt+=BINORMAL*(fine.z*flank);
			leaf_detail*=1.-.337*rim-.16*resolved*rib;
		}
		vec3 colour=mix(vec3(.693,.855,.976),vec3(1.048,1.068,.941),lit);
		colour*=mix(vec3(.877,.925,.994),vec3(1.092,1.041,.894),tip);
		colour*=1.+.217*base_rib+.054*vein*side*side;
		if(pine){
			// Dark cool bases, a grey-green bloom on the exposed needles.
			float fresh=1.-straw;
			float grey=dot(tint,vec3(.22,.703,.077));
			tint=mix(tint,vec3(grey),fresh*(.078+.07*tip));
			colour*=mix(vec3(1.),mix(vec3(.886,.947,1.074),vec3(.923,.956,1.168),tip),fresh);
			if(blade_pixel<.122 && closeup>0.){
				vec2 fibres=needle_fibres(side,tip,dx,dy)*closeup*(1.-smoothstep(.081,.122,blade_pixel));
				colour*=1.+fibres.x;
				fibre_slope=fibres.y;
				// Reuse the resolved needle troughs for wax and light bleed.
				base_rib+=.213*fibres.x;
				leaf_detail*=1.+.34*min(fibres.x,0.);
			}
		}
		// Weeping willow tips have a silvery, glaucous underside. Keep
		// them apart from yellow-green pine growth and autumn maples.
		bool willow=softness>.08 && softness<.102;
		if(willow){
			colour*=mix(vec3(.955,.963,1.035),vec3(.736,.844,1.102),lit);
		}
		tint*=mix(vec3(.887,.925,.985),colour,leaf)*(1.-wet*mix(.235,.163,leaf));
		// Keep the highlight on the fold of the lamina. Smaller-than-pixel
		// details merge into a broader lobe instead of blinking as we pan.
		float arch=vein*side*(.128+.135*rib)+fibre_slope;
		tilt+=TANGENT*arch;
		NORMAL=normalize(NORMAL+leaf*(tilt-NORMAL*dot(tilt,NORMAL)));
		float underside=1.-smoothstep(-.46,.19,dot(NORMAL,up));
		if(willow){tint*=mix(vec3(1.),vec3(1.014,1.051,1.214),underside*leaf);}
		float moisture=wet*(1.-.42*underside);
		texture_roughness=mix(.854,mix(.738,.554,leaf_detail)+.075*underside-.168*moisture+.089*straw,leaf);
		gloss=mix(.187,.186+.143*leaf_detail+.094*moisture,leaf);
		cavity=mix(.789,.721+.254*lit+.024*tip,leaf);
		// Burley backlight is multiplied by ALBEDO during light composition.
		// Use relative spectral transmission. Multiplying by pigment again
		// would hide the warm light in a dark green or russet leaf.
		vec3 spectrum=mix(vec3(.78,1.,.419),vec3(1.,.81,.42),max(straw,smoothstep(.016,.136,tint.r-tint.g)));
		float thin=((pine?.141:.235)+.085*tip+.124*underside)*(1.-.43*straw);
		transmission=spectrum*thin*leaf*(.726+.274*lit)*(1.-.38*base_rib);
	}else{
		// Reeds and distant grass. Their stalks shade one another at the
		// base, but direct light passes through the upper, thinner parts.
		float top=1.-crown.z;
		gloss=.179+.055*top+.062*wet;
		texture_roughness=.813-.089*top-.115*wet;
		tint*=vec3(.904,.975,.968)*(1.-.189*wet);
		cavity=.746+.254*top;
		transmission=vec3(.215,.295,.138)*(.489+.511*top);
		if(UV.x>21.98 && UV.x<23.02){
			// Reed awns are fine, pale and dry. The culm beneath them
			// stays comparatively dark and only the blades have leaf ribs.
			if(UV.y>3.5){
				float awn=UV.y-4.;
				tint*=vec3(1.084,1.015,.991);
				texture_roughness=.861-.104*wet;
				gloss=.147+.079*wet;
				transmission=vec3(.374,.316,.212)*(.651+.411*awn);
			}else if(UV.y>1.5){
				transmission*=.373;
				texture_roughness=.738-.149*wet;
			}else if(footprint.x<.213 && closeup>0.){
				float side=UV.x-22.5;
				float detail=closeup*(1.-smoothstep(.061,.213,footprint.x));
				float rib=1.-smoothstep(.0,.059+.47*footprint.x,abs(side));
				float fine=(1.-smoothstep(.037,.119,footprint.x))*cos(side*25.1327);
				tint*=1.+detail*(.129*rib+.035*fine);
				NORMAL=normalize(NORMAL+TANGENT*(.19*side*detail));
				texture_roughness-=.074*detail;
			}
		}
	}
	vec3 grit=mat3(VIEW_MATRIX)*grain;
	NORMAL=normalize(NORMAL+grit-NORMAL*dot(NORMAL,grit));
	tint*=surface_daylight(surface_pos);
	float frost=snow*smoothstep(.35,.95,h);
	ALBEDO=mix(tint,vec3(.72,.77,.69),frost)*alpha;
	EMISSION=tint*.006*alpha;
	// cull_disabled already faces NORMAL toward the viewer on the reverse.
	AO=clamp(cavity,.47,1.);
	AO_LIGHT_AFFECT=.115;
	ROUGHNESS=mix(1.,clamp(texture_roughness+.07*frost,.408,.955),alpha);
	SPECULAR=gloss*alpha;
	RECEIVE_SUN(surface_pos);
	BACKLIGHT=transmission*(1.-frost);
}
