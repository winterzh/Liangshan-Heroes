// Local Black Rain follows the original circular cast, with a damp, feathered edge.
// Each entry is a centre in metres, radius and accumulated wetness. A dry battle
// never has to sample another texture, and rain never turns on global weather.
uniform int shower_count85 = 0;
uniform vec4 shower_beds85[4];
uniform float shower_time85 = 0.;

float shower_film85(vec2 world, float edge_jitter85) {
	float wetness85 = 0.;
	for (int i=0; i < shower_count85; i++) {
		vec4 disk = shower_beds85[i];
		vec2 v = (world - disk.xy) / max(.001, disk.z);
		float d = dot(v,v);
		float local = 1. - smoothstep(.57 + edge_jitter85*.13,1.,d);
		wetness85 = max(wetness85,local*disk.w);
	}
	return wetness85;
}
