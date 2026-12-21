shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float age=0.;
uniform float life=4.;
uniform float speed=.225;
uniform float amount=1.;
uniform bool undertow = false;
uniform sampler2D ridge_sight : hint_default_white, filter_nearest, repeat_disable;
uniform vec4 ridge_box=vec4(0.);
uniform vec3 earth : source_color = vec3(.442,.357,.294);
uniform vec3 heat : source_color = vec3(.97,.39,.042);
varying vec3 point;
varying float pulse;
varying float fraction;
varying float height;
float hash(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}
float grain(vec3 p){
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 k=vec2(0.,1.);
	return mix(mix(mix(hash(i),hash(i+k.yxx),f.x),mix(hash(i+k.xyx),hash(i+k.yyx),f.x),f.y),
		mix(mix(hash(i+k.xxy),hash(i+k.yxy),f.x),mix(hash(i+k.xyy),hash(i+1.),f.x),f.y),f.z);
}
void vertex(){
	float clock=age-speed*UV.x-UV2.y*.052;
	float rise=smoothstep(.0,.13,clock);
	float settle=.139*sin(clamp((clock-.06)*9.8,0.,3.14159));
	float fall=1.-smoothstep(life-.42+.1*UV2.y,life-.018,age);
	float exposed=(rise+settle)*fall;
	height=VERTEX.y-UV2.x;
	VERTEX.y-=max(.0,1.-exposed)*COLOR.b*2.7;
	VERTEX.y+=settle*height;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	fraction=height/max(.05,COLOR.b*2.7);
	pulse=step(.0,clock)*exp(-max(.0,clock)*2.6)*amount;
}
void fragment(){
	if(ridge_box.z>0. && texture(ridge_sight,(point.xz-ridge_box.xy)*ridge_box.zw).r<.5){discard;}
	float coarse=grain(point*3.3);
	float grainy=grain(point*32.);
	float strata=grain(point*vec3(2.,19.,2.));
	float weather=mix(.63,1.32,coarse)*mix(.78,1.16,grainy);
	float edge=smoothstep(.48,.89,fraction);
	if(undertow){
		// _shard stores one radius per rock. Its locally measured height
		// keeps the wash on the sides even on sloping riverbanks.
		float ebb=smoothstep(speed+.035,max(speed+.16,life*.84),age);
		float front=clamp(age/max(speed,.05),0.,1.)-ebb;
		float crest=1.-smoothstep(.016,.19,abs(UV.x-front+.066*(coarse-.5)));
		float level=.068+.34*crest+.12*(coarse-.5)+.067*(strata-.5);
		float wet=1.-smoothstep(level-.055,level+.08,fraction);
		float wash=1.-smoothstep(.012,.095,abs(fraction-level));
		float skim=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		vec3 slate=mix(vec3(.017,.044,.058),vec3(.096,.164,.174),COLOR.r);
		ALBEDO=slate*(weather+.35*(strata-.5)+edge*.27)*(1.-.48*wet);
		ROUGHNESS=.46+.16*grainy-.21*wet;
		SPECULAR=.39+.13*wet;
		vec3 cool=vec3(.026,.127,.168)*(.12+.88*skim*skim)*(.36+.64*coarse);
		cool+=vec3(.018,.222,.292)*wet*(.13*strata+.47*crest);
		cool+=vec3(.39,.77,.8)*wash*crest*smoothstep(.26,.83,.7*strata+.3*grainy);
		EMISSION=cool*amount*(.48+COLOR.g);
	}else{
		vec3 tint=mix(earth*.54,earth*1.42,COLOR.r);
		ALBEDO=mix(tint,vec3(.171,.149,.123),.35*coarse)*(weather+.5*(strata-.5)+edge*.31);
		ROUGHNESS=.91;
		SPECULAR=.21;
		float lit=pow(1.-smoothstep(0.,.86,max(0.,fraction)),2.);
		EMISSION=heat*(.013*lit*strata+pulse*pulse*(.081+.78*lit)*(.065+strata)*(.28+coarse))*(.48+COLOR.g);
	}
}
