shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never, depth_test_disabled;
// Hero burn: integrate a seeded flow from near face to opaque scene depth, including hull/sail.
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 half_extent;
uniform vec3 center_shift;
uniform vec2 forward;
uniform vec2 air;
uniform float phase;
uniform float heat;
uniform float fade;
uniform float age;
uniform float night;
uniform float small;
uniform float budget;
uniform mat3 keel;

vec3 turbulence(vec3 p) {
	return textureLod(eddies,p*(1./32.),0.).rgb-.5;
}

vec4 medium(vec3 p) {
	float h=max(.0,p.y);
	float lift=clamp(age*3.97+.76,0.,10.);
	float alive=1.-smoothstep(lift*.64,lift,h);
	float billow=smoothstep(.77,3.54,h);
	float deck=(1.63-.45*small)*(.96+.052*cos(phase*1.2));
	float thrust=1.+small*1.17*(1.-smoothstep(.17,1.2,age));
	// Flight time makes the upper column trail downwind. The firebox stays fixed to the deck.
	vec2 q=p.xz-air*(h*(.18+.087*h));
	q=vec2(dot(q,vec2(forward.y,-forward.x)),dot(q,forward));
	float time=age+phase;
	vec3 flow=vec3(q.x,p.y-age*3.71,q.y);
	vec3 a=turbulence(flow*.913+phase);
	vec3 b=turbulence(flow.zxy*1.79+a*1.5+time*.21);
	vec3 c=turbulence(flow.yzx*3.94+b.zxy*1.31+time*.51);
	float tuft=.56*a.z+.31*b.x+.13*c.z;
	vec2 rooted=q;
	q+=(a.xy+.48*b.zy+.19*c.xy)*(.74+.28*h);
	vec2 widths=mix(vec2(.84,deck),vec2(1.23+.148*h,1.27+.147*h),billow);
	float r=length(q/widths);
	float base=smoothstep(-.23,.29,p.y+tuft*.57);
	float draught=smoothstep(-1.,.28,h-(1.-fade)*6.87);
	float decay=(1.-smoothstep(4.38,8.79,h))*alive*fade*base*draught;
	// Dense charcoal near soot, progressively cooler as air mixes in.
	float sector=.904-r+tuft*1.948;
	float smoke=smoothstep(-.18,.58,sector)*smoothstep(.0,1.63,h)*decay;
	float edge=1.-smoothstep(.0,.64,sector);
	float rim=clamp(1.4*a.y+.75*b.z+.51*c.y+.184*edge+.371,.0,1.);
	vec3 soot=mix(vec3(.006,.005,.006),vec3(.137,.136,.149),rim)
		*(1.-.67*night)*(.78+.097*h);
	soot+=vec3(.275,.032,.007)*exp2(-h*.95)*heat*(1.-rim*.76);
	if (heat<.001 || h>4.711 && small<.5) return vec4(soot,1.)*(smoke*1.67);
	// A flame filament stretches vertically, shifts across the deck and breaks up with height.
	vec2 coil=rooted+.31*a.xy+.13*b.yz;
	vec3 fire_flow=vec3(coil.x*3.71,p.y*1.49-age*5.78,coil.y*3.47);
	vec3 flick=turbulence(fire_flow+vec3(b.xy*.73,phase)+.147*c.zxy);
	float split=abs(q.y/deck);
	float flame_height=.51+(.87+.24*sin(phase*.628))*2.42*heat*thrust;
	float crawl=.12*sin(7.54*split+phase+.74*sin(time*5.189));
	float fuel=1.-r*.86-h/flame_height;
	fuel+=(flick.x*.94+b.y*.52+c.z*.36+tuft*.62)*(.68+.16*h)-crawl;
	// Thin rippled reaction fronts dance in front of the darker, carbon-rich centre.
	float shell=(abs(coil.x)-.51*(1.-.35*split))*1.9;
	float tongues=.91*flick.z+.42*b.y+.61*tuft+.31*c.y-.238*sin(8.74*q.y+time*2.1);
	float sheet=(1.-smoothstep(.036,.328,abs(shell+.55*tongues)));
	sheet*=smoothstep(.17,.47,.74-split*.43-h*.313+tongues*.67);
	float chop=.5+.5*smoothstep(-.26,.04,c.y+.47*flick.x);
	float pulse=.78+.221*sin(phase+age*7.52);
	float core=smoothstep(-.047,.26,fuel)*chop;
	float vigor=smoothstep(-.18,.11,p.y)*alive*heat*(1.-smoothstep(flame_height*.827,flame_height*1.37,h));
	float white=smoothstep(.28,.84,fuel)*(.77+.23*thrust);
	vec3 fire=mix(vec3(.873,.021,.001),vec3(3.04,.311,.006),smoothstep(.09,.56,fuel));
	fire+=vec3(2.51,.947,.055)*white*white*pulse;
	fire=mix(fire,vec3(7.51,1.593,.065),sheet);
	float k=(core*1.83+sheet*3.63)*vigor;
	// Secondary ignition grows along the actual cambered sail and its wooden battens.
	vec3 rig=keel*p;
	float canvas=0.;
	vec3 lick=vec3(0.);
	if (small<.5 && rig.y>.33 && rig.y<4.53 && rig.z>-.41 && rig.z<1.52 && abs(rig.x)<1.57) {
		rig.x-=sin(phase+rig.y*2.31-age*3.36)*.177*smoothstep(.59,3.21,rig.y);
		float arch=1.-smoothstep(.19,1.21,abs(rig.x-.15));
		float spine=.437+.173*arch-.105*rig.x+.045*sin((rig.y-.653)*8.91);
		vec3 cord=turbulence(vec3(rig.x*6.31,rig.y*2.53-age*5.37,phase*1.6)+.89*b);
		vec3 strand=turbulence(vec3(rig.x*13.23,rig.y*6.17-age*6.682,phase*2.18)+cord*1.61);
		float closeness=1.-smoothstep(.017,.279,abs(abs(rig.z-spine+.19*cord.y)-.107));
		float thread=cord.z+.417*flick.y+.289*a.y+c.z*.21+strand.x*.436;
		float heatline=.646-rig.y*.189+.194*abs(rig.x)-.187*abs(rig.x+.131);
		heatline+=thread+.146*sin(9.17*rig.x+phase+.741*a.x)+.12*cos(time*4.29+phase);
		float lick_age=smoothstep(.06,.61,age-rig.y*.362)*smoothstep(.31,.83,rig.y);
		lick_age*=1.-smoothstep(2.49,4.49,rig.y+.51*b.x);
		float burn=(1.-smoothstep(.723,1.29,abs(rig.x-.14)-cord.x*.44))*lick_age*heat;
		canvas=burn*closeness*smoothstep(.139,.455,heatline)*2.32;
		lick=mix(vec3(2.21,.046,.003),vec3(7.94,1.361,.057),smoothstep(.33,.926,heatline));
	}
	float opacity=k+smoke*1.67+canvas;
	return vec4(soot*smoke*1.67+fire*k+canvas*lick,opacity);
}

