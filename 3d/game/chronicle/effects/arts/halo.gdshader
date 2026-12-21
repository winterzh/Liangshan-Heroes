shader_type spatial;
render_mode unshaded, cull_back, blend_mix, shadows_disabled, depth_draw_never;

// Optical falloff within a bounded sphere. Light is clipped to the visible
// portion of the ray, including when the source is touching a shield or ground.
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec3 center_eye;
varying flat vec4 tint;
varying flat vec3 size_heat;

void vertex() {
	center_eye = MODELVIEW_MATRIX[3].xyz;
	float original = max(.001, length(MODELVIEW_MATRIX[0].xyz));
	float pixel = max(.00001, 2. * max(.02,-center_eye.z) / (abs(PROJECTION_MATRIX[1].y) * VIEWPORT_SIZE.y));
	// Fine fragments need a sub-pixel footprint, wide blasts need a feathered
	// penumbra rather than an opaque wall. Both keep the same world position.
	float scale = mix(2.35,1.41,smoothstep(.08,1.1,original));
	float extent = max(original * scale, 4.4 * pixel);
	VERTEX *= extent / original;
	float energy = clamp(original / pixel, .0, 1.);
	tint = vec4(COLOR.rgb, COLOR.a * sqrt(energy));
	size_heat = vec3(extent*.5, max(0.,INSTANCE_CUSTOM.y), original);
}

void fragment() {
	vec3 ray = -VIEW;
	float dist = dot(center_eye,ray);
	vec3 radial = (ray*dist-center_eye)/size_heat.x;
	float r2 = dot(radial,radial);
	float far_mask = 1. - smoothstep(.5,.81,r2);
	if (far_mask <= .0) discard;
	float depth = textureLod(scene_depth, SCREEN_UV, .0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		depth = 2.*depth-1.;
	#endif
	vec4 at = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,depth,1.);
	float surface = (-at.z / max(.000001,at.w)) / max(.001,-ray.z);
	float reach = (surface - dist) / size_heat.x;
	float near_mask = smoothstep(-.72,.25,reach);
	float softness = smoothstep(.14,1.2,size_heat.z);
	float power = clamp(size_heat.y, .0, 3.);
	float core = exp2(-r2*mix(25.,50.,softness));
	float halo = exp2(-r2*6.2);
	float gleam = exp2(-r2*115.) * smoothstep(-.22,.08,reach);
	float alpha = (.67*core + .345*halo + .16*gleam)*near_mask*far_mask;
	// Preserve saturated gold or jade on the shoulder of the flare. Only the
	// small, brightest nucleus may approach white, even in bright daylight.
	vec3 hsv = max(tint.rgb,vec3(.001));
	float hot = smoothstep(.61,1.65,power);
	vec3 light = hsv*(.7+power*(.49+.94*core)) + sqrt(hsv)*(.24*core+.61*gleam)*hot;
	ALBEDO = light;
	ALPHA = clamp(alpha*tint.a,.0,.98);
}
