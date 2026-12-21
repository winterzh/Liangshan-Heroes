shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://chronicle/effects/ground.gdshaderinc"
#include "res://chronicle/effects/cinders.gdshaderinc"
#include "res://chronicle/effects/arts/twin_hearth78.gdshaderinc"
uniform int fuel=1;
uniform vec2 fuel_axis=vec2(1.,0.);
uniform float extent=1.;
uniform float age=0.;
uniform float fade=1.;
uniform bool banked=false;
uniform int rim_count=0;
uniform vec3 rim_planes[8];
uniform sampler2D lit_cells : hint_default_white, filter_nearest, repeat_disable;
uniform vec4 lit_rect=vec4(0.);
varying vec2 local;
varying vec2 world_xz;
varying vec4 chip;

void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	// The plane starts at y=0. Raised faces are the fired clay, char and scraps.
	bool raised=VERTEX.y>0.;
	chip=vec4(COLOR.rgb,raised?1.:0.);
	if(!raised){VERTEX.xz*=extent;}
	world_xz=center.xz+VERTEX.xz;
	vec2 side=vec2(-fuel_axis.y,fuel_axis.x);
	local=vec2(dot(VERTEX.xz,fuel_axis),dot(VERTEX.xz,side))/extent;
	VERTEX.y+=max(.025,ground(world_xz))+.083-center.y;
}

float line_at(float d,float width,float px){
	return (1.-smoothstep(max(.0,width-px),width+px,abs(d)))*min(1.,1.87*width/px);
}

float fronts(float time){
	float f=fract(time);
	return smoothstep(.0,.064,f)*(1.-smoothstep(.064,.34,f));
}

// A discontinuous, forked spirit trail. The knees, two ends and timing match
// the five splashes made at release. Distances are fractions of the real range.
float wick(vec2 q,vec2 a,vec2 b,float px){
	vec2 v=b-a;
	float u=clamp(dot(q-a,v)/max(.0001,dot(v,v)),.0,1.);
	return line_at(length(q-a-u*v),.009+.012*(1.-u),px);
}

