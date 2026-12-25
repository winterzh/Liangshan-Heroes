shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "res://effects/climate/rain_path84.gdshaderinc"

varying vec4 spray;
varying vec2 lip_edge;
void vertex() {
	float fade = 0.;
	lip_edge = vec2(.0);
	vec4 hit = rain_cell84(INSTANCE_ID, CAMERA_POSITION_WORLD, -INV_VIEW_MATRIX[2].xyz, fade);
	// Collapse inactive lips to a degenerate strip. No alpha-tested overdraw.
	if (hit.z < .0 || hit.z > .175 || fade <= .0) {
		VERTEX = vec3(hit.x, .0, hit.y);
		spray = vec4(.0);
	} else {
		float y = rain_land84(hit.xy);
		float surface = lake_present && y < .16 ? rain_swell84(hit.xy) : -1024.;
		bool water = y < surface;
		y = max(y, surface);
		float t = hit.z / (water ? .175 : .142);
		float salt = fract(hit.w * 4.2);
		float spin = hit.w * 11.27;
		vec2 radial = mat2(vec2(cos(spin), sin(spin)),vec2(-sin(spin),cos(spin))) * VERTEX.xz;
		float depth = length(CAMERA_POSITION_WORLD - vec3(hit.x,y,hit.y));
		fade *= (1. - smoothstep(23., 64., depth)) * smoothstep(.0,.051,t) * (1. - smoothstep(.45, 1., t));
		fade *= 1. - smoothstep(.0, .135, rain_roof84(hit.xy) - y);
		float mass = .71 + salt*.29;
		vec2 drift = vec2(.041, .016) * t * air.w;
		float glint = .63 + .55 * dot(radial, vec2(.69,.72));
		if (VERTEX.y > 1.) {
			// Lift from the rim, with a small strand of spray peeling away in the wind.
			float dt = max(.0,hit.z-.014);
			float speed = VERTEX.y * mass;
			vec2 p = hit.xy + drift + radial * (.023 + dt * (.58 * speed + .244));
			float h = dt * ((water ? 1.21 : .91) * speed - 4.905 * dt);
			vec3 point = vec3(p.x,y+.009+h,p.y);
			float radius = max(.008 * speed, depth * 1.65 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y));
			VERTEX = point + (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y * 1.23) * radius;
			lip_edge = vec2(-1.,.0);
			spray = vec4(vec3(.81,.915,.958)*(1.-.78*air.y), fade*air.z*(.71+.37*glint)*smoothstep(.0,.016,dt));
		} else {
			float lip = UV.y;
			float reach = mix(.012, water ? .121 : .096, t);
			float spread = reach * (.685 + .39 * lip) * (.885 + .178 * salt);
			float tooth = VERTEX.y;
			float spikes = .215 + tooth * (.585 + .453 * salt);
			float lift = 4. * t * (1. - t) * (water ? .053 : .031) * spikes;
			vec2 at = hit.xy + radial * spread + drift;
			float land = water ? y : rain_land84(at);
			vec3 tint = water ? vec3(.544,.719,.768) : mix(vec3(.182,.143,.115),vec3(.785,.825,.78),lip);
			float weight = (.38 + .53 * tooth + .35 * glint) * fade * air.z;
			lip_edge = vec2(tooth, t);
			spray = vec4(tint * (1. - .72 * air.y), weight);
			VERTEX = vec3(at.x,land + .006 + lift * lip,at.y);
		}
	}
}

void fragment() {
	ALBEDO = spray.rgb;
	// The expanding film tears first between the teeth. Only its thin wet rim
	// catches the sky; no opaque polygonal wall should remain in a close view.
	float bead = 1. - smoothstep(.12,.74,length(UV + vec2(.0,.23)));
	float rim = smoothstep(.65,.933,UV.y) * (1. - smoothstep(.96,1.,UV.y));
	float tears = smoothstep(.02,.48,lip_edge.x - lip_edge.y*.245);
	float sheet = (rim*.81 + .222) * tears + .182*(1.-UV.y);
	ALPHA = clamp(spray.a * (lip_edge.x < .0 ? bead : sheet), .0, .78);
}
