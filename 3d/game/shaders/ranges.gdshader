shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform sampler2D ink : filter_linear_mipmap, repeat_enable;
uniform float scale_factor=1.;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=VERTEX/scale_factor;
	n=NORMAL;
}
void fragment(){
	vec4 vein=texture(ink,vec2(p.x*.09+p.z*.076,p.y*.054));
	vec4 ghost=texture(ink,p.xz*.041);
	float bare=1.-smoothstep(.49,.961,n.y+.45*(vein.a-.52));
	vec3 moss=mix(vec3(.037,.075,.071),vec3(.121,.148,.077),vein.a);
	vec3 stone=mix(vec3(.079,.123,.124),vec3(.263,.259,.194),ghost.a);
	vec3 surface=mix(moss,stone,bare);
	surface*=COLOR.rgb*clamp(.93+.885*(vein.b-.49)+.41*(ghost.b-.5),.52,1.5);
	ALBEDO=surface;
	EMISSION=vec3(.007,.014,.016);
	ROUGHNESS=.94;
}
