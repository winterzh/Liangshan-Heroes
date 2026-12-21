shader_type fog;

uniform sampler2D terrain : filter_linear, repeat_disable;
uniform sampler2D eddy : filter_linear_mipmap, repeat_enable;
// Wind travel in metres, slow curl phase, strength, low solar angle.
uniform vec4 flow;

void fog() {
	// Feather the six faces, including the edge where the water meets land.
	vec2 radial=UVW.xz*2.-1.;
	float edge=1.-smoothstep(.178,1.,dot(radial,radial));
	edge*=smoothstep(0.,.127,UVW.y)*(1.-smoothstep(.753,1.,UVW.y));
	vec2 uv=(WORLD_POSITION.xz+.5)/vec2(textureSize(terrain,0));
	float floor_y=max(0.,textureLod(terrain,uv,0.).r);
	float h=WORLD_POSITION.y-floor_y;
	float woods=smoothstep(.38,3.04,floor_y);
	float peak=flow.z*edge*smoothstep(-.35,.12,h)*mix(.0137,.0089,woods);
	DENSITY=0.;
	// Godot 4.6 ignores densities <= .001. Skip both wind samples at the
	// margins and beneath the hillside if even the peak cannot contribute.
	if(peak>.001){
		// Stretch the eddies along the wind, shear them slightly with height.
		vec2 p=WORLD_POSITION.xz-vec2(1.,.23)*flow.x;
		vec3 roll=textureLod(eddy,p*vec2(.021,.041)+vec2(.42,.13),1.65).rgb;
		vec2 tuft=p*vec2(.051,.082)+(roll.gb-.5)*.124;
		tuft+=vec2(.022,-.014)*WORLD_POSITION.y+vec2(.23,1.)*flow.y;
		float tendril=textureLod(eddy,tuft,2.).b;
		float mass=smoothstep(.217,.827,.62*roll.r+.38*tendril);
		// Air above water stays shallow. On the bank moisture lingers higher
		// between trunks so actual canopy shadows shape the shafts.
		float lift=.17+.42*roll.g+.22*flow.w;
		float column=exp2(-max(0.,h-lift)*mix(1.58,.531,woods));
		DENSITY=peak*column*(.23+.77*mass);
	}
	ALBEDO=vec3(.872,.883,.924);
}
