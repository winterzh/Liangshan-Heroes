shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
#include "res://shaders/brocade79.gdshaderinc"
#include "res://shaders/near_lens80.gdshaderinc"
instance uniform float ship91=0.;
uniform float air_time=0.;
uniform float rain=0.;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float wind=.0;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 chart_extent=vec2(120.);
uniform vec3 dye : source_color = vec3(.8,.2,.1);
varying vec3 wp;
varying vec2 sewn_uv;
varying vec3 cloth_right;
void vertex(){
	vec3 anchor=MODEL_MATRIX[3].xyz;
	// Cut standard and pennant together. An attached sail uses a different
	// host; boats on the water keep the original uncut hull profile.
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5 && ship91<.5);
	// The two gold bars in harbour.Pennant each have their own full UVs.
	// Remap their embroidery to the underlying panel before applying wind.
	// In local coordinates the V origin is at the foot, glTF starts at the top.
	vec2 panel=vec2(UV.x,1.-UV.y);
	// Match the original panel in local space, independent of how the
	// renderer packs vertex colours. Both raised strips have different UVs.
	vec2 rest=vec2(-.47+panel.y*.818-panel.x*.102+.055*sin(8.*panel.x+panel.y*1.38),
		-.101*sin(8.3*panel.x+1.5*panel.y));
	float bar=step(.012,length(VERTEX.yz-rest));
	if(bar>.5) {
		panel=vec2(.331,.438)+panel*vec2(.382,.062);
		float row=-.47+panel.y*.818-panel.x*.102+.055*sin(8.*panel.x+panel.y*1.38);
		panel.y+=.145*step(.058,VERTEX.y-row);
	}
	sewn_uv=vec2(panel.x,1.-panel.y);
	float reach=clamp(panel.x,0.,1.);
	float t=air_time*4.7+wind*.596+dot(anchor.xz,vec2(.12,.34));
	vec2 phase=vec2(reach*8.9-t-sewn_uv.y*.9,17.*reach-1.8*t+sewn_uv.y);
	float w=dot(sin(phase),vec2(.26,.076));
	float gust=.72+.88*wind;
	float lift=reach*4.-t*.77;
	float rise=.084*sin(lift)-.266*(1.-wind)+.26*wind;
	float stretch=.86+.115*wind;
	VERTEX.z+=w*reach*gust+bar*.004;
	VERTEX.y+=reach*rise;
	VERTEX.x*=stretch;
	// Differentiate the original scalloped pennant and the two waves so
	// reflected highlights roll along the actual windward creases.
	float e=clamp((reach-.66)/.34,.0,1.);
	float notch=.22*e*e*(3.-2.*e);
	float notch_u=(.22*6./.34)*e*(1.-e);
	float cut=sin(panel.y*3.14159265);
	float edge=1.-(notch+reach*notch_u)*cut;
	float cross_slope=-notch*reach*3.14159265*cos(panel.y*3.14159265);
	float hang=.055*cos(8.*reach+1.38*panel.y);
	float curve=-.101*cos(8.3*reach+1.5*panel.y);
	vec2 wave=cos(phase)*vec2(.26,.076);
	vec3 u=vec3(1.92*edge*stretch,8.*hang-.102+rise+reach*.336*cos(lift),
		8.3*curve+gust*(w+reach*dot(wave,vec2(8.9,17.))));
	vec3 v=vec3(1.92*cross_slope*stretch,.818+1.38*hang,
		1.5*curve+gust*reach*dot(wave,vec2(.9,-1.)));
	NORMAL=normalize(cross(u,v));
	cloth_right=normalize(mat3(MODELVIEW_MATRIX)*u);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float vis=texture(sight,wp.xz/chart_extent).r;
	float trim=smoothstep(.14,.47,COLOR.g);
	vec2 m=sewn_uv*vec2(1.92,.818);
	vec4 yarn=brocade79(m,fwidth(m),.367,trim,.159+.569*smoothstep(.66,1.,sewn_uv.x));
	vec3 n=normalize(NORMAL);
	vec3 right=normalize(cloth_right-dot(n,cloth_right)*n);
	vec3 down=cross(right,n);
	NORMAL=normalize((FRONT_FACING?n:-n)+right*yarn.x+down*yarn.y);
	float grazing=1.-clamp(dot(VIEW,NORMAL),.0,1.);
	float wet=clamp(rain*(.84+.13*sewn_uv.y+.43*(1.-yarn.z)),.0,1.);
	vec3 c=fibre_colour79(mix(dye,COLOR.rgb,trim),yarn,grazing,wet,trim);
	c*=surface_daylight(wp);
	ALBEDO=c*vis;
	ROUGHNESS=clamp(.835-.17*wet-.148*trim+.16*(1.-yarn.z),.482,.956);
	SPECULAR=vis*(.149+.139*trim+.066*wet);
	RECEIVE_SUN(wp);
	BACKLIGHT=c*vis*(.218-.086*trim-.026*wet);
	EMISSION=c*.054*vis;
}
