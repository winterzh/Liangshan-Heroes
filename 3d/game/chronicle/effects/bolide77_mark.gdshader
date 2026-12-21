shader_type spatial;
render_mode cull_disabled,shadows_disabled,depth_draw_never,unshaded;
#include "res://chronicle/effects/ground.gdshaderinc"
#include "res://chronicle/effects/cinders.gdshaderinc"
uniform float extent=6.25;
uniform float age=-.4;
varying vec2 p;

void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	p=VERTEX.xz;
	VERTEX.xz*=extent;
	VERTEX.y=max(.024,ground(center.xz+VERTEX.xz))+.051-center.y;
}

void fragment(){
	float r=length(p);
	float grain=sparks(p*11.);
	float jitter=(grain-.48)*.019;
	if(age<.0){
		// Ground cue contracts onto the one vertical impact line.
		float t=smoothstep(-.396,-.012,age);
		float radius=mix(.64,.233,t);
		float shadow=1.-smoothstep(radius*.43,radius*1.23,r+jitter);
		float edge=1.-smoothstep(.002,.036,abs(r+jitter*2.25-radius));
		float hot=edge*(.16+.72*t)*smoothstep(.24,.75,grain);
		ALBEDO=mix(vec3(.008,.007,.004),vec3(2.73,.68,.074),hot);
		ALPHA=clamp((shadow*(.49+.14*t)+hot)*smoothstep(-.409,-.27,age),0.,.83);
	}else{
		float t=smoothstep(.0,.31,age);
		float shock=1.-smoothstep(.003,.043,abs(r+jitter*3.-(.151+.8*t)));
		float core=1.-smoothstep(.03,.54,r+jitter);
		ALBEDO=mix(vec3(.98,.21,.013),vec3(5.84,2.39,.41),.2+grain);
		ALPHA=clamp(core*(1.-smoothstep(.0,.187,age))+shock*(1.-t)*(.48+.6*grain),0.,.91);
	}
}
