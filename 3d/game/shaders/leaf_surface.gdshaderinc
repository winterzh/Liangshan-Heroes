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

void vertex(){
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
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
		lens_reach_sq=clamp(.207*dot(ray,ray),.0625,10.24);
	}
#endif
	float phase = dot(wp.xz, vec2(-.71,-.32));
	float t=air_time*1.49+wind*.737;
	float ripple = sin(phase+t)*.61+sin(phase*2.7+t*2.)*.19+sin(phase*.45+t*.55)*.34;
	float factor = max(0.,VERTEX.y)*softness;
	vec2 motion = vec2(.96,.28)*(wind*.68+ripple*(.12+wind*.47))*factor;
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
	VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(motion.x,-length(motion)*.21,motion.y) /
			max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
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
				vec2 off80=SCREEN_UV-vec2(.5,.529);
				float axis80=1.-smoothstep(.088,.412,length(off80));
				float nearness80=1.-smoothstep(.039,lens_reach_sq,d2);
				lens=nearness80*mix(.45*nearness80,1.,axis80);
			}
			float actor=landmark_coverage(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z);
			if(actor>0. || lens>0.){
				// Keep a trace of the silhouette even on a dense group of
				// targets. UVs identify pine limbs, bark and bamboo poles.
				bool wood=(UV.x>4.8 && UV.x<8.1) || (UV.x>11.8 && UV.x<15.2);
				float rim=max(1.-smoothstep(.0,.26,crown.x),smoothstep(.74,.98,crown.x));
				float cut=actor*(wood?.66:.85)*(1.-.39*rim);
				cut=max(cut,lens*(wood?.78:.93));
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
				float spoke_px=12.*footprint.x;
				float vein=0.;
				float slope=0.;
				if(spoke_px<.484 && closeup>0.){
					float sector=fract(12.*(UV.x-24.)+.5)-.5;
					float weight=closeup*(1.-smoothstep(.133,.484,spoke_px))*(1.-hub);
					float width=.031+.03*(1.-radial);
					float ridge=1.-smoothstep(0.,width+.484*spoke_px,abs(sector));
					float fine_px=8.*footprint.y+.97*spoke_px;
					float split=abs(fract(radial*8.-.97*abs(sector))-.5);
					float fine=(1.-smoothstep(.061,.326,fine_px))*(1.-smoothstep(.0,.072,split));
					vein=weight*(ridge*width/max(width,spoke_px)+.34*fine*(1.-1.78*abs(sector)));
					slope=weight*sign(sector)*ridge*min(1.,abs(sector)*34.);
				}
				NORMAL=normalize(mat3(VIEW_MATRIX)*n+.067*slope*TANGENT);
				tint*=vec3(.882,.977,1.004)*(1.+.192*vein-.069*wet);
				tint=mix(tint,vec3(.297,.331,.112),.354*hub+.119*rim);
				texture_roughness=.628-.137*wet+.049*vein-.022*rim;
				gloss=.281+.086*wet;
				cavity=.953-.067*hub;
				transmission=vec3(.122,.194,.076)*(1.-.284*vein);
			}else if(UV.y<3.5){
				// Blush deepens at the tips. Thin rims glow in backlight.
				float rim=smoothstep(.18,.5,abs(UV.x-24.5));
				float petal=UV.y-2.;
				float folds=(1.-smoothstep(.022,.079,footprint.x))*closeup;
				tint*=1.+.037*folds*cos(37.6991*(UV.x-24.5)+1.26*petal);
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
