shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, blend_mix;

// 扬尘与硝烟共用有界椭球。在局部坐标求穿越长度，地板、船舷和角色深度截去背后的烟。
uniform sampler3D eddies : filter_linear,repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform int samples=5;
varying flat vec3 inv_radius;
varying flat vec3 camera;
varying flat vec2 plume;
varying flat float altitude;
varying vec3 far_side;

void vertex(){
	inv_radius=2./vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	camera=(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)*inv_radius;
	altitude=MODEL_MATRIX[3].y;
	plume=INSTANCE_CUSTOM.xy;
	far_side=VERTEX*2.;
}

void fragment(){
	vec3 ray=normalize(far_side-camera);
	float mid=-dot(camera,ray);
	vec3 center=camera+mid*ray;
	float edge=1.-dot(center,center);
	if(edge<=.0)discard;
	float half_length=sqrt(edge);
	float begin=max(.0,mid-half_length);
	float depth=textureLod(scene_depth,SCREEN_UV,0.).x;
	if(CLIP_SPACE_FAR<-.5)depth=depth*2.-1.;
	vec4 view_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float ground=length(view_pos.xyz)/max(.00001,view_pos.w)/length(ray/inv_radius);
	float end=min(mid+half_length,ground);
	if(end<=begin)discard;
	float step_length=(end-begin)/float(samples);
	vec3 p=camera+ray*(begin+.5*step_length);
	vec3 bias=vec3(3.06,-4.73,1.18)*plume.x;
	float heat=plume.y;
	float accum=.0;
	vec3 light=vec3(.0);
	for(int i=0;i<5;i++){
		if(i>=samples)break;
		vec3 roll=textureLod(eddies,(p*2.35+bias)/32.,0.).xyz-.5;
		vec2 grain=textureLod(eddies,(p*7.26+roll*3.29+bias*1.54)/32.,0.).rg-.5;
		float curl=roll.r+.66*roll.g+.83*grain.r+.34*grain.g;
		float shape=1.-dot(p,p);
		float fill=shape+1.19*curl-.396;
		float gas=smoothstep(-.22,.42,fill)*min(1.,shape*3.86);
		vec3 smoke=COLOR.rgb*clamp(.87+p.y*.56+.92*roll.g+.73*grain.g,.27,1.87);
		if(heat>.001){
			float fuel=fill+heat*1.47-1.284;
			float amber=smoothstep(-.29,.175,fuel);
			float core=smoothstep(.13,.97,fuel);
			vec3 flame=vec3(1.77,.079,.002)+core*vec3(2.36,.92,.064)+core*core*vec3(1.09,1.58,.37);
			smoke=mix(smoke,flame,amber*min(1.,heat*3.78));
		}
		float dens=step_length*gas*(1.44+heat*.31);
		float opacity=(1.-accum)*dens/(1.+dens*.76);
		light+=smoke*opacity;
		accum+=opacity;
		p+=ray*step_length;
	}
	ALBEDO=light/max(.001,accum);
	float surface_y=altitude+(camera.y+ground*ray.y)/inv_radius.y;
	float room=mix(1.,.46,smoothstep(.13,.74,surface_y));
	ALPHA=accum*COLOR.a*room;
}
