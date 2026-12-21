shader_type spatial;
render_mode cull_disabled;

// Linear hues per instance. Type 0 is a normal shot, type 1 a stone,
// type 2 a heated shot and type 3 a luminous magical point.
varying flat vec4 info;
varying flat vec3 tint;
varying vec3 local;
void vertex(){
	info = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	local = VERTEX;
}
void fragment(){
	float grain = sin(local.x*8.4+local.z*2.6)*sin(local.y*10.+local.z*5.7);
	float rim = pow(1.-max(0.,dot(normalize(NORMAL),normalize(VIEW))),2.);
	if (info.x < .5){
		float crest=smoothstep(-.78,.82,local.z);
		ALBEDO=mix(vec3(.09,.04,.012),tint,crest);
		EMISSION=tint * crest * .56;
		ROUGHNESS=.64;
	} else if(info.x<1.5){
		ALBEDO=vec3(.165,.13,.088) * (1.+.28*grain);
		EMISSION=vec3(.04,.03,.018)*rim;
		ROUGHNESS=.88;
	} else {
		float pulse = .84+.16*sin(TIME*12.+info.y+grain*1.8);
		vec3 hue=mix(tint,vec3(1.,.9,.59),max(.0,.41-.44*rim+.16*grain));
		ALBEDO = hue*.47;
		EMISSION = hue*pulse*(2.3-rim*.69);
		ROUGHNESS=.51;
	}
}
