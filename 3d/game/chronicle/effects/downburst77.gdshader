shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
#include "res://chronicle/effects/cinders.gdshaderinc"

// Shared by the streaks, the annular wavefront, and low volumes of spray.
// All phases come from the source effect, including the moving grain.
varying flat vec2 state;
varying vec3 local;
void vertex() {
	state=INSTANCE_CUSTOM.xy;
	local=VERTEX;
}
void fragment() {
	float facing=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float opacity=COLOR.a;
	vec3 ink=COLOR.rgb;
	if(state.x<.5) {
		// A dark spine remains legible over pale soil. One side of the bead
		// catches the sky as it turns across a dark stand of trees.
		float rim=1.-smoothstep(.09,.41,facing);
		float head=smoothstep(.79,.96,UV.x);
		float glint=smoothstep(.26,.93,abs(NORMAL.x));
		ink=mix(ink*.39,ink+vec3(.39,.53,.64),(.16+.47*glint)*rim+head*.34);
		opacity*=smoothstep(.0,.39,UV.x)*(1.-smoothstep(.93,1.,UV.x));
	} else if(state.x<1.5) {
		float shine=.5+.5*sin(local.x*5.4+local.z*2.7+state.y);
		float crest=smoothstep(.876,.962,length(local.xz));
		ink*=.29+(.71+.53*shine)*crest;
		opacity*=(.40+.56*shine)*(.71+.29*facing);
	} else if(state.x<2.5) {
		// Illuminated airborne droplets have a small reflected highlight.
		ink*=.73+1.53*(1.-facing);
		opacity*=.46+.49*facing;
	} else {
		// Object-space density stays attached to the rolling ellipsoid.
		vec2 p=vec2(local.x-.59*local.z,local.y+.64*local.z)*3.2;
		float grain=sparks(p+state.y*vec2(.86,-.27));
		float density=smoothstep(.08,.89,grain+.29*facing);
		ink*=.77+.52*grain+.34*local.y;
		opacity*=density*facing*facing;
	}
	ALBEDO=ink;
	ALPHA=clamp(opacity,0.,1.);
}
