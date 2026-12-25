shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
uniform float air_time=0.;
// Integrated surface flow during a battle. Timed gallery poses use air_time.
uniform float ripple_time=-1.;
uniform float rain=0.;
uniform float drop_time=-1.;
render_mode cull_disabled, specular_disabled;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform bool mirrored = false;
uniform vec4 reflected_window = vec4(0.,0.,1.,1.);
uniform bool veil_reflections = false;
// The defence basin has a signed bed and a graded outer shelf. The portrait
// pool and the old exercise coast use different water and depth scales.
uniform bool canyon_lake = false;
uniform float wind : hint_range(0.,1.) = 0.;
uniform float wave_scale = 1.;
uniform float night = 0.;
uniform float ring_time = -1.;
uniform vec2 ring_origin = vec2(0.);
// 两道局部毛细波与祭风大环分开计时，靠水面法线折射倒影。
uniform vec4 shore_wake81=vec4(0.);
uniform vec4 shore_wake_b81=vec4(0.);
uniform sampler2D depth_field : filter_linear, repeat_disable;
// landform.gd packs a signed bed, including the far shore beyond the map.
uniform sampler2D basin_depth : filter_linear, repeat_disable;
uniform float basin_margin = 0.;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform bool use_maps=false;
uniform bool fog_map=false;
uniform vec4 region=vec4(0.,0.,120.,120.);
varying vec3 wp;
#include "res://effects/climate/rain_contact84.gdshaderinc"
#include "res://effects/climate/shower85.gdshaderinc"
uniform sampler2D rooftops : hint_default_black, filter_nearest, repeat_disable;
varying vec3 swell;
varying float visibility;
varying float sparkle;
varying float lobe_width;
// x = direct light reaching the bed; y = direct light on the surface.
varying vec2 solar_factors;
float wave(vec2 p,float t){
	return sin(p.x*1.72-t*1.35+sin(.98*p.y))*.53+sin(p.x*.83+p.y*2.53-t*1.77)*.29+cos(p.y*.71+p.x*3.6-t*2.31)*.18;
}
float flow_clock(){
	return ripple_time>=0.?ripple_time:air_time*(.72+.95*wind);
}
#include "res://shaders/swell90.gdshaderinc"
uniform sampler2D water_roots90 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform bool water_roots_visible90=false;
vec2 wake_slope81(vec2 offset, float t, float weight) {
	float r2=dot(offset,offset);
	if(r2>1.21)return vec2(0.);
	float r=sqrt(max(r2,.000001));
	float front=.043+t*(1.11-.273*t);
	float spread=.035+.037*t;
	vec2 edge=(vec2(r-front)+vec2(0.,.117+.033*t))/spread;
	vec2 grad=edge*(1.-smoothstep(vec2(.01),vec2(1.55),abs(edge)));
	float strength=weight*smoothstep(0.,.055,t)*(1.-smoothstep(.08,1.12,t));
	return (offset/r)*dot(grad,vec2(.221,.108))*strength;
}
vec3 wave_amplitude(){
	return basin_amplitude90(wind,rain);
}
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	vec2 v=wp.xz/wave_scale;
	if(canyon_lake){
		// Long wind waves survive the world-space vertex spacing. Short
		// wavelets come from filtered normal maps below. The height envelope
		// stays inside lake_view.gd's conservative bound even in a squall.
		// Interpolate phase rather than normals. The phase is affine in
		// world XZ; the cosine is not. This removes the mesh diagonals
		// from the highlights and reflected skyline on the coarse grid.
		swell=basin_phase90(v,flow_clock());
		float height=dot(sin(swell),wave_amplitude())*wave_scale;
		VERTEX.y+=height;
		wp.y+=height;
	}else{
		float t=air_time*1.07+wind*.39;
		VERTEX.y+=wave(v,t)*(.021+wind*.147)*wave_scale;
		swell=vec3(cos(v.x*1.72-t*1.35+sin(.98*v.y)),cos(v.x*.83+v.y*2.53-t*1.77),.0);
	}
}

