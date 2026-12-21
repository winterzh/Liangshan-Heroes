shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"

uniform sampler2D soil : filter_nearest, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D sight : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D foundations : filter_linear, repeat_disable, hint_default_black;
uniform vec2 extent;
uniform float fade_end = 18.;
uniform float rain;
varying vec3 ground_point;
varying vec3 face_up;
varying vec3 surface_values;

// Same diagonal as the ground's metre grid. Each leaf point, including
// either end of a bent stem straddling a seam, follows its own triangle.
vec3 bed_and_gradient(vec2 point) {
	ivec2 last = textureSize(soil, 0) - ivec2(1);
	vec2 p = clamp(point, vec2(0.), vec2(last));
	ivec2 cell = min(ivec2(p), last - ivec2(1));
	vec2 d = p - vec2(cell);
	bool upper = d.x + d.y > 1.;
	float a = texelFetch(soil, cell + (upper ? ivec2(1) : ivec2(0)), 0).r;
	float b = texelFetch(soil, cell + ivec2(1,0), 0).r;
	float c = texelFetch(soil, cell + ivec2(0,1), 0).r;
	vec2 grade = upper ? vec2(a-c, a-b) : vec2(b-a, c-a);
	return vec3(a + dot(grade, upper ? d - 1. : d), grade);
}

void vertex() {
	// Each patch has only a translation. UV2 is a shared local pivot, UV.y
	// the authored vertical relief, including the buried part of each rock.
	vec3 offset = MODEL_MATRIX[3].xyz;
	vec3 root = vec3(UV2.x, VERTEX.y - UV.y, UV2.y);
	vec3 world = root + offset;
	float range_m = distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, world);
	if (range_m >= fade_end) {
		VERTEX = root;
		face_up = NORMAL;
		surface_values = vec3(1., 1., 0.);
	} else {
		vec2 seed = fract(vec2(dot(world.xz,vec2(13.23,-27.73)),dot(world.xz,vec2(-5.49,9.31))));
		float reach = fade_end * (.874 + .126 * seed.x);
		float remain = 1. - smoothstep(reach*.741, reach, range_m);
		// The same revealed foundations texture used by the terrain, including
		// its empty state. Hidden structures cannot clear patches through fog.
		float built = textureLod(foundations, world.xz/extent, 0.).r;
		remain *= 1. - smoothstep(.057, .293, built);
		VERTEX.xz = mix(root.xz, VERTEX.xz, remain);
		vec3 bed = bed_and_gradient(VERTEX.xz + offset.xz);
		VERTEX.y = bed.x - offset.y + UV.y*remain;
		vec3 n = NORMAL;
		n.xz -= bed.yz * n.y;
		face_up = normalize(n);
		float damp = min(1., .392*(1. - smoothstep(.082,.348,bed.x)) + rain*(.713 + .224*seed.y));
		vec3 temperature = mix(vec3(.875,.967,1.083),vec3(1.089,1.016,.875),seed.x);
		// The lowest few millimetres pick up moist fines. Use the relief
		// before the distance fade so hues stay stable through a dolly.
		float raised = smoothstep(-.001, .013, UV.y);
		COLOR.rgb *= temperature * (.803 + .328*seed.y) * (1. - .226*damp) * (.791 + .209*raised);
		// Distant pieces become sub-pixel before they retire. Broader specular
		// lobes keep wet gravel from scintillating during a camera move.
		float roughness = max(UV.x - .221*damp, mix(.34,.738,smoothstep(7.,19.,range_m)));
		surface_values = vec3(roughness, COLOR.a*(.771 + .229*raised), damp);
	}
	ground_point = VERTEX + offset;
}

#include "res://shaders/sunlight79.gdshaderinc"
void fragment() {
	float visible = texture(sight, ground_point.xz / extent).r;
	// Shared with the soil. Small clay deposits follow the world grain
	// instead of repeating in the same place on every copy of a fragment.
	vec3 dust = texture(grain, ground_point.xz*1.48 + vec2(.47,.29)*ground_point.y).rgb - .5;
	vec3 n = face_up + vec3(dust.g,0.,dust.b)*.115;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	vec3 tint = COLOR.rgb * surface_daylight(ground_point) * mix(.683, 1., surface_values.y);
	tint *= 1. + dot(dust,vec3(.19,.18,.25));
	// Match the cool, low-chroma ground in unrevealed cells. In particular a
	// completely hidden fleck receives the exact same haze as the soil below.
	float grey = dot(tint,vec3(.231,.635,.134));
	ALBEDO = mix(vec3(.83,.97,1.102)*grey, tint, visible) * visible;
	EMISSION = vec3(.006,.013,.021)*(1. - visible);
	AO = surface_values.y;
	AO_LIGHT_AFFECT = .183;
	ROUGHNESS = mix(1., clamp(surface_values.x + .136*dust.g, .34, .97), visible);
	SPECULAR = visible * (.271 + .069*(1.-surface_values.x) + .047*surface_values.z);
	RECEIVE_SUN(ground_point);
}
