shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(.32,.95,.68);
uniform float show = 0.;
uniform bool sea = false;
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	float aa=clamp(fwidth(d),.004,.123);
	float ring=(1.-smoothstep(max(.001,.027-aa),.041+aa,abs(d-.88)))*show;
	float shade=(1.-smoothstep(.12,.71,d))*.51;
	ALBEDO=mix(vec3(.024,.022,.024),tint,ring);
	ALPHA=clamp(shade*(sea?.37:.85)+ring*.93,.0,1.);
}
