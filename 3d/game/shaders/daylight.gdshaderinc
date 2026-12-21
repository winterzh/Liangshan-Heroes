// Optional per-region sky transmittance. No shared time uniform. The
// roster and menu can therefore display the same material independently.
uniform sampler2D sky_pattern:filter_linear,repeat_disable,hint_default_black;
uniform vec4 sky_mapping=vec4(0.);
// The map is projected on the y=0 intercept along the same solar ray
// for the sky, the lake, the ground and the reflected landscape.
vec2 solar_uv(vec3 spot) {
	return (spot.xz+vec2(42.)-sky_mapping.zw*spot.y)*sky_mapping.xy;
}
float sky_sunlight(vec3 spot) {
	if(sky_mapping.x<=0.){return 1.;}
	return textureLod(sky_pattern,solar_uv(spot),0.).g;
}
vec3 projected_daylight(vec3 spot) {
	if(sky_mapping.x<=0.){return vec3(1.);}
	float a=textureLod(sky_pattern,solar_uv(spot),0.).r;
	// Preserve warm direct light in clearings. Sky fill is cooler under
	// cloud. No contribution to lamps, fire, spells or the mirror texture.
	return mix(vec3(1.022,1.017,1.009),vec3(.488,.622,.785),a);
}
