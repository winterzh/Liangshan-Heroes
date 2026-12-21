shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled;

// Particles bound a small volume of burning brush. In local space the root
// is fixed at y=-.5. The particle basis carries wind shear and terrain height.
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform int slices=8;
varying flat vec4 identity;
varying flat vec3 eye;
varying flat vec2 fold_axis;
varying vec3 box;

void vertex(){
	identity=INSTANCE_CUSTOM;
	// Each fuel pocket folds along its own axis. Overall wind and outward
	// acceleration still come from the particle basis.
	float turn=identity.y*23.57;
	fold_axis=vec2(cos(turn),sin(turn));
	if(identity.x<3.5){
		// gust keeps a lit tuft at .76 +/- .091 opacity. The outer
		// edge can still be igniting during the first .35 seconds.
		float cooling=smoothstep(.35,.43,identity.w)*(1.-smoothstep(.219,.674,COLOR.a));
		float air=clamp((COLOR.a-.67)*5.5,.0,1.);
		vec3 tint=vec3(.96+.072*fold_axis.x,.79+.24*air+.18*fold_axis.y,.67+.47*air);
		tint+=vec3(.151,.294,.368)*identity.z;
		// Each stationary pocket goes from straw to red before the last
		// embers dim. Apply the gain once, outside the integration loop.
		COLOR.rgb=mix(tint,vec3(.51,.14,.038),cooling);
	}else if(identity.x<4.5){
		vec3 spark=vec3(4.16,.65+identity.y*.74,.078);
		COLOR.rgb=mix(spark,vec3(.92,.037,.002),identity.z*identity.z);
	}else{
		float warmth=1.-identity.z;
		COLOR.rgb=vec3(.31,.068,.012)*(warmth*warmth);
	}
	eye=inverse(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	box=VERTEX;
}

vec3 flow(vec3 p){
	return textureLod(eddies,p*(1./32.),0.).xyz-.5;
}

// The inner stream and the short-lived wrinkled reaction front share the
// same rising perturbation. A second frequency splits the tips as they rise.
vec4 flame(vec3 pos,float age,float phase){
	float h=pos.y+.5;
	vec2 xz=pos.xz*2.;
	if(dot(xz,xz)>.941||h>.99||h<=.0)return vec4(.0);
	vec3 p=vec3(xz.x*2.86,h*2.81-age*4.62,xz.y*2.65)+phase;
	vec3 a=flow(p);
	vec3 b=flow(p.zxy*2.21+a*1.79+vec3(.0,phase,-age*.87));
	vec2 q=xz+(a.xz*.72+b.zy*.21)*(.39+h);
	q+=h*(fold_axis*(.236*sin(phase+9.2*h-age*6.4))+vec2(-fold_axis.y,fold_axis.x)*(.32*a.y));
	// A hot core breaks the crust under the falling star. Reuse both noise
	// lookups for the shear at the top of the rising column.
	float stone=1.-step(2.75,identity.x);
	if(stone>.5){
		// Pinch off rising swirls along the moving fold. The truncation
		// region above and the original sample count stay unchanged.
		float curl=sin(19.3*h+1.47*b.y+phase-age*7.9);
		q+=smoothstep(.07,.78,h)*(fold_axis*(a.z+b.x+.21*curl)+vec2(b.z,-a.x)*.71);
		q+=vec2(-fold_axis.y,fold_axis.x)*(.19*curl+.41*a.y)*smoothstep(.0,.39,h);
	}
	float r=length(q);
	// A fold can separate into two thin tongues while their foot is intact.
	float fold=dot(fold_axis,q)+.83*a.y+.29*b.z;
	float front=1.-smoothstep(.024,.21,abs(abs(fold)-.235+.12*h+.14*b.y));
	float fuel=.582-r*.834-h*.71+.48*a.y+.236*b.x+.37*a.x*h;
	fuel+=stone*(.44*b.z+.71*b.y*h+.21*a.y-.041+.074*fold_axis.x);
	float root=1.-smoothstep(.035,.29,h);
	float streak=front*smoothstep(-.018,.23,fuel+.19*b.y);
	float hot=smoothstep(.004,.276,fuel);
	float core=smoothstep(.19,.47,fuel+.114*b.y)*(.24+.76*front);
	float edge=1.-smoothstep(.61,.97,length(xz));
	float v=edge*smoothstep(.0,.049,h)*(1.-smoothstep(.77,.99,h));
	float density=(smoothstep(-.117,.12,fuel)*(1.19+.69*root)+3.57*streak+hot*.74)*v;
	// Keep the full extinction profile, but restrict yellow heat to the
	// two folded ridges. The cooler skirt is red against the burnt soil.
	vec3 color=mix(vec3(.158,.003,.001),vec3(1.23,.045,.002),hot);
	color+=vec3(1.88,.374,.008)*(streak*streak)+vec3(2.24,1.76,.155)*core;
	color=mix(color,color*vec3(1.17,.72,.71)+vec3(1.56,1.77,.77)*core*core,stone);
	color*=1.-vec3(.46,.67,.78)*root;
	return vec4(color,density);
}

vec4 soot(vec3 pos,float age,float phase,vec3 reflected){
	vec3 p=pos*2.;
	if(dot(p,p)>.941)return vec4(.0);
	vec3 n=flow(p*1.78+phase-vec3(.0,age*1.4,.0));
	vec3 a=flow(p.zxy*3.92+.92*n+phase);
	float noise=n.y*.79+a.z*.43;
	float edge=1.-smoothstep(.43,.97,length(p));
	float d=edge*smoothstep(-.27,.29,.52-length(p+n*.48)+noise*1.47);
	// The dense underside catches reflected fire. The thin upper curls
	// lose that light as they lift, revealing a cooler ash-grey rim.
	float exposed=clamp(.46+.44*p.y-.96*noise,.0,1.);
	vec3 shade=mix(vec3(.016,.011,.009),vec3(.169,.158,.161),exposed);
	shade+=reflected*(.87-.67*p.y);
	return vec4(shade,d*2.46);
}

void fragment(){
	if(COLOR.a<.001)discard;
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	if(CLIP_SPACE_FAR<-.5)z=z*2.-1.;
	vec4 surface=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float clip=length(surface.xyz)/max(.000001,surface.w);
	vec3 ray=box-eye;
	vec3 inv=1./(ray+vec3(.000001));
	vec3 entry=min((-.5-eye)*inv,(.5-eye)*inv);
	float begin=max(.0,max(entry.x,max(entry.y,entry.z)));
	float end=min(1.,clip/max(.00001,length(VERTEX)));
	if(end<=begin)discard;
	vec3 origin=eye+ray*begin;
	vec3 span=ray*(end-begin);
	float left=1.;
	vec3 color=vec3(.0);
	float phase=identity.y*29.57;
	if(identity.x>3.5&&identity.x<4.5){
		float along=clamp(-dot(origin,span)/max(.00001,dot(span,span)),.0,1.);
		float d=length(origin+span*along);
		left=smoothstep(.115,.491,d);
		color=COLOR.rgb*(1.-left);
	}else{
		bool smoke=identity.x>4.5;
		// Reject only segments outside the exact zero-density support of
		// soot() or flame(). Keep all sample centres and step lengths.
		vec3 from=origin;
		vec3 direction=span;
		if(!smoke){from.y=0.;direction.y=0.;}
		float closest=clamp(-dot(from,direction)/max(.0000001,dot(direction,direction)),.0,1.);
		vec3 near_point=from+direction*closest;
		if(dot(near_point,near_point)>.23527)discard;
		int count=smoke?max(3,slices/2):slices;
		float step_size=length(span)/float(count);
		vec3 stride=span/float(count);
		// Static sub-step offsets hide parallel bands in a low-sample
		// grazing view. No frame counter or temporal history is required.
		float offset=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
		vec3 p=origin+stride*(.39+.22*offset);
		for(int k=0;k<12;k++){
			if(k>=count)break;
			vec4 gas=smoke?soot(p,identity.w,phase,COLOR.rgb):flame(p,identity.w,phase);
			float depth=step_size*gas.a;
			float take=left*depth/(1.+depth*(.5+.083333*depth));
			color+=gas.rgb*take;
			left-=take;
			if(left<.026)break;
			p+=stride;
		}
		if(!smoke)color*=COLOR.rgb;
	}
	ALBEDO=color/max(.0001,1.-left);
	ALPHA=clamp((1.-left)*COLOR.a,.0,.985);
}
