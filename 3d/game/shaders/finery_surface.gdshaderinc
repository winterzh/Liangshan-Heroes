#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/prelight.gdshaderinc"

#include "res://shaders/dress_light.gdshaderinc"

#ifdef LINED_FLAX
varying flat float reverse_panel;
#endif

void vertex() {
#ifdef LINED_FLAX
	// Only these three physically paired panels are one-sided. Preserve
	// single-layer ties, sleeves and the unpaired edges of the hem.
	reverse_panel = UV.x < -2.5 ? 1.0 : 0.0;
	UV.x += reverse_panel * 4.0;
#endif
	dress_view=dress_exposure(VERTEX.y,length(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
}

uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic,repeat_enable,hint_default_white;
uniform sampler2D detail : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stitch81 : filter_linear_mipmap_anisotropic,repeat_enable;
uniform int fabric=0;
uniform float woven=1.;
uniform vec2 repeat_uv=vec2(4.);
uniform bool iron=false;
uniform vec3 sash_colour : source_color=vec3(1.);

void fragment() {
#ifdef LINED_FLAX
	if (!FRONT_FACING && reverse_panel > .5) {discard;}
#endif
	vec3 dye=texture(diffuse_map,UV).rgb*COLOR.rgb;
	vec2 coord=UV*repeat_uv;
	vec4 fine=texture(detail,coord);
	// Silk uses the second sample for the actual stitched pattern. On
	// wrapped locks the single longitudinal map supplies both scales.
	bool embroidered=fabric==1 || fabric==2;
	vec4 broad=vec4(.5,.5,.5,fine.a);
	if(!embroidered && fabric!=-1){
		broad=texture(detail,mat2(vec2(.136,.074),vec2(-.074,.136))*coord+vec2(.17,.32));
	}
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	float d=fine.b-.5;
	float fibre=broad.b-.5;
	float variation=.382*fibre+.67*d;
	float patches=broad.a-fine.a;
	vec3 transfer=prelight_transfer(UV2,COLOR.a);
	float cavity=1.-dot(transfer,vec3(.233,.686,.081));
	float ao=1.-.63*cavity;
	NORMAL_MAP=vec3(fine.rg,1.);
	float edge=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float metal_weight=.0;
	if(fabric>0){
		// Separate gold embroidery from red-dyed cloth and leather.
		float warm=smoothstep(.048,.184,dye.r-dye.b);
		float gold=smoothstep(.076,.253,dye.g)*smoothstep(.021,.099,dye.g-dye.b);
		float thread=warm*gold*woven;
		if(fabric==4) {
			// The side ties occupy U=12..13. Retain the baked folds below the
			// faction tint, with narrow hem stitches that filter away at range.
			float width=abs(fract(UV.x)-.5);
			float footprint=max(fwidth(UV.x),.001);
			float aa=min(.15,.59*footprint);
			float band=1.-smoothstep(.012-aa,.020+aa,abs(width-.378));
			float yarn=1.-smoothstep(.009-aa,.014+aa,abs(width-.451));
			thread=(band*.85+yarn*.66)*(1.-smoothstep(.017,.156,footprint));
			float slub=1.+.107*cos(21.99*(width-1.33*UV.y))*(1.-smoothstep(.02,.09,footprint));
			dye=sash_colour*(.28+1.48*COLOR.r)*slub;
			dye=mix(dye,vec3(.645,.424,.188),thread*.79);
		}
		vec3 flax=dye*vec3(.845,.914,.98);
		if(fabric==3) flax*=flax_scatter(dress_view,COLOR.rgb);
		vec3 border=dye*vec3(.998,.884,.688);
		float raised=smoothstep(-.095,.15,d);
		vec3 textile=mix(flax,border,thread);
		float finish=.673+.225*fine.a+.245*patches-thread*(.156+.087*raised);
		if(embroidered){
			// These coordinates follow the authored dye, not repeat_uv,
			// which tiles only the underlying yarn. Suppress the fine weave
			// under the cord and use the padded edge to turn the normal.
			vec2 dx=dFdx(UV);
			vec2 dy=dFdy(UV);
			vec2 size81=fabric==1 ? vec2(1024.) : vec2(768.,192.);
			float span=max(length(dx*size81),length(dy*size81));
			float read81=1.-smoothstep(17.,101.,span);
			vec4 cord=vec4(.5,.5,.0,.745);
			if(read81>.0){cord=textureGrad(stitch81,UV,dx,dy);}
			float embroidery=cord.b*read81;
			thread=mix(thread,thread*.11+.84*cord.b,read81);
			variation*=.57-.28*embroidery;
			finish=mix(finish,cord.a+.052*cavity+.032*d,read81);
			vec2 yarn=(fine.rg-.5)*(.59-.31*embroidery);
			vec2 relief=(cord.rg-.5)*read81;
			NORMAL_MAP=vec3(clamp(vec2(.5)+yarn+relief,vec2(.08),vec2(.92)),1.);
		}
		ALBEDO=textile*(1.+.85*variation)*(1.-.125*cavity);
		ROUGHNESS=clamp(finish,.477,.96);
		// Warp tension makes raised gold threads catch a narrower streak.
		// Reduce fabric sparkle as the weave passes the pixel footprint.
		float edge_wear=edge*edge*(1.-.5*cavity);
		float lint=(.032+.071*thread)*edge_wear;
		ALBEDO*=vec3(1.)+vec3(.78,.9,1.)*lint;
		METALLIC=.32*thread;
		metal_weight=.32*thread;
		NORMAL_MAP_DEPTH=(embroidered ? .876 : mix(.77,.51,thread))*(1.-.52*dress_view.y);
		SPECULAR=.122+.143*thread;
		ao*=1.-.20*smoothstep(.06,.31,-d);
		BACKLIGHT=flax*.039*ao;
	} else if(fabric==0) {
		// Blackened iron in the seams, rubbed edges on the raised relief.
		float aged=smoothstep(.386,.742,fine.a+.146*cavity+.194*patches);
		float rub=smoothstep(-.048,.17,variation-.097*cavity);
		vec3 patina=iron ? vec3(.52,.55,.57):vec3(.287,.55,.46);
		vec3 metal=iron ? vec3(.767,.829,.88):vec3(.89,.744,.513);
		vec3 deepen91=iron ? vec3(.951,.976,1.021) : vec3(.866,.931,.979);
		float tarnish91=clamp(.228*cavity+.537*aged+.153*(1.-rub),0.,1.);
		ALBEDO=dye*mix(metal,patina,tarnish91)*(.863+.71*variation+.188*rub)*deepen91;
		ALBEDO*=1.-.213*cavity*(1.-rub);
		metal_weight=clamp(.83-.318*aged+.071*rub,.43,.94);
		METALLIC=metal_weight;
		ROUGHNESS=clamp(.244+.51*fine.a+.06*cavity-.104*rub+.08*patches,.278,.76);
		SPECULAR=.382;
		NORMAL_MAP_DEPTH=.836;
		ao*=1.-.18*aged;
	} else if(fabric==-1){
		// V follows the skinned locks. Filter each strand's response when
		// either its UV seam or its triangular section falls under a pixel.
		float strand=max(smoothstep(.12,1.01,length(fwidth(NORMAL))),
			smoothstep(.029,.16,fwidth(UV.x)));
		float along=abs(dot(BINORMAL,VIEW));
		float silk=(1.-smoothstep(.07,.83,along))*(1.-strand);
		// Wider wrapped locks carry the long grain. Sample a second
		// scale along it so a faceted clump never reads as a brass rod.
		vec2 axis91=vec2(UV.x*.171+.174,UV.y*.517+.34);
		vec4 tuft91=texture(detail,axis91);
		float fray91=tuft91.b-.51;
		float tone91=smoothstep(.052,.179,dye.r-dye.b);
		float shaft=1.+(1.142-.824*strand)*d+fray91*(.641-.481*strand);
		dye*=mix(vec3(1.),vec3(.512,.548,.671),tone91);
		vec3 keratin=dye*vec3(.87,.896,.926)+vec3(.0029,.0031,.0035);
		keratin*=mix(1.,.895,strand)*shaft*(1.-.194*cavity);
		// A cooler sheen carried by the silhouette, with ochre remaining
		// in sunlit tips. A broad lobe is stable at half-pixel widths.
		keratin+=vec3(.0039,.0056,.0078)*silk*edge*(1.-.42*cavity);
		NORMAL_MAP=vec3(clamp(fine.rg+(tuft91.rg-.5)*.495,.143,.856),1.);
		ALBEDO=keratin;
		SPECULAR=(.107+.064*silk)*(1.-.866*strand);
		ANISOTROPY=.362*silk;
		ANISOTROPY_FLOW=vec2(.0,1.);
		ROUGHNESS=clamp(fine.a+.031-.057*silk+.048*cavity+.149*strand,.488,.894);
		NORMAL_MAP_DEPTH=.583*(1.-strand);
		RIM=.026*(1.-.85*strand);
		BACKLIGHT=keratin*.033;
		RIM_TINT=.88;
	} else if(fabric==-2){
		// Exposed skin has a separate pore and pigment chart. Preserve the
		// warm reflected colour between fingers, avoid gold streaks on necks.
		// Hue comes from the actor, with the same daylight response on both
		// sides of the jaw. The two bands use the existing skin samples.
		vec3 tissue=vec3(.747,.761,.771)*(vec3(1.)+vec3(.029,-.019,-.036)*cavity);
		float far_face=smoothstep(1.36,7.1,length(VERTEX));
		vec3 detail_skin=vec3(.813,.912,1.018)*d+vec3(.284,.364,.441)*fibre;
		ALBEDO=dye*tissue*(vec3(1.)+detail_skin);
		ALBEDO*=1.+.156*far_face+(.146+.37*far_face)*cloak_dusk;
		ROUGHNESS=clamp(.382+.427*fine.a+.071*cavity,.496,.822);
		NORMAL_MAP_DEPTH=.735-.35*far_face;
		SPECULAR=.159-.031*cavity;
		ao=1.-.534*cavity;
		BACKLIGHT=dye*vec3(.105,.031,.02);
	} else {
		ALBEDO=dye*vec3(.813,.775,.728)*(1.+.92*variation);
		ROUGHNESS=clamp(.548+.32*fine.a+.131*patches+.079*cavity,.44,.89);
		NORMAL_MAP_DEPTH=.525;
		SPECULAR=.207;
	}
	ALBEDO*=mix(vec3(1.),transferred_chroma(transfer),fabric==-2?.216:.431);
	if(fabric!=-2){ALBEDO=dress_light(dress_view,fabric==4?1.:.0,ALBEDO);}
	if(fabric>=0){
		RIM=dress_rim(dress_view,metal_weight,1.-edge)+(fabric>0?.015:.0);
		RIM_TINT=fabric>0?.81:.52;
	}
	AO=clamp(ao,.22,1.);
	AO_LIGHT_AFFECT=.173;
	ALBEDO*=projected_daylight((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
