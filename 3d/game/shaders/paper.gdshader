shader_type canvas_item;
float hash(vec2 p) {
	vec3 a = fract(vec3(p.xyx)*0.1031);
	a += dot(a, a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	// Each noise term is at most 1, so the furthest paper edge is
	// .423 + .084 * (1.64 - .66) = .50532. Keep a rounding margin.
	if (UV.x >= .506) { discard; }
	vec2 p=UV;
	float fleck=hash(FRAGCOORD.xy)-.5;
	float ink=noise(p*vec2(16.,5.))+.46*noise(p*vec2(30.,32.))+.18*noise(p*vec2(90.,70.));
	float opacity=(1.-smoothstep(.126,.423,p.x-.084*(ink-.66)));
	vec3 fiber=vec3(.96,.934,.854)*(1.+.046*fleck+.042*(ink-.6));
	COLOR=vec4(fiber,opacity*.976);
}
