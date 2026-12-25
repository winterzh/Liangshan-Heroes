shader_type spatial;
render_mode cull_disabled,diffuse_burley;
// Only the seven animals in the forward charge use the wind cutout.
// Signed amount hidden. Positive on entry, negative on exit, zero for a full pelt.
#define WIND_PELT
instance uniform float gust_hide : instance_index(7) = 0.;
varying vec3 gallop_position;

float gust_boundary(vec3 p,float hide_amt) {
	// Follow the mesh rather than screen space or a frame-indexed hash.
	// Long curls along the run break up the short, coarse reveal.
	float toward=sign(hide_amt);
	float curl=.56*sin(6.1*p.z+4.1*p.x)+.28*sin(12.6*p.z-9.1*p.y);
	float y=p.y+.065*curl+.052*p.x;
	float comb=.069*sin(y*65.+3.1*p.z+2.36*curl);
	float plume=.133*sin(23.*y+2.3*p.z+1.73*curl)+comb;
	float ridge=.477+.283*toward*p.z+.072*(p.y-.6)+plume+.052*curl;
	float grain=.044*sin(144.*y+4.22*p.z)*cos(23.*p.z+17.*p.x);
	return clamp(ridge+grain,.012,.988)-abs(hide_amt);
}

#include "res://chronicle/fauna/pelt95.gdshaderinc"
