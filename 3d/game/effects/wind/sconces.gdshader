shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;

// Bluish threads of smoke from the six incense tips. The surrounding air drives every curl.
uniform sampler2D eddy : filter_linear_mipmap, repeat_enable;
uniform float seconds = 0.;
uniform float wind = 0.;
uniform float sight = 1.;
varying vec3 plume;

void vertex(){
	plume = COLOR.rgb;
	if(COLOR.g < .78){
		float key = COLOR.r;
		float v = UV.y;
		float gust = clamp(wind,0.,1.);
		float u = seconds * (1.04 + .21*key);
		float flutter = sin(u * 7.4 - v * 5.63 + key * 12.23);
		float curl = sin(13.2 * u - v*7.16 + 4.87*key);
		float weight = v * (.27 + .73*v) * .765;
		vec2 drift = vec2(.94,.31)*(.072 + .53 * gust);
		vec2 flicker = vec2(.102 * flutter + .043*curl,.066 * sin(u*8.4 - v*6.34 + COLOR.b*9.8));
		VERTEX.xz += weight * (drift + flicker);
		VERTEX.y += weight * (.079*flutter + .042*curl - .257*gust - .031);
	}
}
void fragment(){
	if(plume.g > .78){
		ALBEDO = vec3(2.32,.287,.057)*sight;
		ALPHA = .9;
	} else {
		float speed = seconds * (1.04 + .21*plume.r);
		float v = UV.y;
		float face = abs(dot(NORMAL,VIEW));
		vec2 uv = vec2(UV.x + plume.b*.84 + plume.r * 3.41,v*.58 - speed*.39);
		vec3 warp = texture(eddy,uv + vec2(0.,.0741*speed + plume.r)).rgb;
		vec3 plume_flow = texture(eddy,vec2(uv.x,uv.y*1.2) + warp.rg*.14).rgb;
		float body = .4 * warp.r + .6 * plume_flow.g;
		float fade = smoothstep(.004,.19,v)*(1.-smoothstep(.43,.995,v));
		ALBEDO = mix(vec3(.263,.281,.284),vec3(.805,.77,.691),.39*body+.57);
		ALPHA = smoothstep(.22,.82,body) * fade * .238 * smoothstep(.01,.63,face) * sight;
	}
}