// A thin sediment layer visible through the water column. The underlying
// grain stays attached to the lake bed while light and waves move over it.
vec4 basin_pigment(vec2 p,vec4 bars,float depth_m,vec3 ray,float crest,float crosswave){
	// Snell ray to the sediment. Limit displacement in deep water where
	// there is no longer resolved detail on the bed.
	float path=depth_m/max(.4,-ray.y);
	vec2 on_bed=p+min(path,1.42)*ray.xz;
	vec4 grains=texture(ripples,mat2(vec2(.513,-.276),vec2(.276,.513))*on_bed+bars.rg*.042)-.5;
	float beds=smoothstep(-.31,.34,bars.a+.353*bars.b+.468*grains.a);
	vec3 bottom=mix(vec3(.175,.135,.082),vec3(.069,.085,.055),beds);
	// Dark inclusions in pale sand and lit flanks on the coarse grit.
	float grit=grains.b*.522+grains.r*.417+grains.a*.36;
	float shingle=smoothstep(.211,.301,grains.b+.45*grains.a-.137*bars.b);
	bottom*=1.+grit+.184*bars.r+shingle*(grains.g*.51-.434);
	// Narrow shafts are clearest between ankle-deep mud and open water.
	float strands=1.-smoothstep(.019,.131,abs(crosswave+.085*grains.a));
	float window=smoothstep(.038,.234,depth_m)*(1.-smoothstep(.42,1.17,depth_m));
	float caustic=(strands-.215)*window*.479*(1.-rain)*(1.-night);
	vec3 transmittance=exp(-path*vec3(1.991,1.392,1.543));
	vec3 pool=mix(vec3(.009,.037,.046),vec3(.018,.064,.052),.51+.715*bars.a+.411*bars.b);
	return vec4(mix(pool,bottom,transmittance)*(1.+.083*crest),caustic);
}

