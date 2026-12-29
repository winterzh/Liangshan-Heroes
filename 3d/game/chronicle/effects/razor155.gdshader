shader_type spatial;
render_mode unshaded, blend_add, skip_vertex_transform, cull_disabled, shadows_disabled, depth_draw_never;

// Positive width follows the steel. Negative width connects two recorded
// positions of its point, with the older sample's relative fade in y
// and the transverse offset of the quadratic control point in zw.
varying flat vec4 ink;
varying flat vec2 mark;

void vertex() {
	ink = COLOR;
	mark = INSTANCE_CUSTOM.xy;
	bool tail = mark.x < 0.;
	vec2 bend = INSTANCE_CUSTOM.zw;
	vec3 spine = tail ? vec3(UV.x, 2. * UV.x * (1. - UV.x) * bend) : vec3(VERTEX.xy, 0.);
	vec3 tangent = tail ? vec3(1., 2. * (1. - 2. * UV.x) * bend) : NORMAL;
	vec3 center = (MODELVIEW_MATRIX * vec4(spine, 1.)).xyz;
	vec3 along = mat3(MODELVIEW_MATRIX) * tangent;
	// The view-space derivative also accounts for perspective near the tip.
	vec2 d = along.xy - center.xy * along.z / min(-.1, center.z);
	vec2 side = vec2(-d.y, d.x) / max(length(d), .0001);
	float radius = abs(mark.x) * (tail ? .48 + .45 * mix(mark.y, 1., UV.x) : .72 + .28 * UV.x);
	center.xy += side * ((UV.y * 2. - 1.) * radius);
	center.z += .008;
	VERTEX = center;
}

void fragment() {
	float u = clamp(UV.x, 0., 1.);
	float dist = abs(2. * UV.y - 1.);
	float aa = clamp(.47 * fwidth(dist), .018, .33);
	float halo = 1. - smoothstep(.06, 1., dist);
	float core = 1. - smoothstep(.02, .23 + aa, dist);
	float weight;
	if (mark.x < 0.) {
		weight = mix(mark.y, 1., u) * (.19 * halo + .36 * core);
		ALBEDO = ink.rgb;
	} else {
		float sweep = 1. - smoothstep(0., .21, abs(u - (fract(mark.y) * 1.45 - .22)));
		weight = smoothstep(.0, .095, u) * (.34 * halo + .88 * core);
		ALBEDO = mix(ink.rgb, vec3(.99, .94, .82), .44 * core) * (1.16 + .57 * sweep);
	}
	ALPHA = clamp(weight * ink.a, 0., 1.);
}
