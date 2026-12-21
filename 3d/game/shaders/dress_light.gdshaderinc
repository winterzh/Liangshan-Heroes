// Local mesh height is in metres, in the same space as the deformed skin.
// Clear a little visual weight from the hem. Keep upper folds and weapon
// edges readable when the helmet is reduced to a few pixels. No extra pass,
// stencil, screen-space outline, light source or team reveal.
varying vec2 dress_view;
uniform float cloak_dusk=0.;

vec2 dress_exposure(float local_height, float distance_m) {
	float field = smoothstep(5.5,32.,distance_m);
	float upper = smoothstep(.19+.52*field,1.64+.149*field,local_height);
	float value = mix(.882-.382*field,1.079+.336*field,upper);
	return vec2(value,field);
}

// The lower folds of undyed linen pick up more of the cool diffuse sky.
// The mask comes from the woven panel's yarn, never skin, team dye or steel.
vec3 flax_scatter(vec2 profile, vec3 yarn) {
	float pale=smoothstep(.178,.405,yarn.g)*smoothstep(.094,.233,yarn.b);
	float weave=pale*profile.y*(1.-.736*smoothstep(.699,1.248,profile.x));
	return vec3(1.)+weave*vec3(.768,1.036,1.218)*(1.+.18*cloak_dusk);
}

vec3 dress_light(vec2 profile, float livery_weight, vec3 tint) {
	float dye = livery_weight * profile.y;
	// Faction cloth keeps its dye on narrow folds despite the sun colour.
	float high=smoothstep(.91,1.27,profile.x);
	// Adapt upper cloth to a cloudy sky and moonlight. The dye remains
	// lit by the scene, including contact shadows and coloured lamps.
	vec3 scale=mix(vec3(profile.x),vec3(1.35,1.435,1.457),dye);
	// Keep dark lacquer and light yarn distinct when their tiny folds
	// land in the same pixel. Preserve the faction hue and near textures.
	float pigment=dot(tint,vec3(.2126,.7152,.0722));
	float separation=mix(0.74,1.385,smoothstep(0.058,0.236,pigment));
	scale*=mix(1.,separation,profile.y*(1.-.6*dye));
	return scale*tint*(1.+cloak_dusk*(.092+.841*high+.21*dye));
}

// Directional cloth sheen catches the upper silhouette, not the sole.
// Godot lights this term, so a shaded hero stays inside the local shadow.
float dress_rim(vec2 profile, float metal, float facing) {
	float edge = 1.-smoothstep(.09,.64,abs(facing));
	return (.028 + (.048+.213*profile.y+.237*cloak_dusk)*edge) * smoothstep(.83,1.09,profile.x)*(1.-.57*metal);
}
