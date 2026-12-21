shader_type particles;
render_mode disable_force, disable_velocity;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 center;
uniform float floor_y;
uniform float radius;
uniform float period;
uniform float power;
uniform float wind;
uniform float night;

float dice(float seed) { return fract(sin(seed*.19279+.31)*21396.64); }

void process() {
	float i=float(INDEX);
	float k=dice(i*.71);
	float speed=12.6+7.16*k;
	float timing=period+5.35*dice(i+124.27);
	float life=8.01/speed+.129;
	float key=i+floor(timing/life)*.38;
	float t=mod(timing,life);
	float angle=6.283185*dice(key*.873);
	float r=sqrt(dice(key*.377));
	vec2 target=vec2(cos(angle),sin(angle))*r*radius;
	vec2 world=center+target;
	float ground=max(.0,textureLod(terrain,(world+.5)/121.,.0).r);
	float seen=textureLod(sight,world/120.,.0).r;
	float spark=dice(key*2.137);
	float altitude=8.01-t*speed;
	float slant=.149+.129*wind+.11*(spark-.5)+.047*sin(period*2.1+target.y*1.11);
	vec3 velocity=vec3(slant,-1.,-.066)*speed;
	vec2 offset=target-altitude*vec2(slant,-.066);
	float width=.0033+.0071*pow(spark,2.);
	float opacity=(.173+.511*k)*power*(1.-smoothstep(6.44,8.,altitude));
	vec3 shade=mix(vec3(.046,.065,.084),vec3(.74,.89,.946),spark);
	if(altitude<.0) {
		float u=(t-8.01/speed);
		velocity=vec3(cos(angle)*.46,.74-11.3*u,sin(angle)*.49);
		altitude=.013+u*(.74-5.65*u);
		offset=target+velocity.xz*u;
		opacity*=(1.-smoothstep(.047,.128,u));
		width*=1.54;
		shade=vec3(.647,.718,.76);
	}
	opacity*=smoothstep(.53,.94,seen)*(1.-smoothstep(.897,1.,r));
	TRANSFORM[3]=vec4(offset.x,ground+altitude-floor_y,offset.y,1.);
	CUSTOM=vec4(velocity,width);
	COLOR=vec4(shade*(1.-.53*night),opacity);
}
