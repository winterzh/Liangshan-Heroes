shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley;

#include "res://shaders/dress_light.gdshaderinc"

void vertex() {
	dress_view=dress_exposure(VERTEX.y,length(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
}

// Single surface. Separate UV islands mark changeable livery and the two spirit inlays.
uniform vec3 livery : source_color = vec3(0.16, 0.64, 0.65);

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float glow = step(24.0, UV.x);
	float dyed = step(10.0, UV.x) * (1.0-glow);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), livery, dyed);
	EMISSION = 1.34 * COLOR.rgb * glow;
	// Keep the single draw surface. Folded cloth is soft while rubbed bright
	// highlights stay on the unpainted weapon and trim.
	float grey=dot(COLOR.rgb,vec3(.213,.715,.072));
	float neutral=1.-smoothstep(.036,.156,abs(COLOR.r-COLOR.b)+abs(COLOR.g-COLOR.b));
	float steel=smoothstep(.178,.456,grey)*neutral*(1.-dyed)*(1.-glow);
	float facing=dot(NORMAL,VIEW);
	ROUGHNESS=mix(.839,.409,steel);
	METALLIC=.493*steel;
	SPECULAR=.129+.188*steel;
	RIM=dress_rim(dress_view,steel,facing);
	RIM_TINT=.67;
	ALBEDO=dress_light(dress_view,dyed,ALBEDO);
	ALBEDO*=projected_daylight((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
