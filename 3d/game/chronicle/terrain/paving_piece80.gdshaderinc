// 以两排为一组放线，组内横缝移位，再按不同长度配对铺砌。每对砖
// 总长不变，中缝偏移形成短砖和整料。只需逐排、逐对各一组随机数。
// 返回 RG 石心局部坐标（米），B 窑色，A 缺损种子。
vec4 paving_piece80(vec2 station80,float depth,float stream,out vec2 half_size){
	float band=.5*station80.y/depth;
	float mason=random(vec2(floor(band),stream));
	float split_y=.414+.172*mason;
	float y=fract(band);
	float top=step(split_y,y);
	float length_x=depth*(1.68+.609*fract(6.17*mason+.372*top));
	float pair=.5*(station80.x/length_x+.5*top+.612*(mason-.5));
	float seed=random(vec2(floor(pair),2.*floor(band)+top));
	float split_x=.301+.398*seed;
	float x=fract(pair);
	float right=step(split_x,x);
	vec2 size=vec2(length_x,depth);
	vec2 local=vec2(2.*x-split_x-right,2.*y-split_y-top)*size;
	half_size=vec2(mix(split_x,1.-split_x,right),mix(split_y,1.-split_y,top))*size;
	float face=fract(seed*(14.713+8.353*right));
	return vec4(local,face,fract(face*19.61));
}

// 分别积分砖缝在像素两轴上的长度。窄缝按占比逐渐融入胎土，圆角
// 斜率在像素盖过内外两面时抵消。损伤和边线始终跟随原有视差。
vec3 paving_lip80(vec2 local,vec2 d,vec2 aa,float joint,float chip,vec2 cant){
	vec2 line=clamp(min(vec2(joint),.5*(aa+joint-d))/aa,vec2(.0),vec2(1.));
	vec2 span=aa+.017;
	vec2 rim=max(vec2(.0),min(min(1.43*d,vec2(.021)),span-abs(d-joint-.005)))/span;
	vec2 slope=sign(local)*rim*(.239+.105*chip+cant*1.61)+cant;
	return vec3(slope,max(line.x,line.y));
}
