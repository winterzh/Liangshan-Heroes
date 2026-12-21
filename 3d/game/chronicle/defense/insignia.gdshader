shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, fog_disabled, depth_draw_never;

#include "res://chronicle/effects/board_ground.gdshaderinc"

uniform vec3 jade : source_color=vec3(.39,.91,.74);
uniform vec3 gold : source_color=vec3(1.,.85,.51);
uniform vec3 red : source_color=vec3(1.,.46,.38);
varying flat vec3 dye;
varying flat float shape;
varying flat float role;
varying flat float quarter_length;

void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	bool vessel=INSTANCE_CUSTOM.z>=16.;
	float code=INSTANCE_CUSTOM.z-(vessel ? 16. : 0.);
	role=floor(code*.25);
	shape=code-role*4.;
	// Measure tangential pin width in the same units as the stroke, including
	// along the longer diagonals at the corners of a building.
	quarter_length=max(20.,INSTANCE_CUSTOM.x/INSTANCE_CUSTOM.y*(shape>1.5 ? 2.7 : 1.571));
	vec2 ray=VERTEX.xz;
	if (shape>1.5) {
		// Square aligned with the construction grid, rounded at the corners.
		ray=mix(ray,ray/max(abs(ray.x),abs(ray.y)),.84);
	}
	float extent=role>1.5 ? 4.9 : 3.2;
	VERTEX.xz=ray*(INSTANCE_CUSTOM.x+(UV.y*2.-1.)*INSTANCE_CUSTOM.y*extent);
	VERTEX.y=floor_at(origin.xz+VERTEX.xz,vessel)+.085-origin.y;
	dye=INSTANCE_CUSTOM.w<.5 ? jade : (INSTANCE_CUSTOM.w<1.5 ? gold : red);
}
void fragment() {
	float edge=(UV.y*2.-1.)*(role>1.5 ? 4.9 : 3.2);
	float aa=clamp(fwidth(edge)*.57,.12,1.6);
	float inner=1.-smoothstep(1.-aa,1.+aa,abs(edge));
	float halo=1.-smoothstep(1.88-aa,1.88+aa,abs(edge));
	float distance_to_tip=abs(fract(UV.x*4.+(shape>1.5 ? 0. : .5))-.5);
	float stamp=0.;
	if (shape>.5) {
		stamp=(1.-smoothstep(.01,.033,distance_to_tip))*(1.-smoothstep(1.7,3.,abs(edge)));
	}
	float body=max(inner,stamp);
	vec3 ink=vec3(.014,.029,.034);
	vec3 paint=mix(ink,dye*(1.22+.8*stamp),body);
	float coverage=max(.43*halo,.97*body);
	if (role>1.5) {
		// The command card owner has four small inlaid brass points. Keep the
		// full team-coloured line under them, also while hovering a group mate.
		float bevel=abs(edge-2.45)*.9+distance_to_tip*quarter_length*.83;
		float rim=1.-smoothstep(2.2-aa,2.2+aa,bevel);
		float pin=1.-smoothstep(1.7-aa,1.7+aa,bevel);
		paint=mix(paint,ink,rim*(1.-body));
		paint=mix(paint,vec3(1.58,1.35,.8),pin);
		coverage=max(coverage,max(.65*rim,.99*pin));
	} else if (role>.5) {
		// Short arcs keep the same cardinal / corner registration and depth.
		float cap=clamp(fwidth(UV.x)*2.2,.003,.07);
		coverage*=1.-smoothstep(.215-cap,.215+cap,distance_to_tip);
	}
	ALBEDO=paint;
	ALPHA=coverage;
}
