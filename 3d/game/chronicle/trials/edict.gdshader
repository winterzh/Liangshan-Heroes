shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 rest;
void vertex() {
	rest=VERTEX;
}
void fragment() {
	vec2 paper=vec2(rest.x+.42*rest.z,rest.y+.67*rest.z);
	vec3 hammer=texture(grain,paper*31.).rgb-.5;
	vec3 stain=texture(grain,paper*8.2).rgb-.5;
	float ruby=smoothstep(.81,.94,COLOR.r)*(1.-smoothstep(.071,.154,COLOR.g));
	float metal=smoothstep(.02,.09,COLOR.r-COLOR.b)*(1.-ruby);
	vec3 glaze=COLOR.rgb*(.857+.439*hammer.r+.581*stain.b);
	float edge=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
	float burnish=smoothstep(.29,.83,edge);
	ALBEDO=glaze+metal*burnish*.152*vec3(1.,.741,.267);
	METALLIC=.181+.473*metal;
	ROUGHNESS=clamp(.278+.103*metal+.193*stain.r-.117*burnish,.201,.529);
	SPECULAR=.545;
	EMISSION=metal*vec3(.021,.009,.002);
}
