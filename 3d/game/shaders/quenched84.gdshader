shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// x = time in the actual buff, y = heat, z = swing, w = blade handedness.
// The moving billet follows the game clock, including tactical slowdown / pause.
uniform vec4 temper = vec4(0.0);

float pit(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float hammer(vec2 p) {
	vec2 q = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(pit(q), pit(q + vec2(1.0, 0.0)), t.x),
			   mix(pit(q + vec2(0.0, 1.0)), pit(q + 1.0), t.x), t.y);
}

void fragment() {
	float age = temper.x;
	float swing = temper.z;
	float along = UV.x;
	float bevel = UV.y;
	// Pits and sharpening marks live in steel coordinates. Filter fine grain
	// at command zoom to keep distant edges stable as the camera turns.
	vec2 uv = UV + vec2(temper.w * 0.17, 0.0);
	float detail = 1.0 - smoothstep(0.01, 0.048, fwidth(along));
	float oxide = hammer(uv * vec2(13.0, 17.0));
	float dents = hammer(uv * vec2(62.0, 72.0) + oxide);
	float file = hammer(vec2(uv.x * 104.0 + 7.0 * uv.y, uv.y * 6.0));
	float scale = mix(0.5, 0.58 * dents + 0.42 * file, detail);
	float ash = smoothstep(0.65, 0.88, scale) * (1.0 - smoothstep(0.89, 0.992, bevel));
	float temp = bevel + 0.068 * (oxide - 0.5) + 0.042 * (scale - 0.5);
	float face = smoothstep(0.54, 0.82, temp + 0.065 * swing);
	float edge = smoothstep(0.766, 0.973, temp + 0.022 * swing);
	float lip = smoothstep(0.966, 0.999, bevel + 0.006 * (scale - 0.5));
	float pulse = 0.92 + 0.08 * sin(8.7 * along + 3.6 * age + temper.w);
	// Mask the original white polished bevel with a charcoal-to-crimson
	// oxide gradient. Only the last few millimetres approach a hot glint.
	vec3 metal = mix(vec3(0.046, 0.009, 0.008), vec3(0.43, 0.006, 0.0015), face);
	metal = mix(metal, vec3(0.94, 0.041, 0.003), edge);
	metal *= (0.63 + 0.74 * scale) * (1.0 - 0.52 * ash) * pulse;
	metal += vec3(0.31, 0.053, 0.004) * swing * face;
	ALBEDO = mix(metal, vec3(1.68, 0.30, 0.028) + swing * vec3(0.46, 0.32, 0.082), lip);
	ALPHA = temper.y * smoothstep(0.54, 0.826, temp + 0.046 * swing) * mix(0.83, 0.985, edge);
}
