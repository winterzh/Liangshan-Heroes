#include "res://chronicle/effects/ground.gdshaderinc"

uniform bool waterline=false;
uniform vec4 dais=vec4(0.);
uniform vec3 radii=vec3(0.);
uniform vec4 bridge=vec4(0.);
uniform vec4 jetty=vec4(0.);
uniform vec2 deck_y=vec2(0.);

float floor_at(vec2 p,bool vessel) {
	float h=ground(p);
	// The campaign ground may be below zero. Only vessels, the defense lake
	// and wind exercise use the visible water plane instead of the lake bed.
	if(waterline || vessel) h=max(.025,h);
	if(dais.z>0.) {
		float d=distance(p,dais.xy);
		if(d<=radii.z) return dais.z-dais.w*(float(d>radii.x)+float(d>radii.y));
		if(all(greaterThanEqual(p,bridge.xy)) && all(lessThanEqual(p,bridge.zw))) return deck_y.x;
		if(all(greaterThanEqual(p,jetty.xy)) && all(lessThanEqual(p,jetty.zw))) return deck_y.y;
	}
	return h;
}
