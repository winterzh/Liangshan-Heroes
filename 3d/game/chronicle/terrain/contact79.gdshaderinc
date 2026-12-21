// R is distance to a tree foot, G is distance to the lip of a stone.
// BA carry the broad, removable shade in a linear 16-bit fixed point pair.
// The two fields are quadratic hills, equal to one at a stem and zero
// beyond its apron. Do not extend a last-row contact into the horizon.
uniform sampler2D foot_contact79 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform bool foot_contact79_enabled = false;

vec4 sample_contact79(vec2 uv, float inside) {
	if (!foot_contact79_enabled) { return vec4(0.); }
	vec4 field = texture(foot_contact79, uv);
	vec2 rim_uv = min(uv, vec2(1.) - uv);
	float edge = inside * smoothstep(0., .0015, min(rim_uv.x, rim_uv.y));
	float shade = dot(field.ba, vec2(256., 1.) / 257.);
	return vec4(field.rg, shade * edge, edge);
}

float ground_contact79(vec4 field, float range_m, float contact,
		float town, float track, float wet, vec4 leaf, vec4 mud, vec2 fleck,
		inout vec3 pigment) {
	vec2 foot = field.rg;
	float fade = field.a * (1. - smoothstep(27., 67., range_m));
	// Building footings, working trees and stone steps have their own maps.
	fade *= (1. - .95 * town) * (1. - .84 * track) * (1. - smoothstep(.03, .54, contact));
	if (fade * max(foot.r, foot.g) < .004) { return 0.; }

	// Close to the stem the grass gives way to damp humus. Farther out,
	// reveal ochre leaf fragments along the actual thatch and clay relief.
	// Use the same projected texture samples as soil, including its mip levels.
	float edge = clamp(leaf.a * .71 + mud.a * .65 + fleck.x * .29, -.32, .32);
	float humus = smoothstep(.29, .92, foot.r + edge) * smoothstep(.02, .38, foot.r);
	float grit = clamp(.97 + mud.b * 1.37 + fleck.y * .54, .45, 1.55);
	float leaves = smoothstep(.071, .35, leaf.b + .39 * leaf.a - .29 * mud.a);
	vec3 earth = mix(vec3(.044, .030, .022), vec3(.130, .083, .034), .68 * leaves);
	float moss = smoothstep(.30, .82, foot.g - edge) * smoothstep(.01, .31, foot.g);
	vec3 damp = mix(earth, vec3(.055, .069, .029), .65 + .24 * fleck.y);
	vec3 undergrowth = mix(earth, damp, moss) * grit * (1. - .37 * wet);
	pigment = mix(pigment, undergrowth, fade * max(.68 * humus, .57 * moss));

	// Suppress ambient light only in the final few centimetres. The caller
	// attenuates this by the open-sky fraction from the broad valley bake.
	float root_ao = smoothstep(.72, .994, foot.r + .21 * edge);
	float rock_ao = smoothstep(.24, .76, foot.g - .19 * edge);
	return fade * max(.34 * root_ao, .27 * rock_ao);
}
