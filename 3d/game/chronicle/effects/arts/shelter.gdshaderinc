#include "res://chronicle/effects/board_ground.gdshaderinc"

// 仅在多招叠加处使用不透明场景的真实深度。用地表高差估计头胸轮廓，
// 保留脚下地火、路径宽度和边界。避开阴影通道、天空与远处背景。
// 每个实例的类型保留为整数，小数部分的八分之一给该次施法的局部叠色权重。
float shelter(float code, vec4 observed, mat4 inverse_view){
	float density=fract(code)*8.;
	if(density<.001 || observed.w<=.000001) return 1.;
	vec3 world=(inverse_view*vec4(observed.xyz/observed.w,1.)).xyz;
	float rise=world.y-floor_at(world.xz,false);
	float torso=smoothstep(.33,1.03,rise)*(1.-smoothstep(3.1,4.6,rise));
	return 1.-torso*smoothstep(.0,.73,density)*.84;
}
