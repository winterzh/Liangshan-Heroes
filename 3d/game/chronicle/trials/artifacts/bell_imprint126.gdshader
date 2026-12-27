shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// 只有着地点有接触暗部。碎金压痕和焦痕都在地表上，预警与选中描边后绘。
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 plane;
varying flat vec4 force;
varying flat vec2 sample_at;

void vertex() {
	plane = VERTEX.xz;
	force = INSTANCE_CUSTOM;
	sample_at = MODEL_MATRIX[3].xz*.317;
}

void fragment() {
	vec2 p = plane;
	float r = length(p);
	float stage = force.x;
	float flight = force.y;
	bool pin = force.z>.5;
	float wet = fract(force.z)*2.5;
	float power = force.w;
	vec3 light = pin ? vec3(.057,.328,1.39) : vec3(1.36,.484,.061);
	vec3 core = pin ? vec3(.443,.986,1.47) : vec3(1.44,.851,.241);
	vec3 umber = pin ? vec3(.014,.022,.037) : vec3(.042,.018,.009);
	vec4 grit = texture(grain,(p+sample_at)*.719)-.5;
	float angle = atan(p.y,p.x+.00012);
	float seed = sample_at.x+sample_at.y;
	float shine;
	float soot;
	float edge;
	float alpha;
	if (flight <= .0) {
		float floor_light = stage*stage;
		float fall = 1.-smoothstep(.03,.65,r+.043*grit.b);
		float ribs = angle*(pin ? 4. : 6.)-seed;
		float row = abs(fract(ribs*.159155+.5)-.5);
		float reach = .27+.216*floor_light+.033*cos(2.*angle)+.023*grit.g;
		float taper = r-reach+.59*row;
		float fleck = (1.-smoothstep(.0,.104,row))*(1.-smoothstep(-.04,.118,taper));
		float tongue = (1.-smoothstep(.0,.072,abs(taper)))*smoothstep(.15,.29,r);
		soot = 1.-smoothstep(.21,.61,r+.051*grit.g);
		shine = fall*(.19+.319*floor_light)+(.13+.42*stage)*fleck;
		edge = .39*floor_light*tongue;
		alpha = .61*soot+.23*shine+.21*edge;
	} else {
		float u = flight;
		float push = 1.-(1.-min(1.,u*1.39))*(1.-min(1.,u*1.39));
		float tail = 1.-smoothstep(.24,1.,u);
		float beat = exp(-6.6*u);
		float wave = r*r+.053*grit.g;
		float ribs = angle*(pin ? 5. : 6.)-seed+(pin ? .23*sin(17.*wave+seed) : .44*wave);
		float leaf = abs(fract(ribs*.159155+.5)-.5);
		float skew = .76+.116*sin(3.*angle+seed)+.086*cos(angle*2.);
		float frontier = (.23+.741*push)*skew;
		float bar = pin ? leaf*2.38+.176*grit.b : leaf*leaf*2.04;
		float y = r-frontier+bar+.044*grit.g;
		float pick = clamp(smoothstep(.063,.32,r)+grit.r*.51,.0,1.);
		float glaze = clamp(.647+.72*grit.g+.296*cos(3.*ribs),.22,1.);
		float ray = (1.-smoothstep(.003,.041,abs(y)))*pick*glaze;
		float ash = (1.-smoothstep(-.184,.137,y))*(.79+.58*grit.a+.31*grit.r);
		float hot = (1.-smoothstep(.017,.31+.13*push,r))*(.191+beat*.62);
		float streak = (1.-smoothstep(.01,.12,leaf))*(1.-smoothstep(.06,.76,r));
		soot = clamp(ash+.236*streak,.0,1.);
		shine = clamp(.67*ray+.53*hot+.26*streak,.0,1.);
		edge = ray*(.19+.45*tail)+hot*beat*.54;
		alpha = tail*(.37*soot+.29*shine+.32*edge+.18*streak);
	}
	vec3 shade = mix(umber,light,clamp(shine,.0,1.))+edge*core;
	if (wet>.0) {
		// 水线将余痕打断，浅滩不留下干地焦印。
		float roll = cos(47.*r-24.*flight+2.3*sin(angle*3.)+grit.r);
		float crest = smoothstep(.53,.978,roll)*(.72+.48*grit.g);
		float fade = 1.-smoothstep(.31,.74,flight);
		vec3 wake = mix(vec3(.04,.124,.146),vec3(.341,.754,.843),crest);
		shade = mix(shade,wake,wet*.69*(1.-.717*shine));
		alpha += wet*fade*.12*crest*(1.-smoothstep(.211,.67,r));
	}
	ALBEDO = shade;
	ALPHA = clamp(alpha*power,.0,.885)*(1.-smoothstep(.822,.99,r));
}
