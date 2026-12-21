shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;

uniform vec3 center = vec3(0.);
uniform float glint = 0.;
varying vec4 hue;

// Keep the near-camera leaves soft and draw only a few across the lower hem.
void vertex(){
	vec3 eye = CAMERA_POSITION_WORLD - center;
	vec3 local = MODEL_MATRIX[3].xyz - center;
	vec2 front = normalize(eye.xz + vec2(.0001));
	float side = abs(dot(local.xz, vec2(-front.y,front.x)));
	float crossing = smoothstep(-.04,.68,dot(front,local.xz)) * (1.-smoothstep(.67,1.33,side));
	crossing *= smoothstep(.44,1.09,local.y);
	float weight = (1.-.99*crossing) * smoothstep(.6,1.61,length(eye-local));
	hue = INSTANCE_CUSTOM;
	hue.a *= weight;
	VERTEX *= .65 + .41*smoothstep(.04,.42,hue.a);
}

void fragment(){
	vec3 red = vec3(1.31,.57,.42);
	vec3 umber = vec3(.73,.76,.65);
	vec3 gold = vec3(1.16,1.32,.89);
	vec3 tint = mix(mix(red,gold,hue.r),umber,hue.g*.55);
	vec3 c = COLOR.rgb * tint;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c;
	ROUGHNESS = .93;
	BACKLIGHT = c*.43;
	EMISSION = c*(.23+.27*glint);
	ALPHA = min(1.,hue.a*1.61);
}
