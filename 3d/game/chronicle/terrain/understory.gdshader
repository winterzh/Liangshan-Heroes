shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://chronicle/terrain/landmark.gdshaderinc"
uniform float wind;
uniform float rain;
uniform float air_time;
uniform float fade_at=48.;
uniform vec3 focus;
uniform sampler2D sight:filter_linear,repeat_disable;
uniform vec2 extent=vec2(120.);
varying vec3 world;
varying float variation;
varying float tip;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	if(UV.x>17. && UV.x<18. && UV.y>15.5){
		// All rings from the root to the style carry the same stalk
		// number. One late stand can have a green, a chestnut and a
		// splitting head; retain each shoot's shape in the sun pass.
		float spike90=floor((UV.y-15.75)/12.);
		UV.y-=16.+12.*spike90;
		float phase90=dot(base.xz,vec2(2.426,-3.081));
		float ripe90=.5+.5*sin(phase90+spike90*2.39996);
		float rise90=sin(phase90*.823+spike90*4.768);
		float stand90=.763+.212*rise90-.143*smoothstep(-.81,.96,sin(phase90*1.68));
		vec2 lean90=vec2(.134*sin(phase90*1.67+spike90*2.18),.119*cos(phase90*.851-spike90*3.29));
		float along90=VERTEX.y+.194;
		VERTEX.xz+=along90*lean90;
		VERTEX.y=along90*stand90-.194;
		NORMAL.y=(NORMAL.y-dot(lean90,NORMAL.xz))/stand90;
		NORMAL=normalize(NORMAL);
		if(UV.y>=5.8){
			vec3 aging90=mix(vec3(.783,1.68,1.092),vec3(.853,.778,.888),smoothstep(.02,.58,ripe90));
			COLOR.rgb*=aging90;
			float wool90=smoothstep(.75,.967,ripe90);
			if(UV.y>9.7){
				float release90=smoothstep(10.,11.,UV.y);
				VERTEX+=NORMAL*(release90*wool90*.003);
				COLOR.rgb=mix(COLOR.rgb,vec3(.614,.493,.296),wool90*(.439+.369*release90));
			}
		}else{
			COLOR.rgb*=mix(vec3(.637,.944,.958),vec3(1.146,.887,.962),ripe90);
		}
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float phase=dot(base.xz,vec2(-.711,-.321));
	float t=air_time*1.52+wind*.81;
	float ripple=sin(phase+t)*.62+sin(phase*2.7+t*2.)*.19+sin(phase*.45+t*.55)*.34;
	// The stem and spike in marsh80 share two intersecting rings.
	// A continuous bend along their height keeps those rings seated.
	float h=max(VERTEX.y,0.);
	float softness=min(1.,h*(1.428-.48*min(h,1.)));
	softness*=smoothstep(.0,.181,h);
	float slope=wind*.218+ripple*(.038+wind*.168);
	slope+=.012*sin(phase+dot(world.xz-base.xz,vec2(3.1,-4.1))+t*1.63)*h;
	float d=distance(base,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade=1.-smoothstep(fade_at*.69,fade_at,d);
	vec2 sway=vec2(.939,.327)*slope*softness;
	vec3 bend=vec3(sway.x,-length(sway)*.236,sway.y);
	// Convert metre offsets to instance local space so wind has the same
	// bearing across adjacent MultiMesh patches with random yaw.
	VERTEX+=transpose(mat3(MODEL_MATRIX))*bend/max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
	VERTEX.y=mix(-.096,VERTEX.y,fade);
	variation=sin(dot(base.xz,vec2(344.23,5.91)));
	tip=smoothstep(-.047,.244,VERTEX.y);
}
#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	vec2 span90=fwidth(UV);
	float width=span90.x;
	vec2 pixel90=vec2(length(dFdx(world)),length(dFdy(world)));
	if(in_front_of_landmark(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float known=texture(sight,world.xz/extent).r;
	float gleam=1.+.087*variation;
	float gold=.5+.5*sin(dot(world.xz,vec2(.956,.472)));
	vec3 tint=COLOR.rgb*gleam*mix(vec3(.81,.947,1.09),vec3(.994,1.016,.949),gold);
	tint*=known*(1.-rain*.189);
	tint*=surface_daylight(world);
	// The folded litter and seed heads are more opaque than live sedge.
	// Blade sections from Atelier.vertex use u=17.11..17.89.
	float straw=smoothstep(-.007,.067,COLOR.r-COLOR.g);
	float thin=tip*(1.-.67*straw);
	float closeup=1.-smoothstep(.071,.457,width);
	float side=UV.x-17.5;
	float midrib=(1.-smoothstep(.0,.051+.39*width,abs(side)))*closeup;
	float fibre=(1.-smoothstep(.095,.242,width))*cos(32.22*side+.7*UV.y);
	float edge=smoothstep(.291,.39,abs(side));
	float damp=(1.-smoothstep(.0,.145,world.y))*(1.-rain);
	if(UV.y>=5.8){
		// Chestnut Typha spike, velvet hairs and the slender spent style.
		float fine=1.-smoothstep(.0019,.0061,length(pixel90));
		float seed=cos(116.*UV.y+9.*side)*cos(54.*side-5.*UV.y);
		tint*=vec3(1.051,1.018,.978)*(1.+.134*fine*seed+.162*abs(side));
		midrib=0.;
		thin=.153;
	}else if(UV.y>1.5){
		// Glabrous cylindrical culm. Never paint it as a folded leaf.
		thin*=.341;
		midrib=0.;
		tint*=1.06;
	}else{
		tint*=mix(vec3(.805,.956,1.067),vec3(1.085,1.036,.911),edge*.64);
		tint*=1.+.108*fibre*thin+.061*edge*closeup;
		NORMAL=normalize(NORMAL + TANGENT*(side*.41+.112*fibre)*closeup*thin);
	}
	tint*=1.-.224*damp;
	tint*=mix(vec3(.724,.801,.909),vec3(.943,.976,.998),tip)*(1.+.187*thin*midrib);
	tint*=1.-.131*straw*tip;
	ALBEDO=tint;
	AO=.492+.508*tip;
	AO_LIGHT_AFFECT=.256;
	ROUGHNESS=mix(1.,.858-.185*closeup*thin-.149*rain+.053*straw-.13*damp,known);
	SPECULAR=known*(.163+.115*thin*closeup+.105*rain-.021*straw+.059*damp);
	RECEIVE_SUN(world);
	EMISSION=tint*.006;
	BACKLIGHT=vec3(.229,.326,.119)*(.218+.782*thin)*(1.-.264*midrib);
}
