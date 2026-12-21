shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
varying flat vec3 tint;
varying flat vec4 pack;
void vertex(){
	tint=COLOR.rgb;
	pack=INSTANCE_CUSTOM;
	vec2 dir=normalize(VERTEX.xy);
	float hot=step(1.5,pack.x);
	float curl=sin(UV.x*18.8496+pack.y*1.5+UV.y*10.2);
	VERTEX.xy+=dir*hot*(.12+.14*curl)*UV.y;
}
void fragment(){
	float front=smoothstep(0.,1.,UV.y);
	float normal_view=max(.0,dot(normalize(VIEW),normalize(NORMAL)));
	float streak=.55+.45*sin(18.8496*UV.x+UV.y*9.+pack.y);
	float hot=step(1.5,pack.x);
	float strength=mix(.56,1.09,hot);
	float mask=pow(front,1.7)*(.3+.7*normal_view)*mix(1.,.68+.64*streak,hot);
	ALBEDO=tint*strength;
	ALPHA=mask*pack.z;
}
