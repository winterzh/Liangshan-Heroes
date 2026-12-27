shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler3D eddies : filter_linear, repeat_enable;
uniform sampler2D depth_field : filter_linear, repeat_disable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 chart_extent=vec2(120.);
uniform float clock;
uniform float wind;
uniform float air_time;
uniform float night;
// A berthed hull on the estuary follows the very same vertices as its water tile.
// Other fleets use the original campaign waves and visibility textures.
uniform float basin_scale=0.;
#include "res://shaders/swell90.gdshaderinc"
varying vec2 world;
varying vec2 axis;
varying vec2 d;
varying vec4 info;

float wave(vec2 p,float t){
	return sin(p.x*1.72-t*1.35+sin(.98*p.y))*.53+sin(p.x*.83+p.y*2.53-t*1.77)*.29+cos(p.y*.71+p.x*3.6-t*2.31)*.18;
}

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	axis=INSTANCE_CUSTOM.zw;
	d=VERTEX.xz-INSTANCE_CUSTOM.xy;
	info=COLOR;
	if(basin_scale>0.){
		vec3 phase=basin_phase90(world/basin_scale,air_time*(.72+.95*wind));
		VERTEX.y+=dot(sin(phase),basin_amplitude90(wind,0.))*basin_scale+.006;
	}else{
		VERTEX.y+=wave(world,air_time*1.07+wind*.39)*(.021+wind*.147)+.0075;
	}
}
void fragment(){
	float speed=info.r;
	float heat=info.g;
	float sink=info.b;
	float scale=info.a;
	vec2 p=vec2(dot(d,vec2(axis.y,-axis.x)),dot(d,axis))/scale;
	float r=length(d);
	float z=-p.y;
	float x=abs(p.x);
	if(z < -3.1 && heat<.01 && sink<.01) discard;
	if(r>5.9 && speed<.01) discard;
	float wet=basin_scale>0.?1.:texture(depth_field,world/chart_extent).r;
	float visible=basin_scale>0.?1.:texture(sight,world/chart_extent).r;
	if(wet<.01 || visible<.5) discard;
	float motion=mix(.23,1.72,speed);
	vec3 stream=texture(eddies,vec3(p.x*1.88,z*1.43-clock*motion,clock*.47)/32.).rgb;
	vec3 froth=texture(eddies,vec3(p.x*8.62,z*6.03-clock*motion*4.,clock*1.51)/32.).rgb;
	float mixin=stream.x*.62+froth.g*.38;
	float side=length(p*vec2(.901,.376));
	float contact=(1.-smoothstep(.63,1.53,side))*(1.-smoothstep(.56,1.,sink));
	float edge=abs(side-.86+.18*(mixin-.5));
	float crests=smoothstep(.53,.79,mixin)*(1.-smoothstep(.01,.145+.123*speed,edge));
	crests*=basin_scale>0.?.73:.33+.77*speed;
	float flank=abs(x-(.717+.25*z)+.31*(stream.g-.5));
	float span=smoothstep(-1.9,.2,z)*(1.-smoothstep(2.2,6.3,z));
	float vortex=smoothstep(.26,.73,mixin)*span*(1.-smoothstep(.0,.31+.066*z,flank));
	float bands=cos((flank+stream.z*.39)*13.+.6*clock);
	vortex+=.18*span*(1.-smoothstep(.0,.8,flank))*smoothstep(.17,.77,bands);
	float trail=smoothstep(1.81,2.84,z)*(1.-smoothstep(2.4,6.27,z))
		*(1.-smoothstep(.18,1.06,x+stream.b-.44))*smoothstep(.38,.74,mixin);
	float foam=min(.91,crests+speed*(vortex*1.38+1.16*trail));
	if(sink>.01) {
		float drift=abs(r-1.05-4.12*sink+stream.x*.36);
		foam+=.85*(1.-smoothstep(.0,.39,drift))*smoothstep(.34,.67,mixin)*(1.-smoothstep(.56,1.,sink));
	}
	vec3 light=vec3(0.);
	float shimmer=0.;
	if(heat>.01) {
		vec2 view=normalize(CAMERA_POSITION_WORLD.xz-world+d+vec2(.0001));
		vec2 stripe=vec2(dot(d,vec2(view.y,-view.x)),dot(d,view));
		vec3 flick=texture(eddies,vec3(stripe.x*1.46,stripe.y*8.13,clock*2.13)/32.).rgb;
		float rim=1.-smoothstep(.0,3.78,r+.87*(stream.g-.5));
		float glare=smoothstep(-.9,.32,stripe.y)*(1.-smoothstep(1.74,6.12,stripe.y));
		glare*=1.-smoothstep(.06,1.84,abs(stripe.x+(stream.x-.5)*1.3));
		glare*=smoothstep(.12,.75,.43*froth.g+.57*flick.r);
		shimmer=heat*clamp(.59*rim+.859*glare,.0,1.);
		light=vec3(.47,.051,.005)+smoothstep(.44,.86,flick.r*.72+froth.r*.28)*vec3(2.12,.328,.018);
	}
	float dark=.56*contact;
	float alpha=max(dark,max(foam,.66*shimmer));
	vec3 reflection=vec3(.006,.014,.012)*dark+vec3(.52,.655,.635)*foam*(1.-.72*night)+light*shimmer;
	ALBEDO=reflection/max(.001,alpha);
	ALPHA=alpha*smoothstep(.01,.17,wet)*smoothstep(.5,.91,visible);
}
