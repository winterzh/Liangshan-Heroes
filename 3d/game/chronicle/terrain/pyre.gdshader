shader_type spatial;
render_mode blend_add,depth_draw_never,cull_back,unshaded;
// Each cup has six interleaved 3D flames and a few sparks, all driven by the
// same simulation clock as the visible charge. No residual particle history.
uniform float clock;
uniform float wind;
uniform float night;
uniform float seed;
varying float heat;
varying float energy;

float random(float k){
	return fract(sin(k*12.372+3.75)*177.79);
}

void vertex(){
	float k=UV.x;
	float h=UV.y;
	float phase=seed+clock*5.17+3.673*k;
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
		VERTEX=vec3(p.x,h*rise-.026,p.y);
		heat=1.-h*.983;
		energy=(.514+.147*sin(phase+.739))*(1.-smoothstep(.631,.981,h));
	}else{
		float life=fract(clock*.87+random(k+seed));
		float radius=.012+.016*random(k+1.);
		vec2 p=VERTEX.xz*radius+side*(.143+.286*life);
		p+=vec2(.24+.473*wind,-.136*wind)*life;
		VERTEX=vec3(p.x,VERTEX.y*radius*2.+.317+life*1.427,p.y);
		heat=.617+.188*cos(phase);
		energy=1.18*(1.-smoothstep(.31,1.,life));
	}
}

void fragment(){
	float front=max(0.,dot(VIEW,NORMAL));
	vec3 flame=mix(vec3(.849,.081,.012),vec3(1.,.559,.106),smoothstep(.18,.74,heat));
	flame=mix(flame,vec3(1.,.893,.38),smoothstep(.721,1.,heat));
	ALBEDO=flame*(1.72-.481*night);
	ALPHA=energy*(.052+.948*front*front);
}
