shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform vec4 air;
varying vec4 blade;

void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float phase=air.x/(2.9+1.68*seed.b)+seed.r;
	float u=fract(phase);
	float spin=seed.g*6.283+u*(12.8+13.7*seed.b);
	float wave=sin(u*4.31+seed.g*6.283);
	vec2 centre=CAMERA_POSITION_WORLD.xz-INV_VIEW_MATRIX[2].xz*8.;
	vec2 launch=seed.ga+floor(phase)*vec2(.556,.381966);
	vec2 pass=vec2(u-.5,(u-.5)*.248+.09*wave)*(10.+6.*seed.b);
	vec2 local=fract(launch+(pass-centre)/26.+.5)-.5;
	vec2 xz=centre+26.*local;
	vec2 samples=vec2(textureSize(terrain,0));
	float height=max(0.,textureLod(terrain,(xz+.5)/samples,0.).r);
	height+=.39+seed.a*2.45+(.34+.29*air.w)*wave+.123*sin(spin);
	vec3 pos=vec3(xz.x,height,xz.y);
	float yaw=seed.r*6.28+u*7.9+.64*wave;
	float roll=.43*sin(spin*.434);
	vec3 tangent=vec3(cos(yaw)*cos(roll),sin(roll),sin(yaw)*cos(roll));
	vec3 side=vec3(-sin(yaw),0.,cos(yaw));
	vec3 up=cross(side,tangent);
	side=cos(spin)*side+sin(spin)*up;
	mat3 frame=mat3(tangent,cross(side,tangent),side);
	VERTEX=pos+frame*VERTEX*(.65+.53*seed.r);
	NORMAL=frame*NORMAL;
	float d=distance(pos,CAMERA_POSITION_WORLD);
	float fade=smoothstep(.02,.19,u)*(1.-smoothstep(.72,.99,u));
	fade*=1.-smoothstep(.38,.5,max(abs(local.x),abs(local.y)));
	fade*=smoothstep(2.8,5.,d)*(1.-smoothstep(14.,21.,d));
	blade=vec4(mix(vec3(.091,.134,.053),vec3(.42,.267,.068),seed.b*seed.b),fade*air.z);
}

void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	float rib=1.-smoothstep(.0,.14,abs(UV.y));
	ALBEDO=blade.rgb*(.79+.32*UV.x+.21*rib);
	BACKLIGHT=blade.rgb*.43;
	ROUGHNESS=.83;
	ALPHA=blade.a;
}
