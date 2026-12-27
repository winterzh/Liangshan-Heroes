shader_type spatial;
render_mode blend_add,depth_draw_never,cull_back,unshaded;
// Each cup has six interleaved 3D flames and a few sparks, all driven by the
// same simulation clock as the visible charge. No residual particle history.
uniform float clock;
uniform float wind;
uniform float night;
uniform float seed;
// 船火与小烽盏共用网格。只在大型火堆上撕开迎风边，保留小火原有的轮廓。
uniform float torn = 0.;
varying float heat;
varying float energy;
varying vec3 drift;

float random(float k){
	return fract(sin(k*12.372+3.75)*177.79);
}

void vertex(){
	float k=UV.x;
	float h=UV.y;
	float hearth = torn*dot(MODEL_MATRIX[3].xz,vec2(.81,1.17));
	float phase=seed+clock*5.17+3.673*k+hearth;
	drift=vec3(VERTEX.xz*1.53+vec2(k+hearth,seed),-1.);
	float a=random(k*4.61+seed)*6.2832;
	vec2 side=vec2(sin(a),cos(a));
	if(k<6.){
		float width=(.211+.089*random(k+.13))*(.721+.279*sin(phase*1.27));
		float gather=1.-smoothstep(.16,1.,h);
		float shift=(k<.5?.013:.18)+.026*sin(phase*1.493);
		float rise=(k<.5?1.21:.91)*(.721+.197*cos(phase*.73)+.116*sin(phase*1.717));
		vec2 p=VERTEX.xz*width*(.282+.723*gather);
		p+=side*shift*(1.-.606*h)+side.yx*sin(phase-h*7.313)*.098*h;
		p+=vec2(.117+.389*wind,-.105*wind)*h*h;
		if(torn>0.){
			float curl=sin(h*10.7-phase*.94);
			p+=vec2(curl,.71*cos(phase*.83-h*9.4))*torn*.097*h;
			rise+=torn*.068*sin(phase*1.32);
			drift.z=h;
		}
		VERTEX=vec3(p.x,h*rise-.026,p.y);
		heat=1.-h*.983;
		energy=(.514+.147*sin(phase+.739))*(1.-smoothstep(.631,.981,h));
	}else{
		float life=fract(clock*.87+random(k+seed+hearth));
		float radius=(.012+.016*random(k+1.))*(1.-torn*.35);
		vec2 p=VERTEX.xz*radius+side*(.143+.286*life);
		p+=vec2(.24+.473*wind,-.136*wind)*life;
		VERTEX=vec3(p.x,VERTEX.y*radius*2.+.317+life*1.427,p.y);
		heat=.617+.188*cos(phase);
		energy=1.18*(1.-smoothstep(.31,1.,life));
	}
}

void fragment(){
	float front=max(0.,dot(VIEW,NORMAL));
	float glow=energy;
	if(torn>0. && drift.z>=0.){
		float fold=drift.z*13.-clock*7.+sin(drift.x*2.1+clock*2.6);
		float air=sin(fold+2.3*drift.y)+.61*cos(fold*1.7+drift.x*3.4+drift.y);
		glow*=1.-torn*smoothstep(.22,.76,drift.z)*smoothstep(-.26,.72,air);
	}
	vec3 flame=mix(vec3(.849,.081,.012),vec3(1.,.559,.106),smoothstep(.18,.74,heat));
	flame=mix(flame,vec3(1.,.893,.38),smoothstep(.721,1.,heat));
	ALBEDO=flame*(1.72-.481*night);
	ALPHA=glow*(.052+.948*front*front);
}
