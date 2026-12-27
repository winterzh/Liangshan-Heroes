shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// UV.x distinguishes bamboo, binding, nock, bronze, iron, feathers and bevel.
// UV.y runs from nock to tip. No dependency on a sprite or camera-facing quad.
uniform bool ordinary_shot=false;
varying flat vec2 charge;
varying flat float free_flight;
void vertex(){
	charge=INSTANCE_CUSTOM.xy;
	free_flight=INSTANCE_CUSTOM.z;
}
void fragment(){
	float metal=smoothstep(2.45,3.0,UV.x)*(1.-smoothstep(4.0,4.65,UV.x))+smoothstep(5.4,5.95,UV.x);
	float edge=smoothstep(5.46,5.99,UV.x);
	float barb=1.-smoothstep(.06,.82,abs(UV.x-5.));
	float ridge=1.+.053*sin(UV.y*489.)*barb;
	vec3 tone=COLOR.rgb*ridge;
	float highlight=mix(.07,.32,charge.x);
	float glint=smoothstep(.875,.941,UV.y);
	// Fire quarrels share this mesh and keep the original material response.
	vec3 reflected=vec3(.0);
	if(ordinary_shot){
		float cane=1.-smoothstep(.35,.9,UV.x);
		float cord=1.-smoothstep(.18,.72,abs(UV.x-1.));
		float face=abs(dot(normalize(NORMAL),normalize(VIEW)));
		float facet=smoothstep(.25,.9,face);
		vec3 bamboo=mix(vec3(.041,.017,.007),vec3(.72,.41,.12),facet);
		tone=mix(tone,bamboo,cane*free_flight);
		tone=mix(tone,vec3(.69,.036,.006),cord*free_flight);
		tone=mix(tone,vec3(.79,.615,.35),barb*free_flight*.57);
		reflected=free_flight*(1.-charge.y*.62)*(vec3(.30,.173,.033)*facet*cane+
			vec3(.085,.053,.018)*barb+vec3(.54,.59,.63)*glint);
	}
	ALBEDO=tone;
	METALLIC=metal*.78;
	ROUGHNESS=mix(.66,.355,metal)-edge*.068;
	BACKLIGHT=tone*barb*.31;
	// A narrow lit facet and warm binding carry the direction when a shaft
	// projects to less than one pixel. Reduce it again on contact.
	EMISSION=(tone*highlight+vec3(1.,.66,.29)*glint*(.11+edge*.35+charge.x*.84))*(1.-charge.y*.56)+reflected;
}
