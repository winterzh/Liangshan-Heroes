shader_type spatial;
render_mode unshaded, cull_back;

// 玉髓的明暗由视线和球面共同决定。纹路跟着实物旋转，高光留在迎光面。
varying vec3 local;

void vertex() {
	local = normalize(VERTEX);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 p = normalize(local);
	float rim = 1.0 - max(0.0, dot(n, VIEW));
	float wisp = sin(4.0*p.x + 3.6*p.z) + 0.52*sin(6.2*p.y - 2.2*p.x);
	float vein = sin(8.0*p.y + 3.2*p.x + wisp*1.7);
	float sheen = smoothstep(0.32, 0.98, vein)*0.48;
	float swim = sin(10.0 * (p.x - p.y*0.5) + wisp * 3.0 + 4.0*p.z);
	float lit = smoothstep(-0.88, 0.68, dot(n, normalize(vec3(-0.4,-0.63,0.48))));
	vec3 heart = mix(vec3(0.0008,0.035,0.011), vec3(0.003,0.53,0.095), lit);
	heart += vec3(0.055,0.37,0.102)*(0.59+0.31*swim)*sheen;
	heart *= 0.91+0.15*swim;
	heart *= 0.48 + smoothstep(-0.48,0.56,-n.y+n.x*0.28)*0.66;
	heart += vec3(0.29,0.42,0.095)*smoothstep(0.72,1.0,lit)*(1.0-rim);
	heart *= 1.0 - 0.51*smoothstep(0.28,0.76,rim);
	vec3 pearl = vec3(0.58,1.0,0.82);
	float glint = max(dot(n,normalize(vec3(-0.35,0.54,0.80))),0.0);
	float pin = max(dot(n,normalize(vec3(0.42,-0.64,0.63))),0.0);
	vec3 col = mix(heart,pearl,0.84*smoothstep(0.46,0.85,rim));
	col += vec3(0.82,1.0,0.9)*(0.35*pow(glint,18.0)+1.62*pow(glint,93.0)+0.6*pow(pin,51.0));
	ALBEDO = col;
}
