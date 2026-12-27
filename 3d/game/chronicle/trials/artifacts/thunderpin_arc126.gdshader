shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// 熔金余划与分叉的先导电共用有厚度的曲折截面。两端锁在钉帽与地缝上。
varying vec3 stroke;
varying flat vec4 spark;

void vertex() {
	spark = INSTANCE_CUSTOM;
	float stream = spark.w;
	float twig = step(1.,UV.y);
	vec2 ridge = vec2(UV.x,UV.y-2.*twig);
	vec3 arm = NORMAL*length(ridge);
	vec3 center = VERTEX-arm*.012;
	float t = center.z;
	float f = sin(t*3.141593);
	float phase = 4.119*spark.z;
	vec2 flick = vec2(sin(phase+52.7*t),cos(phase+33.3*t))*.049*f;
	// 支路的第一截与主枝共用一处折点，在先导电抖动时仍然咬合。
	vec2 wire = center.xy*(.87+.24*cos(phase-1.43))+flick;
	wire.x += (.061*sin(phase+17.67*t)+.049*cos(7.78*t-phase))*f;
	float strand = 1.-smoothstep(.461,.88,t);
	float taper = (.51+.56*f)*(1.21-.734*t)*mix(1.,.741*strand*stream,twig);
	float scale = length(MODELVIEW_MATRIX[0].xyz);
	float pixels = spark.x*scale*abs(PROJECTION_MATRIX[1].y)*VIEWPORT_SIZE.y/(2.*max(.03,-MODELVIEW_MATRIX[3].z));
	taper *= 1.+.97*(1.-smoothstep(.8,3.7,pixels));
	arm.z *= scale/max(.012,length(MODELVIEW_MATRIX[2].xyz));
	// 金屑拖曳出弯弧，钟上不出现电枝。
	vec2 arc = vec2(.157*sin(phase*.29+t),-.202)*f;
	VERTEX = vec3(mix(arc,wire,stream),t)+mix(vec3(ridge,.0),arm,stream)*spark.x*taper;
	stroke = vec3(ridge.x,t,twig);
}

void fragment() {
	float edge = abs(stroke.x);
	float thread = 1.-smoothstep(.033,.31,edge);
	float aura = 1.-smoothstep(.07,.98,edge);
	vec3 dye = mix(vec3(1.14,.391,.052),vec3(.026,.192,1.51),spark.w);
	vec3 glare = mix(vec3(1.94,1.19,.371),vec3(.738,1.37,2.13),spark.w);
	float tip = smoothstep(.0,.07,stroke.y)*(1.-smoothstep(.91,1.,stroke.y));
	ALBEDO = dye*(.22+.63*aura)+thread*glare;
	ALPHA = (.24*aura+.673*thread)*spark.y*(.562+.438*tip)*(1.-.24*stroke.z);
}
