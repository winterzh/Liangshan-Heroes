shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_back;

// One slanted volume per brazier. Samples follow the eye ray, so a flame keeps
// its depth when the camera circles it or looks straight down on the altar.
uniform sampler2D eddy : filter_linear_mipmap, repeat_enable;
uniform float seconds = 0.;
uniform float wind = 0.;
uniform float sight = 1.;
uniform int quality = 1;
// Editor fire baskets share this flame with the altar. Their scale, exposure
// and view of the fog texture are per hearth. Altar lights retain their sight input.
uniform bool street_fire = false;
uniform sampler2D visible_ground : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 map_extent = vec2(1.);
varying float lit;
varying float range_m;
varying vec3 entry;
varying vec3 eye;
varying float key;
const vec3 half_box = vec3(.32,.56,.32);

void vertex(){
	key = INSTANCE_CUSTOM.r;
	float gust = min(wind,1.);
	float droop = .96 - .24*gust;
	vec2 lean = vec2(.95,.29)*(.053+.638*gust);
	entry = VERTEX + vec3(0.,.525,0.);
	VERTEX = entry;
	VERTEX.xz += entry.y * lean;
	VERTEX.y *= droop;
	eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	range_m = length(eye);
	lit = sight;
	if (street_fire) {
		// Upright, uniformly scaled world-axis volumes, even on rotated posts.
		eye /= max(.001,length(MODEL_MATRIX[1].xyz));
		float visible = textureLod(visible_ground,MODEL_MATRIX[3].xz/map_extent,0.).r;
		lit *= smoothstep(.56,.83,visible);
		if (lit < .0001 || range_m > 58.) { VERTEX = vec3(0.); }
	}
	eye.y /= droop;
	eye.xz -= eye.y * lean;
}

vec3 ember(float k) {
	vec3 scarlet = vec3(1.43,.048,.003);
	vec3 orange = vec3(3.28,.617,.054);
	vec3 gold = vec3(6.12,2.48,.46);
	return mix(mix(scarlet,orange,smoothstep(.17,.68,k)),gold,smoothstep(.61,1.,k));
}

void fragment(){
	vec3 ray = normalize(entry-eye);
	vec3 chord = (sign(ray)*half_box - (entry-vec3(0.,.525,0.))) / (ray + vec3(.000001));
	float dist = min(chord.x,min(chord.y,chord.z));
	float camera = street_fire ? range_m : length(eye);
	int n = quality >= 2 ? 18 : (quality>=1 ? 13 : 8);
	if (camera>15.) {n = 7;}
	float span = max(0.,dist) / float(n);
	float elapsed = seconds * (1.04 + key*.21);
	float time = elapsed * 1.14 + key*7.2;
	float gust = clamp(wind,0.,1.);
	float inc = .058*sin(elapsed*9.4 + key*12.23) + .037*sin(elapsed*17.2+4.87*key);
	float jitter = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
	vec3 q = entry + ray * span * (.24 + .52*jitter);
	float opacity = 0.;
	vec3 light = vec3(0.);
	float lod = clamp(.14 * camera - .23,.18,2.6);
	for(int i=0;i<n;i++){
		float h = max(0.,q.y);
		float y = h * (.99 - inc - .093*gust);
		vec2 r = q.xz;
		vec2 curl = sin(vec2(time*6.34-y*7.1,time*10.38-y*8.53+key*2.6));
		r -= curl * (.018+.063*y)*smoothstep(.0,.63,y);
		vec2 a = vec2(r.x*1.71 + r.y*.37 + key*3.81,y*.795 - time*.873 - r.y*.21);
		vec2 b = vec2(r.y*2.13 - r.x*1.06 + key*4.6,y*1.34 - time*1.18 + r.x*.61);
		vec3 w = textureLod(eddy,a,lod).rgb;
		vec3 v = textureLod(eddy,b + .12*(w.rg-.5),lod+.36).rgb;
		float grain = .46*w.r + .34*v.g + .20*w.b;
		r += (.036+.097*y)*(w.gb + v.br - 1.);
		float radius = length(r);
		float plume = max(.014,.157 - .13*y);
		float blade = 1. - radius / plume;
		vec2 fork = vec2(.086,-.081) * (1.-.48*y) + .078*(v.gb-.5);
		float twigs = 1. - min(length(r-fork),length(r+fork)) / (.076-.036*y) - .93*y;
		float flame = max(blade,twigs) + (1.92+1.03*y)*(grain-.50) - .88*y*y;
		float fire = smoothstep(.07,.72,flame) * (1.-smoothstep(.38,.86,y));
		float veil = smoothstep(.21,.58,y) * (1.-smoothstep(.55,1.06,y));
		float smoke = smoothstep(.32,.74,grain) * (1.-smoothstep(.074,.259,radius)) * veil;
		float thermal = clamp(.17+.8*flame + .056*w.g - .63*y,.0,1.);
		vec3 color = mix(vec3(.164,.136,.103),ember(thermal),smoothstep(0.,.15,fire));
		float breadth = smoothstep(-.012,.065,q.y);
		float sigma = 17.9*fire*breadth + 1.28*smoke;
		float visibility = (1.-exp(-sigma*span))*(1.-opacity);
		light += visibility*color;
		opacity += visibility;
		q += ray*span;
	}
	ALBEDO = light / max(.0001,opacity);
	ALPHA = opacity * smoothstep(.36,1.,camera)*(1.-smoothstep(42.,57.,camera))*lit;
}
