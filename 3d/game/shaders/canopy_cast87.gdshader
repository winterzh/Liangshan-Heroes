shader_type spatial;
render_mode cull_disabled, unshaded;

// Paired crown fades use the original two masks. Outside the fade
// the movement is identical to leaf_surface, including petiole torsion.
// Air and wind come from the same update as the colour pass and lake.
uniform float air_time = 0.;
uniform float wind = 0.;
uniform float softness = .1;
uniform bool seasonal_motion=false;
#include "res://shaders/woodland81.gdshaderinc"
#include "res://shaders/wind87.gdshaderinc"

void vertex(){
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float phase = dot(wp.xz, vec2(-.71,-.32));
	float t=air_time*1.49+wind*.737;
	vec2 motion = crown_wind87(phase,t,VERTEX.y,softness,wind);
#ifdef CROWN80
	if(seasonal_motion){
		// The flutter component depends on the stem, UV, phase and wind.
		// The daylight pigment and exposure only affect the RGB channels.
		float flutter=woodland80(vec3(1.),MODEL_MATRIX[3].xz,UV,softness,vec3(0.),phase*4.69+t*3.67).a;
		motion+=vec2(-.28,.96)*flutter*(.0016+.0061*wind);
	}
#endif
	VERTEX += crown_bend87(motion,mat3(MODEL_MATRIX));
}
