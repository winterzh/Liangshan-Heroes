shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// The same ground ribbon is used at every angle. The actual colour pass tests against
// the scene depth, so a character or an inn can stand in front of a boundary.
uniform vec4 ink : source_color = vec4(1.,.83,.53,1.);
uniform float attention = 0.;

float stroke90(float phase, float end, float blur){
	float gap=abs(fract(phase+.5)-.5);
	return 1.-smoothstep(end-blur,end+blur,gap);
}

void fragment(){
	float aa=clamp(fwidth(UV.y),.015,.69);
	float arch=abs(UV.y-.50);
	float line=1.-smoothstep(.116-.35*aa,.18+.54*aa,arch);
	float edge=1.-smoothstep(.22,.39+.17*aa,arch);
	float four=stroke90(UV.x*4.,.082,.012);
	float eight=stroke90(UV.x*8.,.198,.014);
	float notch=stroke90(UV.x*4.,.012,.0035);
	float energy=mix(four*.52+.21*notch,.298+.42*eight+.24*notch,attention);
	ALBEDO=mix(vec3(.018,.024,.025),ink.rgb,.96*line) + .12*notch*line;
	ALPHA=ink.a*energy*mix(.32*edge,1.,line);
}
