// Unit-white hemisphere response sampled on this mesh with tools/prelight.py.
// Alpha = integrated sky + green diffuse bounce. UV2 = signed red/blue residuals.
// Unbaked meshes have no secondary UV and retain opaque white alpha.
vec3 prelight_transfer(vec2 uv_light, float value) {
	vec2 tint = (uv_light - vec2(.5)) * .625;
	float baked = step(.001, min(uv_light.x, uv_light.y)) * (1. - step(.9999, value));
	return mix(vec3(1.), clamp(vec3(value) + vec3(tint.x, 0., tint.y), vec3(0.), vec3(1.)), baked);
}
vec3 transferred_chroma(vec3 diffuse) {
	float y = dot(diffuse, vec3(.233,.686,.081));
	return clamp((diffuse+.10)/(y+.10), vec3(.68), vec3(1.39));
}
