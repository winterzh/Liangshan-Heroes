#include "res://effects/climate/rain_contact84.gdshaderinc"
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform sampler2D rooftops : hint_default_black, filter_nearest, repeat_disable;
// elapsed animation time, night, rain strength, wind
uniform vec4 air;
// flow clock, basin flag, wave scale and unmodified rain
uniform vec4 liquid = vec4(-1., 0., 1., 0.);
uniform int wet_rows = 60;
uniform bool lake_present = true;
float rain_land84(vec2 p) {
	vec2 res = vec2(textureSize(terrain, 0));
	return textureLod(terrain, (p + .5) / res, 0.).r;
}
float rain_roof84(vec2 p) {
	vec2 uv = p / (vec2(textureSize(terrain, 0)) - 1.);
	if (max(abs(uv.x - .5), abs(uv.y - .5)) > .5) return -1024.;
	return textureLod(rooftops, uv, 0.).r * 64. - 16.;
}
// Match estuary.gdshader's actual lake swell without accessing scene depth.
// The underlying lake plane uses interpolated vertices, so spray starts a few mm above it.
float rain_swell84(vec2 p) {
	vec2 v = p / liquid.z;
	if (liquid.y > .5) {
		float flow = liquid.x >= 0. ? liquid.x : air.x * (.72 + .95 * air.w);
		vec3 phase = v.x*vec3(.743,.318,1.039) + v.y*vec3(.213,-.819,.589) - flow*vec3(1.169,1.386,1.782);
		return dot(sin(phase), vec3(.506,.302,.192)) * (.021 + .116 * air.w + .03 * liquid.w) * liquid.z;
	}
	float t = air.x * 1.07 + air.w * .39;
	float h = sin(v.x*1.72-t*1.35+sin(.98*v.y))*.53 + sin(v.x*.83+v.y*2.53-t*1.77)*.29 + cos(v.y*.71+v.x*3.6-t*2.31)*.18;
	return h * (.021 + air.w * .147) * liquid.z;
}
// Recycle a rectangular grid only at its feathered outer edge. All phases and
// velocities derive from the world cell, never from the recycled instance index.
vec4 rain_cell84(int id, vec3 eye, vec3 ray, out float fade) {
	float dip = max(.14, -ray.y);
	float reach = clamp(eye.y / dip, 4., 67.);
	vec2 focus = eye.xz + ray.xz * reach;
	reach = clamp((eye.y - max(.0, rain_land84(focus))) / dip, 3.8, 67.);
	focus = (eye.xz + ray.xz * reach) / RAIN_PITCH;
	float width = float(wet_rows);
	vec2 slot = vec2(float(id % wet_rows), float(id / wet_rows));
	vec2 cell = floor(focus) + slot - floor(width*.5);
	vec2 edge = abs(cell + .5 - focus) / width;
	fade = (1. - smoothstep(.375, .477, max(edge.x,edge.y))) * step(slot.y, width - .5);
	return rain_strike84(cell, air.x);
}
