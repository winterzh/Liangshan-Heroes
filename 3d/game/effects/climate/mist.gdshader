shader_type fog;
uniform sampler2D eddy : filter_linear_mipmap, repeat_enable;
uniform vec4 air;

void fog() {
	vec2 p=WORLD_POSITION.xz-vec2(1.58,.38)*air.x;
	vec3 drift=textureLod(eddy,p*vec2(.026,.058),1.4).rgb;
	vec2 curl=p*.073+drift.rg*.27+WORLD_POSITION.y*vec2(.14,.08);
	float mass=.65*drift.b+.35*textureLod(eddy,curl,1.).r;
	vec3 cell=UVW*2.-1.;
	float edge=1.-smoothstep(.17,1.,dot(cell,cell));
	DENSITY=air.z*edge*smoothstep(.31,.71,mass)*.048;
	ALBEDO=vec3(.61,.77,.82);
}