vec4 burn(vec2 q,float r,float px){
	vec2 ground_uv=world_xz*.86;
	float grit=coal(ground_uv*3.78);
	float charred=coal(ground_uv+grit*.34);
	float wobble=.5+.5*sin(age*6.9+12.*charred+grit*4.);
	float boundary=clamp(max(.055/extent,.84*px),.003,.034);
	float rim=line_at(1.-r-1.32*boundary,boundary*.84,px);
	// Cut the outline alone, in the same local basis as the painted bed.
	// Both sides feather at the common chord. The radius and fog clip stay exact.
	if(rim>0. && rim_count>0){
		float cut=-2.;
		for(int i=0;i<8;i++){
			if(i>=rim_count){break;}
			vec3 plane=rim_planes[i];
			cut=max(cut,dot(q,plane.xy)-plane.z);
		}
		rim*=1.-smoothstep(-px,px,cut);
	}
	float lit=smoothstep(.0,.076,age-.3*r);
	float hot=.0;
	float stain=.0;
	float flash=.0;
	float opacity=.48;
	float edge=.82;
	vec3 soot=vec3(.033,.014,.008);
	vec3 fire=vec3(1.83,.21,.012);
	vec3 core=vec3(2.45,.83,.128);
	vec3 clay=vec3(.16,.055,.023);
	if(fuel==1){
		// Wang Ying. Seven jets leave an oily fan with a puddle at each end.
		// Heat runs back up the wet streaks towards the neck of the jug.
		float a=atan(q.y,q.x+.00001);
		float j=clamp(floor(a/.53+3.5),0.,6.);
		float tilt=(j-3.)*.53;
		vec2 dir=vec2(cos(tilt),sin(tilt));
		float x=dot(q,dir);
		float span=.73+.2*sin(j*2.67);
		float along=clamp(x/span,.0,1.);
		float bend=sin(j*3.71)*.39*sin(PI*along)/extent;
		float z=dot(q,vec2(-dir.y,dir.x))-bend+.028*(grit-.5);
		float d=length(vec2(x-clamp(x,.0,span),z));
		float wet=.034+.042*along+.036*charred;
		float oil=1.-smoothstep(wet*.42,wet*1.42+px,d);
		float pool=1.-smoothstep(.041,.152+px,length(q-dir*span)+.084*(grit-.5));
		float pulse=fronts(age*.79+.67*along+.211*j);
		float lip=line_at(d-wet*.66,.012,px);
		stain=max(max(oil,pool),1.-smoothstep(.06,.44,r));
		hot=(.24+.49*wobble)*pool+(.22+.69*pulse)*lip;
		flash=stain*pulse*(.47+.57*grit);
		soot=vec3(.012,.008,.01)+vec3(.068,.061,.078)*smoothstep(.68,.87,grit)*wobble;
		fire=vec3(1.98,.105,.005);
	}else if(fuel==2){
		// Zhu Gui. A web of cracks crosses wet, interrupted lanes of wine.
		float a=atan(q.y,q.x+.00001);
		float j=mod(floor(a*5./TAU+.5)+5.,5.);
		float tilt=j*TAU*.2+.31*cos(3.72*j);
		vec2 knee=vec2(cos(tilt),sin(tilt))*(.41+.16*sin(2.17*j));
		float kink=tilt+.48*cos(j*2.);
		vec2 tip=vec2(cos(kink),sin(kink))*(.79+.15*sin(4.54*j));
		vec2 fork=knee+vec2(cos(tilt+.87),sin(tilt+.87))*.23;
		vec2 w=q+.019*(vec2(charred,grit)-.5);
		float wet=max(wick(w,vec2(.0),knee,px),max(wick(w,knee,tip,px),.73*wick(w,knee,fork,px)));
		float drops=.5+.5*cos(53.*r+2.73*j+2.64*charred);
		float pulse=fronts(age*.91-r*.81-.107*j+.09);
		float seam=line_at(charred+.094*grit-.57,.019,px*extent*.31);
		float cask=1.-smoothstep(.03,.161,length(q-knee)+.04*(grit-.5));
		stain=clamp(cask+wet+smoothstep(.17,.62,charred),.0,1.);
		hot=wet*(.4+.6*smoothstep(.05,.38,drops))+seam*(.23+.51*wobble);
		flash=(.92*wet+.46*seam+.49*cask)*pulse;
		soot=vec3(.023,.009,.016);
		clay=vec3(.113,.028,.018);
		fire=vec3(1.81,.39,.038);
		core=vec3(2.4,1.47,.49);
	}else if(fuel==3){
		// A torn dispatch. Narrow folded strips of paper curl and burn inward.
		float a=atan(q.y,q.x+.00001);
		float j=floor(a*7./TAU+.5);
		float tilt=j*TAU/7.;
		vec2 d=vec2(cos(tilt),sin(tilt));
		vec2 sheet=vec2(dot(q,d),dot(q,vec2(-d.y,d.x)));
		sheet.y+=.047*sin(4.2*sheet.x+2.16*j);
		float border=max(abs(sheet.x-.507)-.294,abs(sheet.y)-.089)+.036*(grit-.5);
		float curl=fronts(age*.69+r*.6+j*.17);
		stain=1.-smoothstep(-px,px,border);
		hot=line_at(border,.014,px)*(.43+.42*wobble);
		flash=stain*(.26+.71*curl)*smoothstep(.23,.56,grit);
		soot=vec3(.227,.088,.017);
		fire=vec3(1.92,.58,.045);
		core=vec3(2.68,1.87,.54);
	}else if(fuel==4){
		// A sunk blast crater with cracks in the upturned edge and hot iron.
		float a=atan(q.y,q.x+.00001);
		float pit=r+.099*(charred-.5)+.024*sin(a*7.);
		float ridge=line_at(pit-.345,.058,px);
		float spoke=abs(fract(a*11./TAU+.064*grit)-.5);
		float split=line_at(spoke*r,.016,px)*smoothstep(.12,.35,r)*(1.-smoothstep(.49,.88,r));
		stain=1.-smoothstep(.231,.398,pit);
		hot=ridge*(.46+.34*grit)+split*.47;
		flash=(split+.64*ridge)*fronts(.63*age-.71*r+.21*charred);
		soot=vec3(.007,.005,.007);
		clay=vec3(.103,.076,.058);
		fire=vec3(1.89,.116,.006);
		opacity=.61;
	}else if(fuel==5){
		// Three cords each way. The inner braid alternates over and under.
		vec2 strand=q+.016*sin(q.yx*13.7);
		vec2 lanes=clamp(round(strand/.47),vec2(-1.),vec2(1.));
		vec2 delta=abs(strand-.47*lanes);
		float tied=1.-smoothstep(.023,.107,length(delta));
		float cross_line=min(delta.x,delta.y);
		float fuse=line_at(cross_line,.022,px);
		float braid=.5+.5*cos(171.*(q.x+q.y));
		stain=line_at(cross_line,.072,px);
		hot=fuse*(.48+.32*braid)+tied*.53;
		flash=fronts(age*.86+.59*r+.096*(lanes.x+lanes.y))*(fuse+tied);
		fire=vec3(1.97,.242,.014);
	}else if(fuel==6){
		// A world-anchored pair of spines flows across all overlapping patches.
		float t=dot(world_xz,fuel_axis);
		vec2 ribs=snake_tracks(t);
		vec2 dy=q.y-ribs+.123*(charred-.5)+.041*(grit-.5);
		float d=min(abs(dy.x),abs(dy.y));
		float scale_size=.041+.028*(charred-.5);
		float scales=.5+.5*cos(t*9.7+q.y*6.4+2.6*charred);
		stain=1.-smoothstep(.02,.21,d);
		float ember=.24+.76*smoothstep(.3,.58,charred);
		hot=line_at(d,scale_size,px)*(.34+.67*scales)*ember;
		flash=stain*fronts(.61*age-.143*t+.23*q.y+.36*grit)*.68*ember;
		soot=vec3(.016,.007,.005);
		fire=vec3(1.92,.185,.011);
		opacity=.33;
		edge=.51;
	}else{
		// Scattered fireflies rise from two shallow heel prints.
		vec2 heel=vec2(abs(q.x)-.239,q.y+.18*sign(q.x));
		float sole=length(heel*vec2(1.,.46));
		// 脚掌比足跟宽。鞋底断开的两道棱留在灰里，边缘呈暗橙色。
		float grit_shift=.071*(grit-.5);
		float width=.107+.042*smoothstep(-.12,.25,heel.y);
		float contour=sole-width+grit_shift;
		float tread=line_at(abs(heel.y+.034)-.151,.038,px);
		stain=1.-smoothstep(-.041,.118,contour);
		hot=(line_at(contour,.023,px)*.51+tread*stain*.34)*(.21+.56*wobble);
		flash=fronts(age*1.07+grit)*smoothstep(.55,.81,charred);
		soot=vec3(.012,.006,.002);
		core=vec3(2.28,1.54,.21);
		opacity=.29;
		edge=.46;
	}
	float body=(1.-smoothstep(.84,.99,r+.08*(charred-.5)))*lit;
	float scale=banked?1.23:1.;
	float chips=smoothstep(.44,.89,charred+.27*(grit-.5));
	vec3 ink=mix(clay*(.44+.91*grit),soot,clamp(.24+.73*stain,.0,1.));
	ink+=fire*(.161*chips*wobble+hot*.73)*scale+core*flash*.79*scale;
	ink+=core*.31*(1.-smoothstep(.04,.24,age-.31*r));
	float base=body*clamp(opacity+.17*stain+.28*hot+.27*flash,.0,.93);
	float outline=edge*rim;
	float alpha=mix(base,1.,outline);
	return vec4(mix(ink,mix(fire,core,.29),outline/max(.001,alpha)),alpha);
}

void fragment(){
	float r=length(local);
	float px=clamp(.64*max(length(dFdx(local)),length(dFdy(local))),.0007,.049);
	if(r>1.){discard;}
	if(lit_rect.z>0. && textureLod(lit_cells,(world_xz-lit_rect.xy)*lit_rect.zw,0.).r<.5){discard;}
	if(chip.a>.5){
		float reflection=.55+.45*sin(age*5.1+dot(world_xz,vec2(2.4,.63)));
		ALBEDO=chip.rgb*(.65+.87*reflection)+vec3(.086,.016,.003)*reflection;
		ALPHA=.96*fade*smoothstep(.18,.57,age);
	}else{
		vec4 bed=burn(local,r,px);
		ALBEDO=bed.rgb;
		ALPHA=min(.96,bed.a*fade);
	}
}
