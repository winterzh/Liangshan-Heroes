shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;
uniform sampler2D bark : filter_linear_mipmap, repeat_enable;
uniform float air_time=0.;
uniform float rain=0.;
uniform float wind=0.;
varying vec3 surface_pos;
varying vec3 face;
varying flat float family;

void vertex() {
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	// Use position, never branch order, for the gust field. Coincident
	// knots, tips and foliage then stay together in the reflection pass.
	float phase=dot(wp.xz,vec2(-.71,-.32));
	float t=air_time*1.49+wind*.737;
	float ripple=sin(phase+t)*.61+sin(phase*2.7+t*2.)*.19+sin(phase*.45+t*.55)*.34;
	float flex=smoothstep(1.41,5.92,VERTEX.y)*.133;
	vec2 drift=vec2(.96,.28)*(wind*.68+ripple*(.12+wind*.47))*flex;
	VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(drift.x,-length(drift)*.21,drift.y);
	family=COLOR.a;
	surface_pos=wp;
}

void fragment() {
	vec3 tint=COLOR.rgb;
	vec3 n=normalize(face);
	float foliage=0.;
	float wet=rain;
	if (family>.75) {
		// Long fibres follow the curved trunk. Low-frequency lichen crosses
		// the grain in all directions and mutes it at the base of the roots.
		vec4 grain=texture(bark,UV);
		vec2 uv=vec2(surface_pos.x-.51*surface_pos.z,surface_pos.y+.47*surface_pos.z);
		vec4 plate=texture(rock,uv*vec2(.946,.684));
		vec4 moss=texture(rock,uv*.297);
		vec4 crevice=texture(rock,UV.yx*vec2(1.,.78)+.23*plate.rg);
		float fissure=1.-smoothstep(.013,.069,abs(crevice.a-.58+.21*(plate.a-.57)));
		float mottling=1.18*(plate.b-.52)+.84*(moss.a-.58);
		float bark_mix=.68*(grain.b-.49)+.31*(grain.a-.58);
		tint*=clamp(1.07+mottling+bark_mix-.39*fissure,.39,1.53);
		float damp=1.-smoothstep(-.07,1.83,surface_pos.y);
		float patches=smoothstep(.684,.87,moss.a+.42*(plate.b-.5)+.1*damp-.17*fissure);
		tint=mix(tint,mix(vec3(.136,.145,.111),vec3(.038,.051,.024),damp),patches*.79);
		vec3 around=cross(vec3(0.,1.,0.),n);
		n=normalize(n+around*(grain.g-.5)*.77+vec3(plate.r-.5,plate.g-.5,plate.r-.5)*1.37);
		wet=max(wet,1.-smoothstep(-.36,-.13,surface_pos.y));
	} else if (family<.25) {
		vec4 strata=texture(rock,surface_pos.xz*.476);
		vec4 vein=texture(rock,vec2(surface_pos.x-.42*surface_pos.z,surface_pos.z+surface_pos.y)*.17);
		tint*=clamp(1.+1.14*(strata.b-.52)+.63*(vein.b-.52),.52,1.52);
		tint=mix(tint,vec3(.05,.071,.032),smoothstep(.58,.91,vein.a+.47*(strata.a-.52))*.67);
		n=normalize(n+vec3(strata.r-.5,0.,strata.g-.5));
		wet=max(wet,1.-smoothstep(.011,.17,surface_pos.y+.41+.067*(strata.a-.5)));
	} else {
		foliage=1.;
		tint*=mix(vec3(.73,.86,.91),vec3(1.1,1.09,.93),smoothstep(1.8,5.67,surface_pos.y));
	}
	NORMAL=mat3(VIEW_MATRIX)*n;
	tint*=projected_daylight(surface_pos)*(1.-wet*mix(.38,.148,foliage));
	ALBEDO=tint;
	EMISSION=tint*.009;
	ROUGHNESS=.89-.11*foliage;
	BACKLIGHT=tint*vec3(.247,.306,.163)*foliage;
}