void fragment() {
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 opaque=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float clip=length(opaque.xyz)/max(.000001,opaque.w);
	vec3 dir=normalize((INV_VIEW_MATRIX*vec4(VERTEX,0.)).xyz);
	vec3 eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	vec3 inv=1./(dir+vec3(.0000001));
	vec3 lo=(half_extent-eye)*inv;
	vec3 hi=(-half_extent-eye)*inv;
	vec3 near_face=min(lo,hi);
	vec3 far_face=max(lo,hi);
	float t0=max(0.,max(max(near_face.x,near_face.y),near_face.z));
	float t1=min(clip,min(min(far_face.x,far_face.y),far_face.z));
	// Clip empty parts of the proxy box. The wind-leaning cone encloses both the flame and the rolling cap.
	vec3 root=eye+center_shift;
	float height_limit=min(8.79,age*3.97+.76);
	float low=heat<.001 ? max(-.28,(1.-fade)*6.87-1.) : -.28;
	vec2 levels=(vec2(low,height_limit)-root.y)*inv.y;
	t0=max(t0,min(levels.x,levels.y));
	t1=min(t1,max(levels.x,levels.y));
	vec2 base=root.xz-air*.631*root.y;
	vec2 tangent=dir.xz-air*.631*dir.y;
	float radius=2.26+.321*root.y;
	float a=dot(tangent,tangent)-pow(.321*abs(dir.y),2.);
	float b=dot(base,tangent)-radius*.321*dir.y;
	float c=dot(base,base)-radius*radius;
	if(a>.0001){
		float det=b*b-a*c;
		if(det<.0) discard;
		float dist=sqrt(det);
		t0=max(t0,(-b-dist)/a);
		t1=min(t1,(-b+dist)/a);
	}
	if(t1<=t0) discard;
	float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	float cursor=t0;
	float left=1.;
	vec3 color=vec3(0.);
	for(int i=0;i<104;i++) {
		vec3 p=root+dir*cursor;
		vec2 q=p.xz-air*max(0.,p.y)*(.18+.087*p.y);
		float footprint=dot(q,q);
		float outer=smoothstep(2.12,4.93,min(footprint-.45*p.y,dot(p.xz,p.xz)));
		float stride=(mix(.684,1.57,smoothstep(3.07,5.38,p.y))+.746*outer)/budget;
		float step_length=min(stride,t1-cursor);
		p+=dir*(step_length*(.43+.14*jitter));
		if(footprint<6.19+1.51*p.y){
			vec4 k=medium(p);
			// [2/2] Padé transmittance, evaluated without a divide by density.
			float optical=step_length*k.a;
			float weight=step_length/(1.+optical*(.5+optical*.08333333));
			color+=left*weight*k.rgb;
			left*=1.-weight*k.a;
			if(left<.023) break;
		}
		cursor+=step_length;
		if(cursor>=t1-.0001) break;
	}
	ALBEDO=color/max(1.-left,.0001);
	ALPHA=1.-left;
}
