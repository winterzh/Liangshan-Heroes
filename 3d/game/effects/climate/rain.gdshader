shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D terrain : filter_linear, repeat_disable;
// Seconds, night, rain strength, wind. The simulation clock can stop or rewind.
uniform vec4 air;
varying vec4 tint;

void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float speed=8.3+4.4*seed.a;
	float slant=.13+.15*air.w+.082*seed.b+.036*sin(air.x*2.1+seed.y*9.);
	vec3 course=vec3(slant,-1.,.061+.081*(seed.r-.5));
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 forward=-INV_VIEW_MATRIX[2].xyz;
	vec3 at;
	float fade=1.;
	bool splash=false;
	if (INSTANCE_ID%2==0) {
		// Impact sites are stationary on the ground, even when the view pans.
		float span=9.2/speed+.122;
		float phase=air.x/span+seed.b;
		float age=fract(phase)*span;
		float high=9.2-age*speed;
		vec2 centre=eye.xz+forward.xz*7.8;
		vec2 target=seed.rg+floor(phase)*vec2(.38197,.75488);
		vec2 local=fract(target-centre/24.+.5)-.5;
		target=centre+local*24.;
		vec2 samples=vec2(textureSize(terrain,0));
		float ground=max(0.,textureLod(terrain,(target+.5)/samples,0.).r);
		at=vec3(target.x,ground,target.y)-course*high;
		fade=(1.-smoothstep(.4,.5,max(abs(local.x),abs(local.y))))*(1.-smoothstep(7.6,9.2,high));
		if (high<0.) {
			splash=true;
			float t=-high/speed;
			vec2 scatter=vec2(cos(seed.y*13.),sin(seed.y*13.))*.41;
			at=vec3(target.x,ground+.017+t*(.61-4.9*t),target.y);
			at.xz+=scatter*t;
			course=vec3(scatter.x,.61-9.8*t,scatter.y);
			fade*=1.-smoothstep(.03,.119,t);
		}
	} else {
		// Two overlapping volumes keep overhead and near-ground views continuous.
		float side=INSTANCE_ID%4==1 ? 11. : 34.;
		vec3 centre=eye+forward*side*.36;
		vec3 velocity=vec3(.209+.122*seed.b,-1.,.068)*speed;
		vec3 cell=fract(seed.rgb+(air.x*velocity-centre)/side+.5)-.5;
		at=centre+cell*side;
		fade=1.-smoothstep(.39,.5,max(max(abs(cell.x),abs(cell.z)),abs(cell.y)));
	}
	vec3 view=(VIEW_MATRIX*vec4(at,1.)).xyz;
	vec3 axis=mat3(VIEW_MATRIX)*course;
	vec2 across=vec2(axis.y,-axis.x)/max(.0001,length(axis.xy));
	float depth=max(.01,-view.z);
	float pixel=2.*depth/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	float size=splash ? .008 : .003+.004*seed.a;
	float width=max(size,pixel*1.24);
	float trace=splash ? .021 : min(.0098*speed,.024*depth);
	vec2 uv=UV*2.-1.;
	view+=axis*(uv.y*trace);
	view.xy+=across*uv.x*width;
	VERTEX=(INV_VIEW_MATRIX*vec4(view,1.)).xyz;
	// The tips fade in the fragment shader. A minimum footprint stabilises thin streaks.
	float light=.19+.81*fract(seed.b*4.43+seed.a*1.59);
	vec3 tone=mix(vec3(.066,.09,.11),vec3(.62,.78,.82),light)*(1.-.71*air.y);
	float opacity=fade*air.z*smoothstep(1.35,3.4,depth)*(1.-smoothstep(19.,31.,depth));
	opacity*=.33+.67*min(1.,size/width);
	tint=vec4(tone,opacity*(.142+.235*seed.a));
}

void fragment() {
	vec2 uv=UV*2.-1.;
	float body=(1.-smoothstep(0.,1.,abs(uv.x)))*(1.-smoothstep(.17,1.,abs(uv.y)));
	ALBEDO=tint.rgb;
	ALPHA=tint.a*body*(.81+.19*uv.y);
}
