shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never;
// 只在有灯船只下投一小段被水波打断的倒光，投影随镜头绕灯转向。
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform float air_time;
void vertex() {
	vec2 dir = normalize(CAMERA_POSITION_WORLD.xz - MODEL_MATRIX[3].xz);
	vec2 off = dir * (VERTEX.z + .32) + vec2(dir.y,-dir.x) * VERTEX.x;
	VERTEX.xz = off;
}
void fragment() {
	vec2 p = UV * vec2(1.8,3.6);
	vec3 a = texture(ripple,p * vec2(.23,.39) - vec2(.028,.061) * air_time).rgb - .5;
	vec3 b = texture(ripple,p * vec2(.66,1.87) + vec2(.053,.119) * air_time).rgb - .5;
	float x = abs(UV.x - .5 + .63 * a.r + .29 * b.g);
	float ws = (1. - smoothstep(.03,.41,x)) * (1. - smoothstep(.02,.52,abs(UV.y - .27)));
	float halo = (1. - smoothstep(.0,.5,abs(UV.x - .5))) * (1. - smoothstep(.0,.68,abs(UV.y - .22)));
	ALBEDO = vec3(1.,.31,.058) * 2.;
	vec2 edge = smoothstep(vec2(.0), vec2(.152), min(UV, 1. - UV));
	ALPHA = (.14 * halo + ws * smoothstep(.071,.32,.7 * a.g + b.r) * .68) * edge.x * edge.y;
}
