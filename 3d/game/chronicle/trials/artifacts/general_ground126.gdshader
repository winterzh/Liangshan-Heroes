shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;

uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying flat float charred;
varying vec2 floor_p;

void vertex() {
	charred=INSTANCE_CUSTOM.x;
	floor_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 p=2.*UV-1.;
	float radius=dot(p,p);
	float falloff=max(.0,1.-radius);
	float coverage=falloff*falloff;
	if(charred>.001){
		float grain_a=texture(grain,floor_p*.24).r;
		float grain_b=texture(grain,floor_p*.53+vec2(.91,.2)).r;
		float edge=.58*grain_a+.42*grain_b;
		coverage=falloff*smoothstep(-.34,.37,.12-radius*.72+edge*.82);
		coverage*=mix(.34,1.,smoothstep(.17,.83,grain_b));
	}
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a*coverage;
}
