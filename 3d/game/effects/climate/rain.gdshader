shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "res://effects/climate/rain_path84.gdshaderinc"
varying vec4 tint;

void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float speed=8.3+4.4*seed.a;
	float slant=.13+.15*air.w+.082*seed.b+.036*sin(air.x*2.1+seed.y*9.);
	vec3 course=vec3(slant,-1.,.061+.081*(seed.r-.5));
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 forward=-INV_VIEW_MATRIX[2].xyz;
	vec3 at;
	float fade=1.;
	bool splash=false;
	if (INSTANCE_ID%2==0) {
		vec4 hit = rain_cell84(INSTANCE_ID / 2, eye, forward, fade);
		float base = rain_land84(hit.xy);
		float water_y = lake_present && base < .16 ? rain_swell84(hit.xy) : -1024.;
		bool water = water_y > base;
		float ground = max(base, water_y);
		float high = -hit.z * hit.w;
		float salt = fract(hit.w * 1.697);
		speed = hit.w;
		course = vec3(.14 + .14 * air.w + .057 * salt, -1., .026 + .094 * fract(hit.w * 4.73));
		at = vec3(hit.x, ground, hit.y) - course * high;
		fade *= 1. - smoothstep(7.6, RAIN_AIR, high);
		if (hit.z >= 0.) {
			splash = true;
			float t = hit.z;
			float v = water ? 1.16 + .22 * salt : .69 + .29 * salt;
			float direction = hit.w * 13.73;
			vec2 scatter = vec2(cos(direction),sin(direction)) * (.397 + .301 * salt);
			at = vec3(hit.x,ground + .012 + t * (v - 4.905*t),hit.y);
			at.xz += (scatter + course.xz * .43) * t;
			course = vec3(scatter.x,v - 9.81*t,scatter.y);
			fade *= 1. - smoothstep(v*.084, v*.20, t);
		}
	} else {
		// Two overlapping volumes keep overhead and near-ground views continuous.
		float side=INSTANCE_ID%4==1 ? 11. : 34.;
		vec3 centre=eye+forward*side*.36;
		vec3 velocity=vec3(.209+.122*seed.b,-1.,.068)*speed;
		vec3 cell=fract(seed.rgb+(air.x*velocity-centre)/side+.5)-.5;
		at=centre+cell*side;
		fade=1.-smoothstep(.39,.5,max(max(abs(cell.x),abs(cell.z)),abs(cell.y)));
		// The airborne fill cannot descend through the lake plane or the hillside.
		float floor_y = rain_land84(at.xz);
		if (lake_present) floor_y = max(.0, floor_y);
		fade *= smoothstep(floor_y + .13, floor_y + .43, at.y);
	}
	fade *= smoothstep(-.025, .116, at.y - rain_roof84(at.xz));
	vec3 view=(VIEW_MATRIX*vec4(at,1.)).xyz;
	vec3 axis=mat3(VIEW_MATRIX)*course;
	vec2 across=vec2(axis.y,-axis.x)/max(.0001,length(axis.xy));
	float depth=max(.01,-view.z);
	float pixel=2.*depth/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	float size=splash ? .012 : .003+.004*seed.a;
	float width=max(size,pixel*1.24);
	float trace=splash ? .019 : min(.0098*speed,.024*depth);
	vec2 uv=UV*2.-1.;
	view+=axis*(uv.y*trace);
	view.xy+=across*uv.x*width;
	VERTEX=(INV_VIEW_MATRIX*vec4(view,1.)).xyz;
	// The tips fade in the fragment shader. A minimum footprint stabilises thin streaks.
	float light=.19+.81*fract(seed.b*4.43+seed.a*1.59);
	vec3 tone=mix(vec3(.066,.09,.11),vec3(.62,.78,.82),light)*(1.-.71*air.y);
	float opacity=fade*air.z*smoothstep(.9,2.82,depth)*(1.-smoothstep(20.,splash ? 65. : 54.,depth));
	opacity*=.33+.67*min(1.,size/width);
	if (splash) {
		tone = vec3(.74,.86,.94) * (1. - .69*air.y);
		opacity *= 1.78;
	}
	tint=vec4(tone,opacity*(.142+.235*seed.a));
}

void fragment() {
	vec2 uv=UV*2.-1.;
	float body=(1.-smoothstep(0.,1.,abs(uv.x)))*(1.-smoothstep(.17,1.,abs(uv.y)));
	ALBEDO=tint.rgb;
	ALPHA=tint.a*body*(.81+.19*uv.y);
}
