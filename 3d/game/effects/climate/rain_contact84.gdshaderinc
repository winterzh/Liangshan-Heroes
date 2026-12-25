// A world-space rain clock shared by the falling mass, spindrift and both receivers.
// No screen-space noise, TIME or per-frame readback. A paused scene has stationary rings.
const float RAIN_PITCH = .73;
const float RAIN_AIR = 9.2;
const float RAIN_TAIL = .63;
// Integer cell noise produces the same seeds in the vertex and fragment stages,
// including on mobile GPUs where fused float multiply-add may differ.
float rain_hash84(vec2 id) {
	uvec2 q = uvec2(ivec2(id));
	uint n = q.x * 1597334677u + q.y * 3812015801u + 8963u;
	n ^= n >> 16u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n >> 9u) * (1. / 8388608.);
}
// xy is world position in metres, z is signed time since contact, w is fall speed.
vec4 rain_strike84(vec2 cell, float clock) {
	float dice = rain_hash84(cell + vec2(1., 171.));
	float speed = mix(8.3, 12.7, fract(dice * 7.493));
	float fall = RAIN_AIR / speed;
	float period = fall + RAIN_TAIL;
	float tick = clock / period + dice;
	float n = mod(floor(tick), 89.);
	vec2 drift = vec2(rain_hash84(cell + vec2(n, 17.)), rain_hash84(cell + vec2(-31., n)));
	vec2 at = (cell + .31 + .38 * drift) * RAIN_PITCH;
	return vec4(at, fract(tick) * period - fall, speed);
}
// Signed gradients of the outer capillary wave and a second, weaker front.
// A small crown flashes at the centre. Filter the thin wave against the pixel footprint.
vec4 rain_contact84(vec2 p, float clock, float pixel, float strength) {
	vec4 event84 = rain_strike84(floor(p / RAIN_PITCH), clock);
	float t = event84.z;
	if (t < 0.) return vec4(0.);
	vec2 delta = p - event84.xy;
	float r = sqrt(max(dot(delta, delta), .000001));
	float front = .012 + t * (.493 - .287 * t);
	// Vary droplet mass, let heavy drops produce a sharper trailing wave.
	float mass = smoothstep(8.3, 12.7, event84.w);
	float width = .012 + .012 * t + .372 * pixel;
	vec2 edge = (vec2(r - front) + vec2(0., .051 + t * .025)) / width;
	vec2 band = (1. - smoothstep(vec2(.0), vec2(1.67), abs(edge))) * (.018 / width);
	float weight = strength * (.735 + .411 * mass) * (1. - smoothstep(.15, RAIN_TAIL, t));
	float wave = dot(band * edge, vec2(.456, .147 + .13 * mass));
	float seed = (1. - smoothstep(.014, .064 + pixel, r)) * (1. - smoothstep(.0, .114, t));
	float fleck = (1. - smoothstep(.019, .058 + .027 * mass + .064*t + .42*pixel, r)) * (1. - smoothstep(.12, RAIN_TAIL, t));
	return vec4((delta/r) * (wave * weight), (seed + dot(band, vec2(.232, .117))) * weight, fleck * strength);
}
// A soaked fleck in dry grit, a brighter broken rim on stone or standing water.
// Return the amount of fresh open water for the material's roughness pass.
float rain_soil84(vec4 hit, float slab, float pond, inout vec3 earth, inout vec2 normal_xz) {
	float surface = clamp(.094 + pond + .315*slab, .0, 1.);
	earth *= 1. - hit.w * (.407 - .168 * slab);
	earth += vec3(.172,.222,.235) * hit.z * (.349 + surface);
	normal_xz += hit.xy * surface;
	return hit.w;
}
