shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;
#include "res://chronicle/terrain/landmark.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"

// Closed, local working volume over a steaming basket or kettle spout.
// Integrate from the front wall to the nearest bun, counter, actor or roof.
// In a close orbit the vapour still crosses the rim from the correct side.
uniform sampler2D scene_depth: hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D grain: filter_linear_mipmap, repeat_enable;
uniform sampler2D sight: hint_default_white, filter_linear, repeat_disable;
uniform vec2 extent;
uniform float air_time;
uniform float wind;
uniform float rain;
uniform float dusk90;
varying vec3 side;
varying flat vec3 eye;
varying flat vec2 drift;
varying flat vec4 plume;
varying flat float seed90;
varying flat float bright;
void vertex(){
	side=VERTEX;
	eye=inverse(MODELVIEW_MATRIX)[3].xyz;
	vec3 root=MODEL_MATRIX[3].xyz;
	drift=normalize(vec2(dot(MODEL_MATRIX[0].xz,vec2(.96,.28)),dot(MODEL_MATRIX[2].xz,vec2(.96,.28))));
	float distance90=distance(root,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade=(1.-smoothstep(11.,28.,distance90))*smoothstep(.46,1.32,distance90);
	float seen=smoothstep(.21,.92,textureLod(sight,root.xz/extent,0.).r);
	seed90=dot(root.xz,vec2(2.34,6.51));
	plume=vec4(root,fade*seen);
	bright=sky_sunlight(root);
}
void fragment(){
	vec3 ray=side-eye;
	vec3 pos90=mix(vec3(-1.),vec3(1.),greaterThanEqual(ray,vec3(0.)));
	vec3 entry=(-.5-pos90*eye)/max(abs(ray),vec3(.000001));
	float from90=max(0.,max(max(entry.x,entry.y),entry.z));
	float depth90=textureLod(scene_depth,SCREEN_UV,0.).r;
	if(CLIP_SPACE_FAR<-.5)depth90=depth90*2.-1.;
	vec4 view90=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth90,1.);
	float to90=min(1.,-view90.z/(max(view90.w,.00001)*max(.001,-VERTEX.z)));
	float clear90=plume.w*(1.-landmark_coverage(SCREEN_UV,CAMERA_POSITION_WORLD,-VERTEX.z*from90));
	float density=0.;
	if(to90>from90 && clear90>.001){
		// Sample in object space. The two streams leave opposite sides of
		// the lid and coalesce as the warm moisture is carried downwind.
		float width=(to90-from90)/9.;
		vec3 step90=ray*width;
		vec3 p=eye+ray*(from90+.5*width)+vec3(0.,.5,0.);
		float tick90=air_time*.85;
		for(int i=0;i<9;i++){
			float h=clamp(p.y,0.,1.);
			float age=tick90-h*2.21;
			vec2 sweep=vec2(sin(age*3.+seed90),cos(age*2.41-seed90));
			vec2 q=p.xz-drift*(h*h*(.152+.421*wind))-(.035+.077*h)*sweep*h;
			vec2 stream=vec2(q.x+.613*q.y-.15*age,q.y-.53*q.x+.81*h-.247*tick90);
			vec3 flow=textureLod(grain,stream*.68+vec2(.131,.243)*seed90,1.).rgb-.5;
			q+=flow.rg*(.144+.171*h);
			float radius=.076+.188*h;
			vec2 axis=vec2(.126,.048)*(1.-h);
			float braid=min(length(q-axis),length(q+axis*.86));
			float thin=1.-smoothstep(.011,radius+.012,braid);
			float body=1.-smoothstep(.043,.188+.036*h,length(q));
			float billow=.697+.252*sin(age*4.36+seed90+flow.b*6.);
			float curl=(.27*body+thin*billow)*smoothstep(.012,.169,h)*(1.-smoothstep(.428,.979,h));
			density+=curl*max(.17,.662+1.157*flow.b+.777*flow.g);
			p+=step90;
		}
		density*=length(step90)*(1.084+.142*rain);
	}
	ALBEDO=mix(vec3(.886,.849,.732)*(.686+.314*bright),vec3(.479,.334,.203),dusk90);
	ALPHA=(1.-exp(-density))*clear90;
}
