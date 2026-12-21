shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://chronicle/effects/board_ground.gdshaderinc"

varying flat float weight;
void vertex() {
	// One small subdivided footprint in local space, with depth testing.
	// Keep both its profile and local height continuous when passing a hill.
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y=floor_at(p.xz,false)+.024-MODEL_MATRIX[3].y;
	weight=INSTANCE_CUSTOM.x;
}
void fragment() {
	vec2 local=UV*2.-1.;
	float r2=dot(local,local);
	float skirt=max(0.,1.-r2);
	// Fraction of the local sky hidden by the body. Never draw hard circles.
	ALBEDO=vec3(.002,.003,.005);
	ALPHA=weight*skirt*skirt*(1.-.46*r2);
}
