shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// UV2.x 依次为盖、两根托梁、五根底板和八段桶壁。同一片上的每个顶点使用同一组刚体参数。
uniform sampler2D timber : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pine : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 sawn;
varying flat float strike;

vec3 swing(vec3 v, vec3 axis, float a) {
	float c = cos(a);
	return v*c + cross(axis,v)*sin(a) + axis*dot(axis,v)*(1.-c);
}

void vertex() {
	float t = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.y;
	float id = floor(UV2.x+.5);
	bool lid = id<.5;
	bool wall = id>7.5;
	bool beam = id<2.5 && !lid;
	float a = (id-7.5)*TAU/8.;
	float spin = seed+2.39996*id;
	float rnd = .5+.5*sin(3.418*spin);
	vec3 up = vec3(0.,1.,0.);
	vec3 radial = vec3(sin(a),0.,cos(a));
	vec3 pivot = vec3(0.,.076,(id-5.)*.122);
	if (beam) pivot = vec3(id<1.5?-.22:.22,.016,0.);
	if (lid) pivot = vec3(0.,.545,0.);
	if (wall) pivot = radial*.187+up*.316;
	vec3 launch = pivot*1.72 + up*.07;
	vec3 axis = vec3(cos(spin),0.,sin(spin));
	if (wall) axis = normalize(radial+.34*axis);
	if (beam) axis = normalize(vec3(sign(pivot.x),0.,.4*sin(spin)));
	vec3 hinge = cross(up,axis);
	float reach = wall ? 1.21+1.41*rnd : (lid ? 1.97 : .54+.61*rnd);
	float duration = wall ? .367+.126*rnd : (lid ? .558 : .241+.12*rnd);
	float loft = wall ? .61+.69*rnd : (lid ? 1.51 : .21+.33*rnd);
	float age = t/duration;
	float flight = clamp(age,.0,1.);
	float bounce = clamp((age-1.)/.319,.0,1.);
	float skid = clamp((age-1.319)/.281,.0,1.);
	float size = 1.-smoothstep(1.29,1.64,age);
	float tumble = wall ? PI*(.5+2.*step(.51,rnd)) : (lid ? TAU : PI);
	float angle = tumble*flight + ((wall || lid) ? .34 : .145)*sin(PI*bounce);
	float turn = cos(2.24*spin)*(flight*1.64+bounce*.31+skid*.24);
	float rest = wall ? .099 : (beam ? .098 : .057);
	// 底板长边是一米多，横翻比纵翻需要更高的离地间隙。按翻转轴算出朝下的半宽。
	vec2 half_board = beam ? vec2(.0405,.3145) : vec2(.321,.059);
	float width = 1.72*(lid ? .224 : dot(half_board,abs(axis.xz)));
	if (!lid && !wall) loft = max(loft,width+.037);
	float high = mix(launch.y,rest,flight) + loft*4.*(flight*(1.-flight)+.12*bounce*(1.-bounce));
	float bound = wall ? .33*abs(cos(angle)) : width*abs(sin(angle));
	high = max(high, (rest+bound)*size);
	vec3 center = vec3(launch.x,high,launch.z);
	center += axis * (reach*(.84*flight+.12*bounce+.04*skid*(2.-skid)));
	// 盖和底板横切，托梁纵切，桶壁沿每段弧线展平。纹理锁在碎片上，翻滚不滑动。
	sawn = VERTEX.xz + vec2(.0,.43)*VERTEX.y;
	if (beam) sawn = VERTEX.zx + vec2(.0,.43)*VERTEX.y;
	if (wall) sawn = vec2(VERTEX.y,dot(VERTEX.xz,vec2(radial.z,-radial.x)));
	sawn += vec2(.347,.736)*id;
	vec3 body = swing((VERTEX-pivot)*1.72*size,hinge,angle);
	VERTEX = center + swing(body,up,turn);
	NORMAL = swing(swing(NORMAL,hinge,angle),up,turn);
	strike = 1.-smoothstep(.015,.184,t);
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float iron = step(13.5,UV.x)*step(UV.x,15.);
	vec4 grain = texture(timber,sawn*vec2(.419,.623))-.5;
	vec4 ring = texture(pine,sawn*vec2(.278,.582))-vec4(.5,.5,.503,.468);
	float tone = clamp(.81+1.28*grain.b+.21*grain.a+1.47*ring.b+.43*ring.a,.31,1.37);
	vec3 wood = COLOR.rgb*vec3(1.,.871,.79)*tone;
	ALBEDO = mix(wood,COLOR.rgb*(1.04+.541*grain.a),iron);
	ROUGHNESS = mix(.59-.17*ring.a,.274,iron);
	METALLIC = .62*iron;
	NORMAL = normalize(NORMAL+vec3(grain.rg*.51+ring.rg*.73,.0)*(1.-iron));
	EMISSION = ALBEDO*(.09+.087*iron) + vec3(.12,.037,.006)*strike*(1.-.69*iron);
}