void fragment(){
	vec2 p=wp.xz/wave_scale;
	vec2 uv=(wp.xz-region.xy)/region.zw;
	float t=flow_clock();
	vec4 bars=vec4(0.);
	vec2 channel=p;
	if(canyon_lake){
		bars=texture(ripples,p*vec2(.0163,.0217)+vec2(.71,.317))-.5;
		channel+=.421*vec2(bars.a,bars.b)+.21*bars.rg;
	}
	vec4 a=texture(ripples,channel*.059-vec2(.022,.011)*t)-.5;
	vec4 b=texture(ripples,mat2(vec2(.744,.668),vec2(-.668,.744))*channel*.136-vec2(.039,.013)*t+.004*a.rg)-.5;
	vec2 capillary_scale=canyon_lake?vec2(.498,.268):vec2(.337);
	vec4 c=texture(ripples,channel*capillary_scale-vec2(.029,-.015)*t+b.rg*.013)-.5;
	// Signed depth across the dry edge gives the swash its true width.
	// Exactly one bathymetry fetch for either type of map.
	float depth;
	if(canyon_lake && basin_margin>0.){
		vec2 basin_uv=(wp.xz-region.xy+basin_margin+.5)/(region.zw+2.*basin_margin+1.);
		depth=texture(basin_depth,basin_uv).r*1.5-.3;
	}else{
		depth=use_maps?texture(depth_field,(uv*region.zw+.5)/(region.zw+1.)).r:.52+.17*b.a;
		if(canyon_lake){
			vec2 outside=max(vec2(0.),(abs(uv-.5)-.5)*region.zw);
			depth=mix(depth,.861,smoothstep(.0,6.4,length(outside)));
		}
	}
	float depth_m=max(.0,depth*2.5+wp.y);
	float shoal=use_maps?1.-smoothstep(.0,.38,depth+.034*a.b):0.;
	float scale=.77+.91*wind;
	vec2 slope=(a.rg+.69*vec2(.744*b.r+.668*b.g,-.668*b.r+.744*b.g)+(.424+rain*.48)*c.rg);
	float distance_m=length(VERTEX);
	// Project the reeds and floating leaves from their recorded roots. Wind
	// is weaker between stems. Only the outer bank is ruffled by the fetch.
	float roots=0.;
	if(water_roots_visible90){
		vec2 border=min(uv,1.-uv);
		vec2 plant=texture(water_roots90,uv).rg;
		roots=max(plant.r,.84*plant.g)*smoothstep(.0,.002,min(border.x,border.y));
		roots*=1.-smoothstep(32.,65.,distance_m);
	}
	lobe_width=.064+.086*clamp(wind,.0,1.)+.052*rain;
	if(canyon_lake){
		vec3 d=-cos(swell)*wave_amplitude();
		vec2 tilt=vec2(dot(d,BASIN_KX),dot(d,BASIN_KZ));
		float fetch=mix(.606,1.117,smoothstep(-.255,.322,bars.a+.48*b.a+.21*a.a));
		fetch*=mix(.632,1.,smoothstep(.012,.71,depth_m));
		slope=(tilt+(slope+.184*c.rg)*vec2(.318,.245)*scale)*fetch*(1.-.391*roots);
		// A tighter lobe on the resolved wavelets, broader in distant
		// pixels where the capillary field is integrated by the mip chain.
		lobe_width=.037+.079*wind+.065*rain+.031*smoothstep(17.,69.,distance_m);
	}else{
		slope=(swell.xy*vec2(.034,.026)+slope*vec2(.265,.213))*scale;
	}
	if(shore_wake81.w>0.){
		slope+=wake_slope81(wp.xz-shore_wake81.xy,shore_wake81.z,shore_wake81.w);
		if(shore_wake_b81.w>0.)slope+=wake_slope81(wp.xz-shore_wake_b81.xy,shore_wake_b81.z,shore_wake_b81.w);
	}
	// Capillary waves perturb the same normals that refract the sky and the live reflection.
	float footprint84 = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	float beads84 = .0;
	float local_film85 = .0;
	if (shower_count85 > 0) {
		local_film85 = shower_film85(wp.xz, bars.a);
	}
	if ((rain > .42 || local_film85 > .0) && distance_m < 66.) {
		float wet84 = max(smoothstep(.42,.94,rain),local_film85) * (1. - smoothstep(21.,66.,distance_m));
		if (max(abs(uv.x-.5),abs(uv.y-.5)) <= .5 && textureLod(rooftops,uv,0.).r > .0) wet84 = .0;
		vec4 impact84 = rain_contact84(wp.xz, rain>.42 ? (drop_time>=.0 ? drop_time : air_time) : shower_time85, min(.122, footprint84), wet84);
		slope += impact84.xy;
		slope += c.rg * (.118*local_film85*wet84);
		lobe_width += .027 * local_film85 * wet84;
		beads84 = impact84.z;
	}
	// Subpixel specular AA. Widen the GGX lobe by the unresolved
	// slope variance, especially on nearly horizontal views. Retain
	// the direction and strength of the visible long-wave normals.
	vec2 sx=dFdx(slope);
	vec2 sy=dFdy(slope);
	float rough_variance=dot(sx,sx)+dot(sy,sy);
	lobe_width=sqrt(lobe_width*lobe_width+min(.017,rough_variance*.143));
	vec3 world_normal=normalize(vec3(slope.x,1.,slope.y));
	NORMAL=normalize((VIEW_MATRIX*vec4(world_normal,0.)).xyz);
	float facing=clamp(dot(VIEW,NORMAL),.0,1.);
	float fresnel=pow(1.-facing,3.7);
	float crest=.43*a.b+.41*b.b+.16*c.b;
	vec3 albedo;
	float foam;
	float caustic=0.;
	if(canyon_lake){
		vec3 eye=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
		vec3 ray=refract(-eye,world_normal,.7502);
		vec4 basin=basin_pigment(p,bars,depth_m,ray,crest,a.b-.509*b.b+.271*c.b);
		albedo=basin.rgb;
		// A narrow capillary fringe makes the water meet the gravel.
		// Keep the transparent bed cool near sheltered plants instead of
		// projecting the distant bright sky all the way up the slope.
		float fringe=1.-smoothstep(.0,.198,depth_m+.053*c.a+.029*a.b+.069*bars.a);
		float leaf_litter=smoothstep(-.139,.186,.939*bars.b+.62*c.a+.395*b.a);
		albedo*=mix(vec3(1.),mix(vec3(.836,.907,.921),vec3(.516,.72,.687),leaf_litter),fringe);
		caustic=basin.a;
		// Wave fronts run up the sloping bed. Separate the broken leading
		// edge from the retreating film, leaving quiet stretches between.
		float lip=depth_m+.071*crest+.059*bars.b+.046*c.a;
		float swash=sin(30.6*lip+2.381*t+1.27*b.b+2.11*a.a);
		float pockets=smoothstep(-.079,.249,c.a+.49*b.a+.55*a.b+.147*c.b);
		float lace=(1.-smoothstep(.009,.136,lip))*(.146+.854*pockets);
		float edge=(1.-smoothstep(.072,.337,lip))*smoothstep(.604,.989,swash)*pockets;
		float gust=smoothstep(.488,.974,wind+.13*rain);
		foam=(lace+.67*edge)*(.197+.166*wind)+smoothstep(.239,.451,crest+.22*a.a)*gust*.359;
	}else{
		vec3 deep=mix(vec3(.038,.141,.124),vec3(.009,.061,.084),smoothstep(.19,.93,depth+.14*a.a));
		vec3 silt=mix(vec3(.177,.192,.098),vec3(.219,.293,.203),.49+.52*b.a);
		albedo=mix(deep,silt,.82*shoal)*(1.+.215*crest+.105*a.a);
		foam=(1.-smoothstep(.01,.095,depth+.036*a.b))*
				smoothstep(.068,.38,c.a+.51*b.a+.45*a.b)*.455;
		foam+=smoothstep(.198,.398,crest+.12*a.a)*(.014+wind*.411+rain*.12);
	}
	float ripple=0.;
	if(ring_time>=0.){
		float d=distance(wp.xz,ring_origin)-ring_time*4.2;
		ripple=(1.-smoothstep(.04,.21,abs(d)))*(1.-smoothstep(.45,1.45,ring_time));
	}
	albedo=mix(albedo,vec3(.668,.737,.687),clamp(foam+ripple+.391*beads84,0.,1.));
	visibility=fog_map?texture(sight,uv).r:1.;
	vec3 sky=mix(vec3(.275,.423,.534),vec3(.492,.567,.581),fresnel)*(1.-.49*rain)*(1.-.848*night);
	float distortion=mix(1.,.55,smoothstep(22.,83.,distance_m));
	// Unexplored water never gives away silhouettes from a second camera.
	float revealed=veil_reflections?smoothstep(.126,.38,visibility):1.;
	if(mirrored && revealed>0.) {
		vec2 screen=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y);
		if(canyon_lake){
			// Resolve in camera axes so rotating the view doesn't rotate
			// the wake. Bound even extreme wavelets by reflection.gd's crop.
			vec2 right=normalize(INV_VIEW_MATRIX[0].xz);
			vec2 wave_uv=vec2(dot(slope,right),dot(slope,vec2(right.y,-right.x)));
			// Nearby stems stay in contact with the bank. Reflections from
			// distant treetops and ridge lines travel further on each wave.
			wave_uv*=vec2(.173*facing,.418)*distortion*mix(.429,1.,smoothstep(.0,.697,depth_m));
			vec2 bend=wave_uv/vec2(.035,.115);
			screen+=wave_uv*inversesqrt(1.+bend*bend);
		}else{
			screen+=(slope+vec2(.063*crest,.121*crest))*vec2(.071,.27)*distortion;
		}
		vec2 reflected_uv=(clamp(screen,.001,.999)-reflected_window.xy)/reflected_window.zw;
		vec3 mirror_color=texture(mirror,reflected_uv).rgb;
		if(canyon_lake){
			// The SubViewport is already display-referred. Recover the
			// brighter sky between dark branches prior to the main exposure.
			vec3 reflected=mirror_color*mirror_color;
			float luminance=dot(reflected,vec3(.2126,.7152,.0722));
			reflected*=vec3(.898,.975,1.)/(1.082-.452*min(1.,luminance));
			sky=mix(sky,reflected,.979*revealed);
		}else{
			vec3 reflected=pow(max(vec3(.0),mirror_color),vec3(1.87));
			sky=mix(sky,reflected*vec3(.629,.814,.97),.88*revealed);
		}
	}
	float shine=(.099+.832*fresnel)*(1.-.5*shoal)*(1.-.62*foam);
	solar_factors=vec2(1.);
	if(canyon_lake){
		// At grazing angles the bank reflects even above shallow mud.
		// Give the planar image a small broad lobe for the subpixel ripples.
		float interface_f=.0204+.9796*pow(1.-facing,5.);
		shine=mix(interface_f,1.,.027+.113*(1.-facing))*(1.-.69*foam);
		float rim90=(1.-smoothstep(.0,.17,depth_m+.039*c.a+.028*b.b+.046*bars.a));
		shine*=1.-.427*rim90;
		// Refracted caustics vanish under the trees and never modulate
		// overcast skylight, specular glints, lanterns or spells.
		solar_factors=sky_sunlight(wp)*vec2(1.+caustic*(1.-foam),1.);
		sparkle=visibility*(1.-.246*shoal)*(1.-.64*rain)*(1.-.743*foam)*(1.-.545*rim90);
	}else{
		vec3 diffuse_cloud=projected_daylight(wp);
		albedo*=diffuse_cloud;
		sparkle=visibility*(1.-.61*shoal)*(1.-.64*rain)*diffuse_cloud.g;
	}
	// Algae settle in the calm water under plants. This darkens the
	// refracted bed and only the local fraction of the reflected sky.
	float occlusion=smoothstep(.033,.918,roots);
	albedo*=mix(vec3(1.),vec3(.506,.622,.576),occlusion);
	sky*=1.-.394*occlusion;
	sparkle*=1.-.794*occlusion;
	ALBEDO=albedo*visibility*(1.-shine);
	ROUGHNESS=.47+.14*wind;
	METALLIC=.0;
	EMISSION=(sky*shine+albedo*(.123+.115*crest)*(1.-night*.844)*(1.-rain*.53))*visibility;
	SPECULAR=0.;
}
void light(){
	float diffuse=max(dot(NORMAL,LIGHT),.0);
	vec3 half_angle=normalize(LIGHT+VIEW);
	float glancing=clamp(dot(NORMAL,half_angle),.0,1.);
	// A dielectric microfacet lobe for the sun on rippled water. The
	// visible geometric waves are separate from this unresolved roughness.
	float nov=clamp(dot(NORMAL,VIEW),.016,1.);
	float voh=clamp(dot(VIEW,half_angle),.0,1.);
	float a2=lobe_width*lobe_width;
	float falloff=1.-(1.-a2)*glancing*glancing;
	float distribution=a2/(PI*falloff*falloff);
	float shadow_v=diffuse*sqrt(nov*nov*(1.-a2)+a2);
	float shadow_l=nov*sqrt(diffuse*diffuse*(1.-a2)+a2);
	float visibility_ggx=.5/max(.0001,shadow_v+shadow_l);
	float fresnel=.0204+.9796*pow(1.-voh,5.);
	float glint=distribution*visibility_ggx*fresnel;
	// Smoothly compress very oblique sun paths in HDR, before tone mapping.
	float forward=glint/(1.+.449*glint);
	vec2 irradiance=LIGHT_IS_DIRECTIONAL?solar_factors:vec2(1.);
	vec3 incoming=ATTENUATION*LIGHT_COLOR*diffuse;
	DIFFUSE_LIGHT+=incoming*(irradiance.x/PI);
	SPECULAR_LIGHT+=incoming*irradiance.y*forward*sparkle;
}
