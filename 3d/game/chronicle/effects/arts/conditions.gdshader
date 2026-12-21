shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;

// INSTANCE_CUSTOM 只带状态种类和战斗时钟。暂停时，铜簧、衣角和流光一同停下。
varying float beat;
varying float life;
varying float thread;
varying float ink;
varying float plant;
varying float phase;

void vertex() {
	float kind = INSTANCE_CUSTOM.x;
	phase = INSTANCE_CUSTOM.y;
	life = COLOR.a;
	float weight = UV2.y;
	float t = phase * 5.2;
	beat = .5 + .5 * sin(t);
	ink = .0;
	thread = .0;
	plant = .0;
	if (kind < 1.5) {
		// 左右发簧相位错开，固定端不动。
		VERTEX.y += .056 * sin(t * 1.73 + VERTEX.x * 4.) + weight * .13 * sin(t * 2.71);
		VERTEX.z += .073 * cos(t * 1.73 + VERTEX.x * 4.);
	} else if (kind < 2.5) {
		VERTEX.x += weight * (.08 * beat * beat + .077 * (1. - life));
		VERTEX.y += abs(weight) * (.123 * beat * beat - .19 * (1. - life));
	} else if (kind < 4.5) {
		ink = 1.;
		VERTEX.y += .067 * weight * cos(t + 8. * UV.x);
		VERTEX.z += .098 * abs(weight) * sin(t * .69 + UV.x * 4.72);
	} else if (kind < 8.5) {
		thread = 1.;
		VERTEX.z += .077 * abs(weight) * sin(t * .61 + UV.x * 4.3);
		VERTEX.y += .014 * weight * sin(t + UV.x);
	} else if (kind < 16.5) {
		// 开环沿重力方向下坠，腕箍不跟随摆动。
		float tail = max(.0, -VERTEX.y - .04);
		VERTEX.x += tail * .32 * sin(t * 1.31);
		VERTEX.z += tail * .14 * cos(t * 1.31);
	} else {
		plant = 1.;
		VERTEX.xz *= 1. + .048 * cos(t * .79 + VERTEX.y * 9.) + .097 * (1. - life);
		VERTEX.y += .071 * weight * sin(t * .7) - .16 * (1. - life);
	}
}

void fragment() {
	float metal = UV2.x;
	float edge = 1. - clamp(dot(NORMAL, VIEW), .0, 1.);
	float hem = smoothstep(.67, .94, abs(UV.y));
	float stripe = 1. - smoothstep(.017, .18 + fwidth(UV.x), abs(fract(UV.x - phase * .84) - .5));
	vec3 base = COLOR.rgb;
	vec3 trim = mix(vec3(.34, .117, .054), vec3(1., .64, .19), beat);
	base = mix(base, trim, hem * thread * .67 * (1. - metal));
	if (plant > .5) {
		float grain = smoothstep(-.39, .74, sin(116. * UV.x + 4. * UV.y));
		base *= .72 + .34 * grain;
	}
	float gloss = metal * (.22 * edge * edge + .35 * stripe);
	ALBEDO = base;
	ROUGHNESS = .82 - metal * .52;
	METALLIC = metal * .8;
	EMISSION = base * (.135 + beat * .097 + .23 * metal) + gloss * (base + vec3(.15))
			+ (.11 * ink * edge + .053 * thread * hem) * vec3(.79, .64, 1.);
	ALPHA = life * (1. - ink * (.14 + .23 * UV.x));
}
