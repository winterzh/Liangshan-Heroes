shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, skip_vertex_transform, cull_back, shadows_disabled;

// 共享圆截面沿两端切线弯折。相邻段的中心、截面与反光在同一条曲线上连续。
uniform float silk_step = .0;
uniform float flutter = .0;
varying vec3 flow;

void vertex() {
	vec3 step3 = MODEL_MATRIX[1].xyz;
	float span = length(step3);
	float t = VERTEX.y+.5;
	vec3 a = (COLOR.xyz*2.-1.)*span-step3;
	vec3 b = (INSTANCE_CUSTOM.xyz*2.-1.)*span-step3;
	vec3 bend = (1.-t)*a-t*b;
	vec3 p = MODEL_MATRIX[3].xyz+step3*VERTEX.y+t*(1.-t)*bend;
	vec3 tangent = normalize(step3+(1.-2.*t)*bend-t*(1.-t)*(a+b));
	float r = mix(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz),t);
	vec3 normal;
	if (silk_step > .0) {
		// 有厚度的扁截面沿绦尾扭转。收梢裁出燕尾，锁边与织纹从扣眼连续走到裁口。
		float along = INSTANCE_CUSTOM.w+t*silk_step;
		vec3 side = INV_VIEW_MATRIX[2].xyz;
		side = abs(dot(side,tangent))>.993?INV_VIEW_MATRIX[0].xyz:side;
		vec3 ribbon = normalize(cross(tangent,side));
		float angle = .71*sin(8.6*along-4.27*flutter)+.21*cos(3.1*along+6.4*flutter);
		vec3 wide = ribbon*cos(angle)+cross(ribbon,tangent)*sin(angle);
		vec3 front = cross(wide,tangent);
		float s = VERTEX.x;
		float fold = sin(6.6*along-5.*flutter);
		p += r*(wide*s+front*(.082*VERTEX.z+.31*fold*s*s));
		p -= tangent*(r*.69*smoothstep(.88,1.,along)*(1.-abs(s)));
		normal = normalize(front*(VERTEX.z-.26*fold*s)+wide*(s*.13+fold*.19));
		flow = vec3(along,s,COLOR.a);
	} else {
		vec3 wide = normalize(cross(tangent,abs(tangent.y)>.994?vec3(1.,0.,0.):vec3(0.,1.,0.)));
		vec3 high = cross(wide,tangent);
		float along = mix(COLOR.a,INSTANCE_CUSTOM.w,t);
		float angle = atan(VERTEX.z,VERTEX.x);
		float lip = sin(3.*angle-18.4*along);
		float wave = sin(12.6*along+2.*angle);
		vec3 radial = wide*VERTEX.x+high*VERTEX.z;
		p += r*(1.+.13*lip+.087*wave)*(radial+.26*wide*VERTEX.x-.17*high*VERTEX.z);
		normal = normalize(radial+.18*wave*wide+.24*lip*high);
		flow = vec3(along,lip,1.);
	}
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	NORMAL = mat3(VIEW_MATRIX)*normal;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = 1.-clamp(dot(n,VIEW),.0,1.);
	float ridge = max(.0,dot(n,normalize(vec3(-.29,.76,.61))));
	if (silk_step > .0) {
		float edge_line = 1.-smoothstep(.018,.097+min(.13,fwidth(flow.y)),abs(abs(flow.y)-.75));
		float facing = .46+.27*sin(flow.x*10.-4.87*flutter+.9*flow.y)+.27*ridge;
		vec3 cloth = mix(vec3(.22,.001,.007),vec3(.93,.017,.016),facing);
		cloth += vec3(.26,.063,.042)*pow(ridge,12.);
		ALBEDO = mix(cloth,vec3(1.,.49,.12)*(.52+facing*.6),edge_line*.8);
		ALPHA = flow.z;
	} else {
		float reflection = pow(ridge,21.);
		float wave = .5+.5*sin(27.*flow.x+2.9*n.x+.52*flow.y);
		float glint = pow(max(.0,dot(n,normalize(vec3(.48,-.56,.76)))),17.);
		float line = (1.-smoothstep(.0,.08+.41*fwidth(edge),abs(edge-.52-.12*flow.y)))*(.09+.72*wave);
		vec3 amber = mix(vec3(.08,.014,.002),vec3(.96,.36,.039),.37+.32*n.y+.29*wave);
		ALBEDO = amber+vec3(1.43,1.18,.82)*(reflection+line+.48*glint)+vec3(.25,.13,.069)*edge;
		ALPHA = .72+.26*max(edge,min(1.,reflection+glint));
	}
}
