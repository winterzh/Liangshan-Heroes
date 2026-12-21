shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform float age=.0;
uniform float life=.8;
uniform vec3 tint:source_color=vec3(.996,.724,.27);
uniform float heat=1.;
uniform float rings=1.;
uniform float spin=0.;
uniform bool rise=false;
const float TURNS=6.283185;
#include "res://chronicle/effects/ground.gdshaderinc"
uniform bool ground_wave=false;
uniform bool waterline=false;
uniform float board_y=.354;
uniform float range_m=1.;
uniform vec3 origin=vec3(0.);

void vertex(){
	if(rise){
		VERTEX.xz*=range_m;
	}else if(ground_wave){
		vec2 p=origin.xz+(VERTEX.xz*range_m)*UV.y;
		ivec2 end=textureSize(slopes,0)-ivec2(1);
		bool inside=all(greaterThanEqual(p,vec2(0.))) && all(lessThan(p,vec2(end)));
		float h=ground(p);
		if(inside && texelFetch(slopes,clamp(ivec2(floor(p)),ivec2(0),end),0).g>.5){
			h=board_y;
		}
		if(waterline){h=max(h,0.);}
		VERTEX=vec3(p.x,h,p.y)-origin+vec3(0.,.093,0.);
	}
}

void fragment(){
	float t=clamp(age/life,0.,1.);
	float theta=UV.x*TURNS;
	float r=UV.y;
	float noise=.35*sin(theta*5.+t*8.)+.34*cos(theta*17.-t*7.)+.23*sin(theta*47.+t*12.);
	float shut=1.-smoothstep(.53,1.,t);
	float power=.0;
	if(rise){
		float k=fract(3.*UV.x+spin*t-r*.57+noise*.018);
		power=pow(1.-k,3.)*smoothstep(0.,.24,k*9.)*(1.-r)*1.72;
		power+=pow(1.-k,48.)*2.;
		power*=smoothstep(0.,.075,r)*smoothstep(0.,.1,t);
	}else{
		for(int i=0;i<3;i++){
			if(float(i)>=rings)break;
			float time=t-float(i)*.14;
			if(time<.0)continue;
			float wave=1.-pow(1.-min(1.,time*1.29),3.);
			float delta=wave-r+noise*.02;
			float shard=pow(max(.0,cos(theta*(12.+float(i))+7.*t+noise)),12.);
			power+=max(.0,1.-abs(delta)*46.)*(.95+.33*noise)+max(.0,1.-abs(delta-.039)*12.)*(.3+.32*shard);
			power+=shard*max(.0,1.-abs(delta-.08)*6.)*.44;
		}
		power*=1.-smoothstep(.9,1.,r);
	}
	ALBEDO=tint*(1.+heat*(.17+power*.68));
	ALPHA=clamp(power*heat*shut,.0,.96);
}
