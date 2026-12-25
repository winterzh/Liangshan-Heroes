shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/near_lens80.gdshaderinc"

uniform sampler2D sight:filter_linear,repeat_disable,hint_default_white;
uniform vec2 chart_extent=vec2(128.);
uniform vec2 market_air90=vec2(.0);
varying vec3 point_m;
varying vec2 radial;
varying flat float salt;
void vertex(){
	point_m=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	// Three real menisci from tasting90.py. Subdivision and LOD can
	// share one local coordinate system without seams at the rim.
	vec2 centre=vec2(.305,.058);
	salt=2.;
	if(VERTEX.x<.19){centre=vec2(.078,.067);salt=1.;}
	if(VERTEX.x<-.034){centre=vec2(-.148,.058);salt=0.;}
	radial=(VERTEX.xz-centre)/(.08339-.00134*salt);
}
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float vis=texture(sight,point_m.xz/chart_extent).r;
	float r=length(radial);
	float detail=1.-smoothstep(.063,.33,fwidth(r));
	float t=market_air90.x*4.6+salt*1.121;
	vec2 sway=cos(radial.yx*6.04+vec2(1.17,-1.43)*t);
	float rim=smoothstep(.887,1.,r);
	vec2 slope=radial*rim*rim*.497+sway*min(.047,.011+.019*market_air90.y)*(1.-rim);
	mat3 frame=mat3(VIEW_MATRIX*MODEL_MATRIX);
	vec3 n=normalize(frame*vec3(-slope.x,1.,-slope.y));
	vec3 eye=normalize(transpose(frame)*VIEW);
	// Estimate the path through the wine to the sloping celadon wall.
	// A short path shows the bowl's glaze. The deep centre is darker.
	vec3 ray=refract(-eye,vec3(0.,1.,0.),.75);
	vec2 aim=radial+ray.xz*(.272-.24*r*r);
	float wall=clamp(dot(aim,aim),0.,1.);
	float depth=(.087+.648*(1.-wall))/max(.56,abs(ray.y));
	vec3 transmission=exp(-depth*vec3(.884,2.907,6.853));
	vec3 pigment=vec3(.144,.048,.011)+COLOR.rgb*.263;
	vec3 azure=vec3(.378,.411,.312);
	vec3 hue=pigment*(1.-transmission)+transmission*azure;
	float edge=smoothstep(.876,1.,r);
	hue*=1.-.618*edge;
	vec3 reflected=reflect(-eye,normalize(vec3(-slope.x,1.,-slope.y)));
	// Eaves shade the far side. The opening on the street catches sky.
	float source=smoothstep(-.71,.14,reflected.z+.17*reflected.y);
	float sheen=pow(1.-clamp(dot(VIEW,n),.0,1.),4.);
	hue+=vec3(.13,.157,.179)*(.09+.73*sheen)*source;
	ALBEDO=hue*surface_daylight(point_m)*vis;
	NORMAL=n;
	ROUGHNESS=mix(.312,.127,detail);
	SPECULAR=.276;
	RECEIVE_SUN(point_m);
}
