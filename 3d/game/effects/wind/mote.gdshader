shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_add;
uniform vec3 center = vec3(0.);
uniform float glint = 0.;
varying vec4 hue;

void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - center;
	vec3 local = p - center;
	vec2 front = normalize(eye.xz + vec2(.0001));
	float side = abs(dot(local.xz, vec2(-front.y,front.x)));
	float crossing = smoothstep(-.14,.38,dot(front,local.xz)) * (1.-smoothstep(.52,1.17,side));
	crossing *= smoothstep(.5,1.36,local.y);
	hue = INSTANCE_CUSTOM;
	hue.a *= (1.-.99*crossing) * smoothstep(.44,1.23,length(eye-local));
	// Align the streak with the projection of the instantaneous velocity.
	vec3 axis = vec3(-sin(hue.b),.084+.36*hue.g,cos(hue.b));
	vec2 along = normalize((mat3(VIEW_MATRIX)*axis).xy + vec2(.0001));
	float len = .021 + .058 * abs(hue.r);
	float diameter = .013 + .008*hue.g;
	vec2 tip = along*(UV.x-.5)*len + vec2(-along.y,along.x)*(UV.y-.5)*diameter;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(p,1.));
	VERTEX = mat3(INV_VIEW_MATRIX)*vec3(tip,0.);
}

void fragment(){
	vec2 d = abs(UV-.5)*2.;
	float glow = (1. - smoothstep(.0,1.,length(d))) * .49;
	float core = (1.-smoothstep(.02,.39,d.y))*(1.-smoothstep(.02,.85,d.x))*.78;
	vec3 color = hue.r<0. ? vec3(4.32,1.13,.07) : mix(vec3(2.76,1.23,.29),vec3(1.87,2.31,2.46),hue.r*hue.g);
	ALBEDO = color * (.61 + .6*hue.g + .72*glint);
	ALPHA = min(.99,(glow + core) * hue.a);
}
