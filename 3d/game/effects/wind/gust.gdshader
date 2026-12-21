shader_type particles;
render_mode disable_force, disable_velocity;

// Analytic trajectories indexed by a stable particle id. No frame history or time step.
// Seeking backwards in the gallery and restoring a battle share this exact phase.
uniform float phase = 0.;
uniform float force = 0.;
uniform float reach = 1.;
uniform bool maple = false;
uniform bool hearths = false;

float noise(float v) {
	vec3 q = fract(vec3(v,v,v) * vec3(.1031,.1030,.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.x + q.y) * q.z);
}

void process(){
	float id = float(INDEX) + (maple?17.2:53.6);
	float a = noise(id + 1.103);
	float b = noise(id + 11.05);
	float c = noise(id + 14.78);
	float d = noise(id + 7.27);
	float e = noise(id + 3.5);
	float delay = a * (maple ? .96 : 1.19);
	float age = max(0., phase - delay);
	float span = maple ? (1.04 + .72 * b) : (.48 + .91*b);
	float u = min(age/span,1.);
	float density = smoothstep(.006,.161,u) * (1. - smoothstep(.74,.995,u));
	float spin = (maple ? 2.12 : 3.3) + d * 1.71;
	float turn = (b*6.28319 + c*2.34) + spin * age + .24*age*age;
	vec2 radial = vec2(cos(turn),sin(turn));
	float r = (maple ? .93 : .63) + .72 * e + .83 * u + .13*sin(u*7.+a*3.14);
	float gust = max(phase - 1.34,0.);
	vec2 drift = vec2(.961,.278) * gust * gust * (1.64 + e*2.65);
	vec2 xz = radial * r * reach + drift;
	float rise = (maple ? .57 + 1.86*c : .22 + 2.45*c*c);
	float h = .061 + rise*(1.52*u-.91*u*u) + .076*sin(5.6*u+e*5.9)*u;
	h += (maple ? (.29+.68*d) * sin(3.04*u) : .67*d*u);
	h += age*.063*sin(12.7*u + d * 5.);
	vec3 at = vec3(xz.x,h,xz.y);
	bool ember = hearths && (int(INDEX)%4==0);
	if(ember){
		int pot = int(INDEX)/4;
		float w = fract(a + phase * (.85+.52*c));
		float ember_age = smoothstep(.0,.77,w);
		float lift = w*(.31+d*.62);
		float push = w*w*(.42+.78*e) + w*(.18+.37*d);
		vec3 smoke = vec3(push + .078*sin(9.42*w + e),lift,.29*push+.163*(b-.5));
		at = vec3(pot%2==0?-1.99:1.99,1.48,pot%4<2?-1.76:1.76) + smoke;
		density = ember_age*(1.-smoothstep(.57,1.,w));
		turn = -1.26;
	}
	float pitch = d * 4.3 + age * (3.38 + b*7.22);
	float yaw = turn + age * (2.84 + c*3.38);
	float roll = (e-.5)*2.6 + .82 * sin(5.*age + c*3.7);
	vec3 long_axis = vec3(cos(yaw)*cos(roll),sin(roll),sin(yaw)*cos(roll));
	vec3 short_axis = vec3(-sin(yaw),0.,cos(yaw));
	vec3 side = short_axis * cos(pitch) + cross(short_axis,long_axis) * sin(pitch);
	float extent = maple ? .46 + .73 * a : .72 + .53 * d;
	TRANSFORM = mat4(vec4(side*extent,0.),vec4(long_axis*extent,0.),
		vec4(cross(side,long_axis)*extent,0.),vec4(at,1.));
	CUSTOM = vec4(ember?-a:a,c,turn,density * force);
	COLOR = vec4(1.);
}
