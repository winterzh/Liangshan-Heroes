shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
#include "res://chronicle/terrain/landmark.gdshaderinc"

uniform sampler2D sight:filter_linear,repeat_disable,hint_default_white;
uniform sampler2D soil:filter_nearest,repeat_disable;
uniform vec2 extent;
uniform int species;
uniform float fade_at;
uniform float dry_season=0.;
uniform float wind;
uniform float rain;
uniform float air_time;
uniform vec3 focus;
varying vec3 spot;
varying vec3 world_normal;
varying float crown;
varying float moisture;

// Reconstruct the same two triangles per metre as Landform.sample. In
// particular even separate leaves at the ends of a clump rest on the bank.
float floor_at(vec2 p){
	ivec2 last=textureSize(soil,0)-ivec2(1);
	vec2 q=clamp(p,vec2(0.),vec2(last));
	ivec2 base=min(ivec2(q),last-ivec2(1));
	vec2 f=q-vec2(base);
	bool flip=f.x+f.y>1.;
	vec2 w=flip?1.-f:f;
	float a=texelFetch(soil,base+ivec2(flip?1:0),0).r;
	float b=texelFetch(soil,base+ivec2(flip?0:1,flip?1:0),0).r;
	float c=texelFetch(soil,base+ivec2(flip?1:0,flip?0:1),0).r;
	return a+(b-a)*w.x+(c-a)*w.y;
}

void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float d=length(root-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float age=INSTANCE_CUSTOM.x;
	float sheltered=INSTANCE_CUSTOM.y;
	vec2 variation=fract(vec2(dot(root.xz,vec2(12.335,-5.617)),dot(root.xz,vec2(8.023,11.027))));
	float seed=variation.x;
	float fleck=variation.y;
	bool grass=species==2;
	bool mat_leaf=species==4;
	bool blossom=UV.y>3.8 && (grass || mat_leaf);
	float remaining=1.-smoothstep(fade_at*.786,fade_at,d);
	// In both meshes the entire flowering shoot, from its foot to the
	// petals or seed head, shares the 4..5 band. Unopened shoots collapse
	// to one point and skip all three terrain samples, including shadows.
	if(blossom){
		float mature=grass?.147+.315*age:.26+.193*age;
		remaining*=step(seed,mature*(1.-.39*sheltered));
	}
	// Every triangle in a flowering shoot shares its visibility band.
	// At exact zero the old product collapses all corners to the same
	// origin. Preserve that position and the input NORMAL for shadow bias.
	if(remaining==0.){
		VERTEX=vec3(0.);
		spot=root;
		world_normal=vec3(.0,1.,.0);
		crown=.0;
		moisture=.0;
	}else{
		// Near vertices converge to their matching far triangles before the
		// shared canopy controller changes the mesh. UV2 stores the xz delta.
		float close=1.-smoothstep(4.7,9.1,d);
		VERTEX+=vec3((UV2.x-.5)*.25,(COLOR.a-.5)*.125,(UV2.y-.5)*.25)*(1.-close);
		VERTEX*=remaining;
		float h=max(0.,VERTEX.y);
		bool fallen=species==3 || species==5;
		float k=length(MODEL_MATRIX[1].xyz);
		vec3 stem=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec2 slope=(INSTANCE_CUSTOM.zw-.5)/.333;
		float upper=species==0?.231:(species==1?.608:1.);
		// Plot previews move roots below the ground at 1/10000 scale. Do not
		// project these hidden plants back onto the visible terrain.
		if(k>.01 && remaining>.0){
			// Above the collar the existing branch interpolation has reached
			// exactly 1. Only a vertex still influenced by the terrain needs
			// the three texelFetch calls. Recalculate after morphing and fading.
			float branch_weight=species<2?smoothstep(.0,.062,h):.0;
			float branch_delta=species<2?dot(slope,stem.xz-root.xz)*upper:.0;
			float floor_delta=branch_delta;
			if(branch_weight!=1.){
				floor_delta=floor_at(stem.xz)-root.y;
				if(species<2){floor_delta=mix(floor_delta,branch_delta,branch_weight);}
			}
			float contact=fallen?-.0015:-.009;
			VERTEX.y+=(clamp(floor_delta,-1.41,1.41)+contact)/k;
		}
		float height=species==0?.724:(species==1?.442:(species==2?.328:.205));
		crown=fallen?.32:smoothstep(.0,height*.73,h);
		vec2 breeze=vec2(0.);
		if(!fallen && h>0.){
			// A passing pressure wave moves entire stems first and then their tips.
			// Do not bend branches per UV, since every leaf has a different UV root.
			float time=air_time*1.52+wind*.81;
			float phase=dot(root.xz,vec2(-.711,-.321));
			float wave=sin(phase+time)*.62+sin(phase*2.7+time*2.)*.19+sin(phase*.45+time*.55)*.34;
			float pressure=wind*.256+wave*(.058+wind*.266)+.028*sin(time*2.17+6.28*seed+phase);
			float flexibility=species==0?.43:(species==1?.68:1.);
			flexibility*=.682+.696*seed;
			float swing=h*k*flexibility*pressure*(.46+.54*crown)*(1.-sheltered*.41);
			breeze=vec2(.941,.338)*swing;
			if(grass || mat_leaf){
				// Taller growth bends into the lee while short leaves fan down the bank.
				vec2 lean=-slope*.217+vec2(.149,.084)+(.446*variation-.223);
				breeze+=lean*h*k*(.28+.72*crown);
			}
			vec2 axis_x=MODEL_MATRIX[0].xz;
			vec2 axis_z=MODEL_MATRIX[2].xz;
			VERTEX.x+=dot(axis_x,breeze)/max(.001,dot(axis_x,axis_x));
			VERTEX.z+=dot(axis_z,breeze)/max(.001,dot(axis_z,axis_z));
			VERTEX.y-=abs(swing)*.25;
		}
		spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 up=MODEL_NORMAL_MATRIX*NORMAL;
		up.xz-=slope*up.y*upper;
		world_normal=normalize(up-vec3(breeze.x,0.,breeze.y)*1.87);
		vec3 hue=mix(vec3(.742,.917,1.07),vec3(1.286,1.094,.726),.74*age+.26*seed);
		vec3 shade=mix(vec3(1.),vec3(.841,.93,1.034),sheltered);
		moisture=rain*(.71+.255*fleck)+.043*sheltered;
		if(grass){
			// Keep the artist's lamina and rib values. Fresh blades share a
			// cool wet base, with warmer chlorophyll at their exposed endpoints.
			float tone=dot(COLOR.rgb,vec3(.226,.639,.135));
			float straw=smoothstep(.538,.883,age*.69+fleck*.31)*(1.-.66*sheltered);
			vec3 sage=mix(vec3(.481,.86,.664),vec3(.784,1.079,.431),.441*age+.378*crown+.181*seed);
			COLOR.rgb=mix(sage*tone,COLOR.rgb,blossom?.61:.204+.62*straw);
			hue=mix(vec3(.826,.951,1.071),vec3(1.04,1.037,.906),.734*age+.266*seed);
		}else if(species==3){
			// Newly shed leaves are sienna. Partly decomposed patches cool and
			// darken; retain the original grain of stones and branch fragments.
			float decay=(1.-age)*(.622+.327*sheltered);
			if(UV.y<1.5){hue=mix(hue,vec3(.541,.892,1.214),decay);}
		}
		// 黄泥冈的迎风坡和连环马的枯草滩。贴地部分和林荫仍保留草青，
		// 刀形草尖先泛灰黄，木质枝条与碎石保留原色。湖畔不启用此项。
		if(dry_season>0. && !fallen && (UV.y<1.5 || blossom)){
			float bleach=dry_season*(.39+.37*age+.24*fleck)*(1.-.43*sheltered);
			float dry_luma=dot(COLOR.rgb,vec3(.226,.639,.135));
			vec3 awn=mix(vec3(.87,1.01,.61),vec3(1.42,1.08,.62),.21+.56*crown+.23*seed);
			COLOR.rgb=mix(COLOR.rgb,dry_luma*awn,bleach*(grass?1.:.69));
		}
		COLOR.rgb*=hue*shade*(.826+.339*fleck)*(.792+.228*crown);
	}
}

