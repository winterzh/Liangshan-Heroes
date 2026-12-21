shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// UV.x distinguishes bamboo, binding, nock, bronze, iron, feathers and bevel.
// UV.y runs from nock to tip. No dependency on a sprite or camera-facing quad.
varying flat vec2 charge;
void vertex(){
	charge=INSTANCE_CUSTOM.xy;
}
void fragment(){
	float metal=smoothstep(2.45,3.0,UV.x)*(1.-smoothstep(4.0,4.65,UV.x))+smoothstep(5.4,5.95,UV.x);
	float edge=smoothstep(5.46,5.99,UV.x);
	float barb=1.-smoothstep(.06,.82,abs(UV.x-5.));
	float ridge=1.+.053*sin(UV.y*489.)*barb;
	vec3 tone=COLOR.rgb*ridge;
	float highlight=mix(.07,.32,charge.x);
	float glint=smoothstep(.875,.941,UV.y);
	ALBEDO=tone;
	METALLIC=metal*.78;
	ROUGHNESS=mix(.66,.355,metal)-edge*.068;
	BACKLIGHT=tone*barb*.31;
	// A narrow lit facet and warm binding carry the direction when a shaft
	// projects to less than one pixel. Reduce it again on contact.
	EMISSION=(tone*highlight+vec3(1.,.66,.29)*glint*(.11+edge*.35+charge.x*.84))*(1.-charge.y*.56);
}
