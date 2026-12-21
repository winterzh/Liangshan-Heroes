shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;

// The ascending arcs are curved, banked surfaces exported from Blender.
// UV.x runs from root to tip. Alpha comes from strata of animated, eroded vapour.
uniform sampler2D eddy : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.;
uniform float force = 0.;
uniform float lift = 0.;
uniform float reach = 1.;
uniform float impulse = 0.;
varying vec3 pigment;
varying float visibility;

void vertex(){
	float seed = COLOR.r;
	float upper = step(.69, COLOR.g);
	float ground = 1. - step(.31, COLOR.g);
	float elevation = lift * (.77 + .21 * sin(phase * 3.4 + seed * 2.1));
	float turn = phase * (1.12 + .32 * seed) + 1.68 * phase * lift - .57 * upper;
	turn += .13 * sin(UV.x * 8.6 - phase * 3.7 + 12. * seed);
	vec2 arc = VERTEX.xz;
	vec3 p = VERTEX;
	p.xz = vec2(cos(turn)*arc.x - sin(turn)*arc.y, sin(turn)*arc.x + cos(turn)*arc.y);
	p.xz *= (.71 + .31 * lift + .054 * sin(phase * 6.3 + seed * 8.4)) * reach;
	p.y *= .26 + elevation;
	p.y += .144 * lift + .074 * sin(UV.x * 14.3 - phase * 6.2 + seed * 8.5);
	p.y -= ground * .14 * lift;
	p.xz += vec2(.962,.274) * (max(0., phase-1.34) * max(0., phase-1.34)) * (1.63 + seed + 1.98 * upper);
	// Preserve the open space in front of the eyes and sleeves at every yaw.
	vec3 world = mat3(MODEL_MATRIX) * p;
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec2 forward = normalize(eye.xz + vec2(.0001));
	float lateral = abs(dot(world.xz, vec2(-forward.y, forward.x)));
	float overlap = smoothstep(-.16,.34,dot(forward,world.xz)) * (1. - smoothstep(.51,1.27,lateral));
	overlap *= smoothstep(.2,1.15,p.y) * (1. - smoothstep(1.99,2.58,p.y));
	visibility = (1. - overlap * .96) * smoothstep(.44,1.24,length(world-eye)) * smoothstep(-.025,.101,p.y);
	pigment = COLOR.rgb;
	VERTEX = p;
}

void fragment(){
	float seed = pigment.r;
	float high = step(.69, pigment.g);
	float dust = 1. - step(.31, pigment.g);
	vec2 st = UV;
	float flow = phase * (.67 + seed * .26);
	vec2 uv = vec2(st.x - flow,st.y * .32) + seed * 5.648;
	vec3 base = texture(eddy,uv * vec2(.83,.76) + vec2(.19 * flow,seed)).rgb;
	float warp = (base.r - .5) * .41 + (base.g - .5) * .19;
	float offset = st.y - .5 + warp;
	vec2 stripe = vec2(st.x * 1.31 - flow * 1.4,offset * .69);
	vec3 fibres = texture(eddy,stripe + vec2(seed*6.7,-.043*phase)).rgb;
	vec3 flake = texture(eddy,stripe * vec2(1.83,3.7) + vec2(.37*phase,seed)).rgb;
	float end = smoothstep(.0,.31,st.x) * (1.-smoothstep(.6,1.,st.x));
	float fray = (1. - smoothstep(.275,.5,abs(st.y-.5))) * end;
	float cover = smoothstep(.0,.25,lift * 1.32 - st.x * .93 + .07);
	float density = .58*base.g + .53*fibres.r + .36*flake.b - .236;
	float haze = smoothstep(.19,.76,density - abs(offset) * .48);
	float width = fwidth(offset) + .0043;
	float thread = 1. - smoothstep(.0,width*1.22+seed*.011,abs(offset));
	float strand = 1. - smoothstep(.0,width+.014,abs(offset - .084 - .047 * fibres.g));
	float wisps = smoothstep(.32,.85,flake.g*.65 + fibres.g*.35) * haze;
	float trim = (thread + strand * .47) * smoothstep(.31,.77,base.r + .39 * fibres.b - .23*flake.r);
	trim *= (1. - dust*.77);
	vec3 cool = mix(vec3(.142,.284,.341),vec3(.72,.851,.883),fibres.r);
	vec3 amber = vec3(.74,.55,.316) * (.73 + .57 * flake.b);
	vec3 body = mix(cool,amber,dust*.79);
	vec3 shine = mix(vec3(1.,1.32,1.43),vec3(1.67,1.17,.54),seed*.29+dust*.49);
	ALBEDO = mix(body,shine,min(1.,trim*1.57+wisps*.39)) * (1. + impulse * .42);
	float opacity = haze*(.231 + .127*dust) + .26*wisps + (.36 + .22*impulse)*trim;
	float erode = smoothstep(.057,.49,flake.r+.37*fibres.g-.17);
	ALPHA = min(.68,opacity) * cover * fray * force * visibility * pigment.b * (1. - .12 * high)*(.21+.79*erode);
}
