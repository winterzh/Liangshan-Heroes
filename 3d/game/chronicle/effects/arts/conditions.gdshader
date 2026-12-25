shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;

// INSTANCE_CUSTOM 只带状态种类和战斗时钟。暂停时，金星、衣角和流光一同停下。
varying float beat;
varying float life;
varying float thread;
varying float ink;
varying float plant;
varying float phase;
varying float bronze;
varying float flare;
varying float iron;

void vertex() {
	float kind = INSTANCE_CUSTOM.x;
	phase = INSTANCE_CUSTOM.y;
	life = COLOR.a;
	float weight = UV2.y;
	float t = phase * 5.2;
	beat = .5 + .5 * sin(t);
	bronze = 0.;
	flare = .0;
	iron = .0;
	ink = .0;
	thread = .0;
	plant = .0;
	if (kind < 1.5) {
		bronze = 1.;
		float side = sign(VERTEX.x);
		float sway = t * 1.173 + 1.57*side;
		// 保留中间空隙。光带起伏、金星沿小弧线掠过，均由模拟时钟驱动。
		VERTEX.y += .028*sin(sway) + .017*weight*cos(sway*1.31+4.*UV.x);
		VERTEX.x += .016*side*cos(sway);
		VERTEX.z += .019*sin(sway+.86);
	} else if (kind < 2.5) {
		flare = 1.;
		VERTEX.x += weight * (.08 * beat * beat + .077 * (1. - life));
		VERTEX.y += abs(weight) * (.123 * beat * beat - .19 * (1. - life));
	} else if (kind < 4.5) {
		ink = 1.;
		VERTEX.y += .044 * weight * cos(t + 8. * UV.x);
		VERTEX.z += .098 * abs(weight) * sin(t * .69 + UV.x * 4.72);
	} else if (kind < 8.5) {
		thread = 1.;
		VERTEX.z += .052 * abs(weight) * sin(t * .61 + UV.x * 4.3);
		VERTEX.y += .014 * weight * sin(t + UV.x);
	} else if (kind < 16.5) {
		// 开环沿重力方向下坠，腕箍不跟随摆动。
		iron = 1.;
		float tail = max(.0, -VERTEX.y - .04);
		VERTEX.x += tail * .183 * sin(t * 1.07);
		VERTEX.z += tail * .094 * cos(t * 1.07);
	} else {
		plant = 1.;
		VERTEX.xz *= 1. + .048 * cos(t * .79 + VERTEX.y * 9.) + .097 * (1. - life);
		VERTEX.y += .053 * weight * sin(t * .7) - .16 * (1. - life);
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
		float grain = .5+.5*sin(112.*UV.x+6.*UV.y+1.71*sin(54.*UV.x));
		float grain_mask = 1.-smoothstep(.009,.027,fwidth(UV.x));
		base *= .93+grain_mask*(grain-.5)*.28;
	}
	float gloss = metal * (.22 * edge * edge + .35 * stripe);
	ALBEDO = base;
	ROUGHNESS = .82 - metal * .52;
	METALLIC = metal * .8;
	EMISSION = base * (.135 + beat * .097 + .23 * metal) + gloss * (base + vec3(.15))
			+ (.11 * ink * edge + .053 * thread * hem) * vec3(.79, .64, 1.);
	ALPHA = life * (1. - ink * (.14 + .23 * UV.x));
	if (flare > .5) {
		float blade = smoothstep(.18,.92,UV.x);
		vec3 hot = mix(vec3(.48,.019,.003),vec3(1.,.4,.04),blade);
		EMISSION = base * (.21+.87*stripe) + hot * (.15+beat*.36+.25*edge*edge);
	} else if (ink > .5) {
		float trail = smoothstep(.04,.97,UV.x);
		EMISSION = base*(.57+.63*stripe) + vec3(.114,.059,.31)*edge*edge;
		ALPHA = life*(.97-.71*trail*trail);
	} else if (thread > .5) {
		EMISSION = base*(.28+metal*.76+.38*beat);
	} else if (iron > .5) {
		EMISSION = base*(.18+.46*edge*edge+.64*stripe);
	} else if (plant > .5) {
		EMISSION = base*(.12+.46*stripe)+vec3(.077,.124,.03)*edge*edge;
	} else if (bronze > .5) {
		float band = step(.4, metal);
		float crest = .5 + .5*cos(phase*8.16 - 6.28*UV.x);
		float flow = smoothstep(.24,.96,crest);
		vec3 tint = mix(vec3(1.,.455,.057),vec3(1.,.865,.423),flow*(1.-hem*.55));
		ALBEDO = base*.83;
		EMISSION = mix(base*(.77+.4*beat), tint*(.4+1.43*flow), band);
		ALPHA *= mix(.96, .61+.34*flow, band);
	}
}
