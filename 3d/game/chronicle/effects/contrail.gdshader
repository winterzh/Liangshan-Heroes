shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
varying flat vec3 tint;
varying flat vec4 pack;
varying flat float secondary;

void vertex(){
	tint=COLOR.rgb;
	pack=INSTANCE_CUSTOM;
	secondary=step(1.5,UV.x);
	float u=UV.y;
	float phase=pack.y;
	vec2 p=VERTEX.xy;
	if(pack.x<1.5){
		if(secondary>.5)VERTEX=vec3(0.);
	} else if(pack.x<2.5){
		vec2 side=vec2(cos(phase+u*4.),sin(phase+u*4.));
		VERTEX.xy=p*mix(.92,.34,secondary)+side*(.28+.51*secondary)*(1.-u*u);
	} else if(pack.x<3.5){
		// Two slim, opposed filaments swept along one flight path.
		float a=u*4.6+phase;
		vec2 side=vec2(cos(a),sin(a));
		VERTEX.xy=p*.36+side*(.2+.52*(1.-u))*(1.-2.*secondary);
	} else if(pack.x<4.5){
		float a=u*4.1+phase;
		vec2 wick=vec2(cos(a),sin(a));
		VERTEX.xy=p*mix(.49,.19,secondary)+wick*mix(.34,.68,secondary)*(1.-u*u);
	} else {
		VERTEX.xy=p*mix(.56,.18,secondary);
		VERTEX.y+=secondary*.72*sin(u*3.141593);
	}
}
void fragment(){
	float u=UV.y;
	float front=smoothstep(0.,1.,u);
	float facing=abs(dot(normalize(VIEW),normalize(NORMAL)));
	float mask=front*(.19+.81*facing);
	vec3 hue=tint;
	if(pack.x<.5){
		mask*=front*.32;
		hue=mix(tint,vec3(1.,.72,.4),.5);
	} else if(pack.x<1.5){
		mask*=front*.38;
	} else if(pack.x<2.5){
		mask*=.83*front;
		hue=mix(vec3(.83,.085,.013),tint,u);
	} else if(pack.x<3.5){
		mask*=.94;
		hue=mix(vec3(.265,.12,.95),vec3(.31,.75,1.),secondary);
	} else if(pack.x<4.5){
		float flare=.5+.5*cos(13.*u+pack.y);
		float spark=mix(.91,smoothstep(.33,.95,flare),secondary);
		mask*=spark;
		hue=mix(vec3(.77,.074,.005),vec3(1.,.57,.13),u*u);
	} else {
		mask*=.73;
		hue=mix(tint,vec3(1.,.88,.48),secondary);
	}
	ALBEDO=hue;
	ALPHA=mask*pack.z;
}
