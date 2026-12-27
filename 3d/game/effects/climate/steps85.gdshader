shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "res://effects/climate/rain_path84.gdshaderinc"

uniform float step_time = 0.;
uniform sampler2D sight : hint_default_white, filter_linear, repeat_disable;
uniform vec2 extent = vec2(1.);
// Shallow channels have a level surface. In this mode sight carries the
// channel mask (ground shadow, depth, flow) instead of the campaign fog grid.
uniform vec4 channel_uv = vec4(.0);
uniform float channel_y = .009;
varying vec4 scatter;
varying vec2 rim;

// World positions are sampled against the same metre grid and wave phase as
// slant rain. No screen-space history to slide when the camera tracks a runner.
void vertex(){
	float age = step_time - INSTANCE_CUSTOM.x;
	float kind = floor(INSTANCE_CUSTOM.y);
	float film = fract(INSTANCE_CUSTOM.y) * 4.;
	float load = INSTANCE_CUSTOM.z;
	float salt = INSTANCE_CUSTOM.w;
	vec3 root = MODEL_MATRIX[3].xyz;
	float depth = length(CAMERA_POSITION_WORLD-root);
	float gain = smoothstep(.0,.023,age)*(1.-smoothstep(22.,39.,depth))*film;
	scatter = vec4(.0);
	rim = vec2(.0);
	if (age < .0 || age >= .635 || gain <= .0) {
		VERTEX = vec3(.0);
	} else {
		bool channel = channel_uv.z > .0;
		float bed = channel ? channel_y : rain_land84(root.xz);
		float lake = lake_present && bed < .21 ? rain_swell84(root.xz) : -1024.;
		bool water = bed < lake;
		bool grass = kind > 2.5;
		bool stone = abs(kind-1.) < .5;
		bool shoal = water || abs(kind-2.) < .5;
		float base = max(lake, bed);
		if (!channel) {
			gain *= 1. - smoothstep(.015,.129,rain_roof84(root.xz)-base);
			gain *= smoothstep(.60,.97,textureLod(sight, root.xz / extent, .0).r);
		}
		gain *= 1. - smoothstep(.32,.61,abs(root.y-base));
		float mass = load * (shoal ? 1.13 : (grass ? .68 : .94));
		vec2 radial = UV2;
		float slant = .67*salt;
		radial = mat2(vec2(cos(slant),sin(slant)),vec2(-sin(slant),cos(slant)))*radial;
		float wake = 1. - .32*radial.y;
		vec3 sun = vec3(.88,.957,.992)*(1.-.74*air.y);
		vec3 dirt = (grass ? vec3(.142,.133,.061) : vec3(.21,.129,.070))*(1.-.69*air.y);
		if (UV.x > 1.5) {
			float seed = fract(salt * 5.42 + UV.y * .3179);
			float life = max(.0,age-.029*seed);
			float rise = sqrt(mass)*(.495+seed*.91)*(shoal?1.37:(stone?1.19:.86));
			float height = life*(rise-4.905*life);
			float h = max(.0,height);
			vec2 planar = radial * (.054+mass*wake*life*(.594+.675*seed));
			planar.y -= life*(.17+.18*load);
			vec3 point = vec3(planar.x,base-root.y+.011+h,planar.y);
			vec2 world = root.xz + (mat3(MODEL_MATRIX) * point).xz;
			float floor_y = channel ? channel_y : rain_land84(world);
			if (lake_present && floor_y<.16) floor_y = max(floor_y,rain_swell84(world));
			float screen_min = depth * 1.73 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
			float radius = max((.008+.008*seed)*sqrt(mass),screen_min);
			float exposed = smoothstep(-.006,.015,base+height-floor_y);
			vec3 bead = VERTEX;
			vec3 travel = vec3(radial.x*.35,rise-9.81*life,radial.y*.35-.23);
			bead += travel*bead.y*.78;
			float glint = .72 + .31*bead.y + .24*bead.x;
			// Use the undeformed bead for the specular tint. The stretched base
			// of a fast droplet otherwise turns black against the dark stream.
			if (channel) {
				glint = .637 + .226*VERTEX.y + .142*VERTEX.x;
				gain *= smoothstep(.0,.046,life)*.846;
			}
			bool earth = !stone && !shoal && seed < .56;
			VERTEX = point + bead*radius*exposed;
			scatter = vec4((earth?dirt:sun)*glint, gain*exposed*(earth?.86:.84));
		} else {
			float wave = UV.x;
			float edge = UV.y;
			float delay = wave * (shoal?.137:.047);
			float phase = max(.0,age-delay);
			float t = phase / (shoal?.49:(stone?.31:.249));
			float band = smoothstep(.0,.021,phase)*(1.-smoothstep(.23,1.,t));
			float broken = sin(6.2*radial.x+salt*9.7)*sin(7.1*radial.y-salt*2.1);
			float width = mix(.043,.016,wave) * sqrt(mass);
			float spread = 1.-pow(max(.0,1.-t),1.58);
			float radius = .071 + spread * (shoal?.37:.201)*mass;
			radius += .028*broken*(shoal?.4:1.);
			if (channel) radius += .022*broken*spread;
			vec2 planar = radial*(radius+width*edge)*vec2(.84,1.03) - vec2(.0,.053*spread*load);
			vec2 world = root.xz+(mat3(MODEL_MATRIX)*vec3(planar.x,.0,planar.y)).xz;
			float y = channel ? channel_y : rain_land84(world);
			if (lake_present && y<.16) y = max(y,rain_swell84(world));
			float crown = (.023+.042*max(.0,broken))*mass*edge*band*(1.-wave);
			VERTEX = vec3(planar.x,y-root.y+.009+crown,planar.y);
			rim = vec2(1.,edge);
			vec3 hue = shoal || stone ? sun : mix(dirt,sun,grass?.27:.481);
			float clear = .63+.34*radial.x-.17*radial.y;
			float gap = smoothstep(-.91,-.16,broken+.16*radial.x+wave*.22);
			if (channel) {
				vec2 bank = textureLod(sight, (world-channel_uv.xy)*channel_uv.zw, .0).gb;
				// Break the trailing crest on the same stones, banks and bridge decks as the water.
				gap *= smoothstep(.542,.728,bank.y)*(1.-smoothstep(.12,.296,bank.x));
				gap *= .78*(.67+.33*smoothstep(-.4,.25,broken));
				hue *= vec3(.76,.93,.929);
			}
			scatter = vec4(hue*clear,gain*band*gap*(.68-.27*wave)*(grass?.53:1.));
		}
	}
}

void fragment(){
	ALBEDO = scatter.rgb;
	ALPHA = scatter.a * (1.-rim.x*abs(2.*rim.y-1.)*.59);
}
