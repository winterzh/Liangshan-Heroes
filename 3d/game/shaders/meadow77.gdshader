shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
#include "res://chronicle/terrain/landmark.gdshaderinc"

uniform sampler2D sight:filter_linear,repeat_disable,hint_default_white;
uniform bool fog_map=false;
uniform vec4 region=vec4(0.,0.,120.,120.);
uniform sampler2D soil:filter_nearest,repeat_disable;
uniform bool use_soil=false;
uniform sampler2D bases91:filter_linear,repeat_disable,hint_default_black;
uniform bool estates91=false;
uniform int species=0;
uniform float dry_season=0.;
uniform float wind;
uniform float rain;
uniform float air_time;
uniform float fade_at=56.;
uniform float close_at=7.46;
varying vec3 spot;
varying vec3 normal_world;
varying float sun_tip;
varying float wetness;


// Interpolate in the same triangle as Landform.sample (one metre per cell).
float floor_at(vec2 p){
	ivec2 last=textureSize(soil,0)-ivec2(1);
	vec2 q=clamp(p,vec2(0.),vec2(last));
	ivec2 base=min(ivec2(q),last-ivec2(1));
	vec2 f=q-vec2(base);
	bool reverse=f.x+f.y>1.;
	ivec2 corner=base+ivec2(reverse?1:0);
	vec2 w=reverse?1.-f:f;
	float a=texelFetch(soil,corner,0).r;
	float b=texelFetch(soil,base+ivec2(reverse?0:1,reverse?1:0),0).r;
	float c=texelFetch(soil,base+ivec2(reverse?1:0,reverse?0:1),0).r;
	return a+(b-a)*w.x+(c-a)*w.y;
}

