shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

// 不用 TIME。玻璃状的迎光边随观察方向变化，贴地一层只在着地后的短时间内洇开。
varying flat vec2 stamp;

void vertex() {
	stamp = INSTANCE_CUSTOM.xy;
	if (stamp.x < .5) {
		// +Z 顺初速。迎风面圆，后缘回缩成珠尾，细沫离开主流后仍可认出飞行方向。
		float head = VERTEX.z+.5;
		float taper = .61+.51*smoothstep(.0,.76,head);
		VERTEX.xy *= taper;
		VERTEX.z -= .16*pow(max(.0,1.-head),4.);
		NORMAL = normalize(vec3(NORMAL.xy,NORMAL.z-.28*(1.-abs(NORMAL.z))));
	}
}

void fragment() {
	if (stamp.x < .5) {
		vec3 n = normalize(NORMAL);
		float rim = 1. - clamp(dot(n,VIEW),.0,1.);
		float light = max(.0,dot(n,normalize(vec3(-.43,.52,.81))));
		float bounce = max(.0,dot(n,normalize(vec3(.26,-.77,.62))));
		float sun = pow(light,19.);
		float edge = smoothstep(.39,.98,rim);
		ALBEDO = COLOR.rgb*(.28+.68*bounce+.46*light) + vec3(2.82,2.41,1.68)*sun
				+ vec3(.99,.67,.21)*edge + vec3(.51,.26,.09)*pow(bounce,6.);
		ALPHA = COLOR.a * (.77+.22*max(edge,sun));
	} else {
		// 滩痕沿抛洒方向拉开。薄膜上只有几截暖色反光，边缘随浸润收碎。
		vec2 p = UV*2.-1.;
		float channel = step(1.5,stamp.x);
		float f = (stamp.x-channel)*13.;
		float t = stamp.y;
		float bend = .118*sin(p.x*4.6+f)+.067*sin(p.x*9.1+f*.63);
		p.y += bend;
		float chop = .064*sin(17.*p.x+4.*p.y+f)+.046*cos(p.x*7.-23.*p.y-f);
		float scuff = length(vec2(p.x*1.21,p.y*(1.4+.35*p.x)))-.836+chop;
		float spur = length((p-vec2(.463,.128))*vec2(1.41,4.4))-.51+.64*chop;
		float bead = length((p-vec2(.693,-.36))*vec2(2.4,1.83))-.21;
		float d = min(scuff,min(spur,bead))+.224*t*t;
		float aa = max(.032,fwidth(d));
		float wet = 1.-smoothstep(-aa,aa,d);
		float rill = abs(p.y+.15+chop+.09*sin(f+8.*p.x+2.7*t));
		float reflection = (1.-smoothstep(.021,.087+aa,rill))*smoothstep(-.43,.52,p.x);
		float glints = reflection*(.5+.5*cos(f+16.*p.x+3.4*t));
		float gloss = (1.-smoothstep(.018,.095+aa,abs(d+.078)))*smoothstep(.02,.48,-p.y+.4*p.x);
		// 泼进浅渠时只有破碎的金色水光，很快散入水面。
		float glosses = glints+.54*gloss;
		ALBEDO = COLOR.rgb+vec3(1.36,.83,.32)*glosses*(1.-t);
		float fresh = mix(.72+.21*glints,.095+.66*glosses,channel);
		ALPHA = wet*min(1.,fresh)*(1.-smoothstep(.24,1.-.29*channel,t));
	}
}
