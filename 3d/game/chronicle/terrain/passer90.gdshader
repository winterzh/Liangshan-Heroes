shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled,diffuse_burley;
#include "res://shaders/near_lens80.gdshaderinc"
uniform sampler2D sight:filter_linear,repeat_disable,hint_default_white;
uniform vec2 chart_extent=vec2(128.);
uniform float wet=0.;
instance uniform vec3 brood=vec3(1.);
varying vec3 point_m;
varying flat int plume_idx;
void vertex(){
	point_m=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	plume_idx=int(floor(UV.x*.5));
}
#include "res://shaders/sunlight79.gdshaderinc"
float code(vec2 cell){
	vec3 q=fract(vec3(cell.xyx)*vec3(.1163,.1099,.1231));
	q+=dot(q,q.zyx+19.57);
	return fract(q.z*(q.x+q.y));
}
// Staggered lanes of contour feathers. Pigment and barb lines share one
// surface chart, without sample-to-sample hash noise in a distant view.
float mantle(vec2 uv, float rows){
	float angle=uv.x*6.28318531;
	vec2 q=vec2(uv.x*31.+.48*sin(angle*3.+uv.y*8.3),uv.y*rows+.16*sin(angle*9.+uv.y*6.));
	float da=max(fwidth(q.x),fwidth(q.y));
	float keep=1.-smoothstep(.376,1.34,da);
	float fine=1.-smoothstep(.06,.32,da);
	q.x+=.57*floor(q.y);
	vec2 idx=floor(q);
	vec2 point=fract(q);
	float seed=code(idx);
	float side=abs(2.*point.x-1.);
	float shaft=1.-smoothstep(.0,.29,side);
	float tip=point.y-.28*side*side+.078*(seed-.5);
	float lane=1.-smoothstep(.218,.43,abs(point.y-.47));
	float edge=(1.-smoothstep(.0,.14,abs(tip-.052)))*lane;
	float fluff=cos((21.+13.*seed)*point.y-(5.+7.*seed)*side+6.*seed)*lane;
	float v=.187*(seed-.5)+.037*shaft-.158*edge;
	return 1.+v*keep*lane+.047*fluff*fine;
}
void fragment(){
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	float vis=texture(sight,point_m.xz/chart_extent).r;
	if(vis<.53||lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	vec3 hue=COLOR.rgb;
	float k=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float velour=.127*k*k;
	float r=.762;
	float s=.156;
	if(plume_idx==0||plume_idx==8){
		vec2 uv=vec2((fract(UV.x)-.16)/.68,UV.y);
		float cap=plume_idx==8?1.:0.;
		float tier=mix(12.,14.,cap);
		float flow=mantle(uv,tier);
		hue*=vec3(flow*(1.04+.024*cap));
		hue+=vec3(.013,.009,.006)*k;
		r=.86;
	}else if(plume_idx==1){
		vec2 vane=vec2((fract(UV.x)-.16)/.68,UV.y);
		// A barb changes direction at the shaft. Fade its frequency when
		// the whole pinion covers just a few pixels in a tactical view.
		float x=cos(6.28318531*vane.x);
		float micro=1.-smoothstep(.009,.033,fwidth(vane.y));
		float fleck=cos(187.7*vane.y-14.16*abs(x))*.104*micro;
		float shaft=1.-smoothstep(.019,.16+fwidth(x)*.24,abs(x));
		hue*=vec3(1.+fleck+.14*micro*shaft+velour);
		r=.784+.034*fleck;
		s=.19;
	}else if(plume_idx==5){
		r=.27;
		s=.483;
	}else if(plume_idx==6||plume_idx==7){
		r=.531;
		s=.349;
	}
	if(plume_idx<5||plume_idx==8){
		hue*=brood*(1.+velour-.161*wet);
		hue+=vec3(.013,.009,.005)*k*k;
		r-=.092*wet;
		BACKLIGHT=hue*.057;
	}
	ALBEDO=hue*vis*surface_daylight(point_m);
	ROUGHNESS=r;
	SPECULAR=s;
	RECEIVE_SUN(point_m);
}
