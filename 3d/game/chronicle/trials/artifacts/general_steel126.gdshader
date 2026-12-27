shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

varying vec2 sweep;

void vertex(){
	vec2 p=VERTEX.xz;
	float old=INSTANCE_CUSTOM.x;
	if(old>1.5){
		p=1.-p;
		old-=2.;
	}
	sweep=vec2(mix(old,INSTANCE_CUSTOM.y,p.x),p.y);
}

void fragment(){
	float fade=1.-smoothstep(.0,1.,sweep.x);
	float radial=sweep.y;
	float width=max(.008,fwidth(radial));
	float lip=1.-smoothstep(.029,.051+width,radial);
	float curl=radial-.024*sin(sweep.x*7.)-.174;
	float silk=1.-smoothstep(.0,.032+width,abs(curl));
	float veil=max(.0,1.-radial);
	float polish=.29*veil*veil+.072*silk+.596*lip;
	ALBEDO=COLOR.rgb*(.82+.46*lip+.11*silk);
	ALPHA=COLOR.a*polish*fade;
}