#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	float visible=texture(sight,spot.xz/extent).r;
	vec3 tint=COLOR.rgb*surface_daylight(spot)*visible*(1.-moisture*.148);
	// The dry branches and stones live beyond the leaf UV range. The
	// paired oblique veins fade before undersampling at command height.
	float leaf=1.-step(1.5,UV.y);
	float green=(species==3 || species==5)?0.:leaf;
	float x=abs(UV.x-.5);
	float u=fwidth(UV.x);
	float detail=leaf*(1.-smoothstep(.096,.38,u));
	float shaft=(1.-smoothstep(.007,.042+u*.37,x))*detail;
	float along=UV.y*6.4-x*(2.4+UV.y*.64)+x*x*1.61;
	float veins=abs(fract(along)-.5);
	float micro=1.-smoothstep(.093,.51,fwidth(along));
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float branch=(1.-smoothstep(.018,.087,veins))*micro*detail*(1.-x*1.6);
	float edge=smoothstep(.368,.489,x)*detail;
	float gloss=(.229*shaft+.141*branch+.085*edge)*(species==2?.63:1.);
	vec3 n=normalize(world_normal);
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	ALBEDO=tint*(1.+gloss*vec3(1.13,1.06,.76));
	AO=mix(.702,1.,crown);
	ROUGHNESS=mix(1.,clamp(.884-.179*green-.092*gloss-.218*moisture,.39,.96),visible);
	SPECULAR=visible*(.196+.101*green+.167*moisture)*(species==2?.782:1.);
	RECEIVE_SUN(spot);
	// The forward light pass already multiplies transmitted light by albedo.
	BACKLIGHT=vec3(.314,.389,.153)*green*(.253+.747*crown)*(1.-gloss);
}
