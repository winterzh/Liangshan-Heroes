shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_add;

// Low glancing light at the rising edge of each trigram. The bronze inlay remains visible.
uniform sampler2D eddy : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.;
uniform float force = 0.;
uniform float lift = 0.;
uniform float impulse = 0.;
varying vec3 glyph;

void vertex(){
	glyph = COLOR.rgb;
	float apex = UV.y * UV.y;
	float turn = phase * 5.3 - COLOR.r * 6.28319;
	VERTEX.xz += apex * (vec2(.051,.012) * lift + vec2(-VERTEX.z,VERTEX.x) * (.32 + .19 * sin(turn)));
	VERTEX.y *= .19 + .31 * lift + .22 * sin(turn - COLOR.g) + .67 * impulse;
}

void fragment(){
	vec2 uv = vec2(UV.x*.43 + glyph.r * 4.15,UV.y*.24 - phase*.54 + glyph.g);
	vec3 w = texture(eddy,uv).rgb;
	float split = (1. - glyph.b) + glyph.b * smoothstep(.017,.091,abs(UV.x-.5));
	float sides = 1. - smoothstep(.28,.5,abs(UV.x-.5));
	float rise = 1. - smoothstep(.01,.96,UV.y + .32 * (w.r-.54));
	float shine = .5 + .5 * cos(phase * 5.3 - glyph.r * 6.28319);
	float fac = rise * rise * sides * split * smoothstep(.19,.74,w.g+.13*w.b) * (.41 + .7 * shine);
	ALBEDO = mix(vec3(2.4,1.14,.38),vec3(1.,.74,.28),UV.y);
	ALPHA = fac * force * (.32 + .19 * impulse);
}