void vertex(){
	vec3 anchor=MODEL_MATRIX[3].xyz;
	float d=distance(anchor,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	int organ=int(floor(UV2.y));
	float packed_base=fract(UV2.y)*512.;
	vec2 root=vec2(fract(packed_base),floor(packed_base)/512.)*2.-1.;
	bool flowers=organ==3;
	bool grain=species==2;
	bool fallen=species==3;
	float mat_phase=sin(dot(anchor.xz,vec2(49.178,88.34)));
	float seed=fract(dot(root,vec2(11.371,7.763))+mat_phase*.415);
	float remaining=1.-smoothstep(fade_at*.77,fade_at,d);
	// A whole blossom, including its peduncle and calyx, opens or is absent.
	// Fallen leaves are dry even where spring grass remains green.
	if(flowers){remaining*=step(seed,(species==1?.46:.235)*(1.-.79*dry_season));}
	if(organ==2){remaining*=step(seed,.531+.325*dry_season);}
	// Only shadow maps fade before Canopy switches the entire patch.
	// Keep the sun's existing curve. Perspective lanterns keep full detail
	// longer, then also taper from each root. Neither view of the lake fades.
	if(IN_SHADOW_PASS){
		float shadow_start=close_at*(PROJECTION_MATRIX[3][3]>.5?.67:.82);
		remaining*=1.-smoothstep(shadow_start,close_at,d);
	}
	float stretch=grain?1.:(fallen?1.067:1.291+.242*mat_phase);
	float twist=(seed-.5)*(grain?2.141:.71);
	vec2 spin=vec2(cos(twist),sin(twist));
	mat2 turn=mat2(spin,vec2(-spin.y,spin.x));
	vec2 foot=root*stretch;
	// Keep a row identifiable from above but break up the repeated
	// 9-stalk silhouette. All vertices including the ear share this root.
	float band93=.0;
	if(grain){
		band93=sin(dot(anchor.xz,vec2(.701,.379))+1.74*root.x);
		foot.y+=(seed-.5)*.143+.105*band93;
		foot.x+=.049*(seed-.5);
	}
	// Plants under a revealed foundation must not emerge through the
	// floorboards. Use the same quarter-metre silhouette as the footing AO.
	if(estates91 && remaining>0.){
		vec2 site91=anchor.xz+MODEL_MATRIX[0].xz*foot.x+MODEL_MATRIX[2].xz*foot.y;
		float shelter91=textureLod(bases91,(site91-region.xy)/region.zw,0.).r;
		remaining*=1.-smoothstep(.513,.717,shelter91);
	}
	// Preserve the rotated NORMAL even for a collapsed blade. Shadow
	// normal bias can still use it after the custom vertex stage.
	NORMAL.xz=turn*NORMAL.xz;
	// All corners share the packed root and organ. At zero the original
	// shoot and height terms vanish, even on a partially visible patch.
	if(remaining==0.){
		VERTEX=vec3(foot.x,0.,foot.y);
		normal_world=vec3(0.,1.,0.);
		wetness=0.;
		sun_tip=0.;
	}else{
		float detail=1.-smoothstep(.46*close_at,close_at,d);
		// Restore the corresponding point of the coarse triangle before a
		// MultiMesh switches. Each plant bends from its own packed xz root.
		VERTEX+=vec3(UV,UV2.x)*(1.-detail);
		float vigor=.842+.184*mat_phase+.236*seed;
		vec2 shoot=turn*(VERTEX.xz-root);
		// Fade in place. A row of nine stems must not slide towards its centre.
		VERTEX.xz=foot+shoot*remaining*(grain?1.041+.207*vigor:stretch*(.814+.395*seed));
		VERTEX.y*=remaining*(fallen?1.:(grain?.844+.291*seed+.121*band93:vigor));
		float height=VERTEX.y;
		float scale_y=length(MODEL_MATRIX[1].xyz);
		// A millet head samples the terrain at its own stem, not at the
		// patch centre or its overhanging tip. Litter hugs the full triangle.
		if(use_soil && scale_y>.01 && remaining>.0){
			vec2 base=fallen?VERTEX.xz:foot;
			vec2 ground=anchor.xz+MODEL_MATRIX[0].xz*base.x+MODEL_MATRIX[2].xz*base.y;
			float level=clamp(floor_at(ground)-anchor.y,-1.23,1.23);
			VERTEX.y+=(level+(fallen?-.0015:-.007))/scale_y;
		}
		float tip=clamp(height*(grain?1.927:4.832),0.,1.);
		float tilt=0.;
		if(!fallen){
			float phase=dot(anchor.xz,vec2(-.711,-.321));
			// The battle supplies a non-negative simulation clock, including pause.
			// A negative clock opts into engine time. This vertex TIME dependency
			// also tells Godot to refresh cached spot shadows for moving grass.
			float t=(air_time<0.?TIME:air_time)*1.52+wind*.81;
			float wave=sin(phase+t)*.62+sin(phase*2.7+t*2.)*.19+sin(phase*.45+t*.55)*.34;
			// A broad pressure wave crosses the meadow. The slower ears lean
			// under their own weight while low blades flutter on top of the wave.
			// The far motion remains affine to keep the two meshes in register.
			float flutter=sin(t*(grain?1.481:2.17)+6.283*seed+phase);
			float pressure=wind*.266+wave*(.067+wind*.274)+(.023+.026*wind)*flutter;
			float flex=(.695+.704*seed)*(grain?.741:1.);
			tilt=pressure*flex*(1.-detail*.51*(1.-tip));
		}
		// Normalise the leaning axis: a change in wind cannot stretch a stalk.
		float upright=inversesqrt(1.+tilt*tilt);
		float lean=tilt*upright;
		vec2 stream=vec2(.941,.338);
		vec2 bend=height*lean*stream;
		VERTEX.x+=dot(MODEL_MATRIX[0].xz,bend)/max(.01,scale_y);
		VERTEX.z+=dot(MODEL_MATRIX[2].xz,bend)/max(.01,scale_y);
		VERTEX.y+=height*(upright-1.);
		vec3 local_normal=NORMAL;
		local_normal.xz=turn*local_normal.xz;
		vec3 leaf_normal=MODEL_NORMAL_MATRIX*local_normal;
		float along=dot(leaf_normal.xz,stream);
		leaf_normal.xz+=stream*(along*(upright-1.)+leaf_normal.y*lean);
		leaf_normal.y=leaf_normal.y*upright-along*lean;
		normal_world=normalize(leaf_normal);
		float patch=dot(anchor.xz,vec2(.661,-.982));
		float warm=.5+.5*sin(patch*.91+seed*.962);
		wetness=rain*(.798+.201*warm);
		sun_tip=fallen?.44:.253+.747*tip;
		float lightness=.963+.153*mat_phase+.256*seed;
		vec3 hue=mix(vec3(.79,.928,1.086),vec3(1.113,1.047,.868),warm);
		float luma=dot(COLOR.rgb,vec3(.226,.639,.135));
		if(grain){
			float ripe93=clamp(.487+.329*band93+.247*warm-.382*seed,0.,1.);
			vec3 tint93=organ==4?mix(vec3(1.113,1.233,.883),vec3(1.685,1.396,1.039),ripe93)
					:mix(vec3(.768,.996,1.105),vec3(1.294,1.233,.943),ripe93);
			hue*=mix(vec3(.674,.811,.953),tint93,smoothstep(.0,.636,tip));
		}else if(organ==0 || organ==5 || organ==7){
			if(dry_season!=0.){
				float straw=dry_season*(.264+.316*warm+.386*tip);
				vec3 dry=mix(vec3(.867,1.02,.636),vec3(1.453,1.073,.614),.516*tip+.484*seed);
				COLOR.rgb=mix(COLOR.rgb,luma*dry,straw);
			}
		}else if(organ==1 || organ==2){
			// Warm straw is patchy; the same dry stalk does not recur as a
			// bright marker at the same position within every tuft.
			float green=(1.-dry_season)*smoothstep(.18,.816,seed);
			COLOR.rgb=mix(COLOR.rgb,luma*vec3(.728,1.023,.453),green);
		}else if(fallen){
			hue*=mix(vec3(.781,.816,.792),vec3(1.157,1.048,.813),seed);
		}
		COLOR.rgb*=hue*lightness;
	}
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	// Alpha measures width across the folded blade, never opacity.
	float width=fwidth(COLOR.a);
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float known=fog_map?texture(sight,(spot.xz-region.xy)/region.zw).r:1.;
	vec3 tint=COLOR.rgb*surface_daylight(spot)*known*(1.-wetness*.207);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal_world);
	// Stop drawing a bright vein once the blade narrows to a few pixels.
	float rib=abs(COLOR.a-.5);
	float detail=1.-smoothstep(.076,.418,width);
	float midline=1.-smoothstep(.0,.054+.294*width,rib);
	float edge=smoothstep(.361,.5,rib);
	float pale=smoothstep(-.012,.058,COLOR.r-COLOR.g);
	float dew=detail*wetness*sun_tip;
	tint*=mix(vec3(.712,.792,.864),vec3(.989,1.007,1.024),sun_tip);
	tint*=1.-.093*pale*sun_tip;
	ALBEDO=tint*(1.+detail*sun_tip*(.219*midline+.061*edge));
	AO=.556+.444*sun_tip;
	AO_LIGHT_AFFECT=.226;
	ROUGHNESS=mix(1.,.891-.109*detail*sun_tip-.088*wetness-.087*dew+.065*pale,known);
	SPECULAR=known*(.158+.066*detail*sun_tip+.117*dew-.044*pale);
	RECEIVE_SUN(spot);
	BACKLIGHT=mix(vec3(.221,.32,.104),vec3(.242,.191,.082),pale)*sun_tip*(1.-.276*detail*midline);
}
