shader_type spatial;
render_mode cull_back,blend_mix,depth_draw_never,diffuse_burley,specular_schlick_ggx;
// A cluster of soft dust volumes and ballistic flecks. Each instance is one
// currently visible marcher. Geometry, not past stamps, follows its live step.
uniform sampler2D sight : filter_linear,repeat_disable;
uniform vec2 extent;
uniform float wind=0.;
uniform float clock=0.;
varying float density;
varying float wet;
varying float fleck;
varying float age;
varying vec3 location;

float scramble(float i){
	return fract(17.417*sin(4.7127*i+.631));
}

void vertex(){
	float piece=UV.x;
	fleck=step(2.5,piece);
	float base=scramble(piece+1.731);
	float side=mod(piece,2.)<.5?-1.:1.;
	float strength=INSTANCE_CUSTOM.g;
	wet=INSTANCE_CUSTOM.b;
	float heavy=INSTANCE_CUSTOM.a;
	float phase=INSTANCE_CUSTOM.r*.5;
	float progress=fract(phase+.5*step(.0,side)-base*.044);
	age=clamp(progress*(fleck>.5?2.086:1.313),0.,1.);
	float kick=4.*age*(1.-age);
	float pulse=(.67+.42*heavy)*strength;
	float spread=side*(.123+.16*heavy+age*.28*base);
	float behind=(.673+.577*heavy)*age+.231*heavy;
	vec3 local=VERTEX;
	if(fleck>.5){
		float radius=(.008+.023*base+.013*wet)*(.69+.32*heavy);
		float height=(.169+.166*base+.284*wet)*pulse;
		local*=vec3(radius,radius*(1.05+1.03*wet),radius);
		local.x+=spread+side*(base-.36)*age*.466;
		local.z-=behind*(.591+.518*base)+.126*base;
		local.y+=.029+height*kick;
		density=pulse*(1.-smoothstep(.59,.99,age))*(.67+.261*wet);
	}else{
		float swell=(.163+.171*heavy+.14*base)*(.61+.79*age);
		local*=vec3(1.,.431+age*.14,1.203)*swell;
		local.x+=spread+wind*age*.27;
		local.z-=behind;
		local.y+=.041+age*(.182+.197*heavy);
		density=.479*pulse*(1.-.816*wet)*(1.-smoothstep(.21,1.,age));
	}
	VERTEX=local;
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	if(texture(sight,location.xz/extent).r<.61||density<.004){discard;}
	float soft=max(.0,dot(VIEW,NORMAL));
	float shape=soft*soft*(.834+.166*sin(16.953*location.x+26.41*location.z+clock*4.62));
	float opacity=mix(shape,.782+.193*soft,fleck);
	vec3 earth=mix(vec3(.377,.299,.203),vec3(.147,.099,.059),fleck);
	vec3 drops=mix(vec3(.261,.341,.331),vec3(.479,.629,.617),fleck);
	ALBEDO=mix(earth,drops,wet);
	ALPHA=clamp(opacity*density,0.,.914);
	EMISSION=drops*wet*.178*fleck;
	ROUGHNESS=mix(.953,.381,wet);
	SPECULAR=.13+.389*wet;
}
