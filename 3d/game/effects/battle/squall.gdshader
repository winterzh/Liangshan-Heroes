shader_type spatial;
render_mode blend_mix, depth_test_disabled, depth_draw_never, unshaded, cull_front;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform vec3 half_extent;
uniform float period;
uniform float radius;
uniform float power;
uniform float night;
uniform float wind;
uniform float flash;
uniform float quality;

void fragment(){
	vec4 opaque=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(scene_depth,SCREEN_UV,0.).r,1.);
	float clip=length(opaque.xyz)/max(.000001,opaque.w);
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(VERTEX,0.)).xyz);
	vec3 eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	vec3 inv=1./(ray+vec3(.000001));
	vec3 a=(half_extent-eye)*inv;
	vec3 b=(-half_extent-eye)*inv;
	vec3 near_face=min(a,b);
	vec3 far_face=max(a,b);
	float begin=max(.0,max(max(near_face.x,near_face.y),near_face.z));
	float end=min(clip,min(min(far_face.x,far_face.y),far_face.z));
	if(end<=begin) discard;
	int n=int(clamp((end-begin)*(1.+.41*quality),4.,9.+4.*quality));
	float step_length=(end-begin)/float(n);
	float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 p=eye+ray*(begin+(.26+.48*jitter)*step_length);
	float trans=1.;
	vec3 result=vec3(0.);
	// A high tactical view looks through the cloud to keep silhouettes readable.
	float clarity=1.-.94*smoothstep(.19,.83,abs(ray.y));
	for(int i=0;i<n;i++) {
		float h=p.y+5.;
		vec2 q=p.xz+vec2(.16+.12*wind,-.066)*h;
		float d=length(q)/radius;
		if(d<1.19 && h>.0){
			vec3 flow=vec3(q.x-period*(.88+wind),h+.57*period,q.y+.64*period);
			vec3 scroll=textureLod(eddies,flow*.016,0.).rgb-.5;
			vec3 cloud=textureLod(eddies,flow.zxy*.047+scroll.zxy*.084,0.).rgb-.5;
			float mass=scroll.x+.521*cloud.y;
			float belly=smoothstep(3.44,6.09,h+mass*3.59);
			float wisps=smoothstep(.4,2.6,h)*(1.-belly)*smoothstep(-.071,.346,mass);
			float edge=(1.-smoothstep(.38,1.14,d-.25*mass));
			float density=(.029+.563*belly*clarity+.161*wisps)
				*edge*power*(1.-smoothstep(7.24,10.,h))*smoothstep(-.16,.89,h)*(.86+.66*mass);
			vec3 hue=mix(vec3(.009,.013,.017),vec3(.121,.179,.215),clamp(.24+.95*scroll.z+.66*cloud.g+.35*(1.-edge),.0,1.));
			hue+=vec3(.78,.87,.97)*flash*belly;
			hue*=1.-.64*night;
			float weight=1.-exp(-step_length*density);
			result+=trans*weight*hue;
			trans*=1.-weight;
		}
		p+=step_length*ray;
	}
	ALBEDO=result/max(1.-trans,.00001);
	ALPHA=(1.-trans)*(.72+.16*clarity);
}
