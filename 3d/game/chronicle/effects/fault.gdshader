shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float age=0.;
uniform float life=4.;
uniform vec3 ember : source_color = vec3(1.,.54,.12);
uniform vec3 coal : source_color = vec3(.122,.069,.043);
uniform float speed=.225;
uniform float amplitude=1.;
uniform bool undertow = false;
uniform sampler2D ridge_sight : hint_default_white, filter_nearest, repeat_disable;
uniform vec4 ridge_box=vec4(0.);
varying vec3 pos;
float rand(vec2 p){
	vec3 a=fract(p.xyx*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float stone(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rand(i),rand(i+vec2(1.,0.)),f.x),mix(rand(i+vec2(0.,1.)),rand(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(ridge_box.z>0. && texture(ridge_sight,(pos.xz-ridge_box.xy)*ridge_box.zw).r<.5){discard;}
	float lead=age-speed*UV.x;
	float darken=1.-smoothstep(life-.32,life,age);
	float granule=stone(pos.xz*17.);
	float jag=abs(UV.y)*(.93+.24*granule);
	float heat=smoothstep(-.022,.036,lead)*exp(-max(0.,lead)*2.42);
	float seam=1.-smoothstep(.4,.96,jag);
	if(undertow){
		// _cut stores radial reach in x and the signed banks in y. Sweep
		// once, then drain through the same forks before the ground fades.
		float ebb=smoothstep(speed+.035,max(speed+.16,life*.84),age);
		float front=clamp(age/max(speed,.05),0.,1.)-ebb;
		float bank=stone(pos.xz*2.6);
		float crest=1.-smoothstep(.016,.19,abs(UV.x-front+.066*(bank-.5)));
		// The small echoes need fewer patches. The slower foam trails
		// the surge, then travels back with it instead of blinking in place.
		float cells=mix(4.,14.,smoothstep(.07,.235,speed));
		vec2 current=vec2((UV.x-.23*front)*cells+.37*bank,UV.y*.73+bank*2.4);
		float froth=stone(current);
		float strand=abs(UV.y+.41*(froth-.5)+.23*(bank-.5));
		float channel=1.-smoothstep(.02,.54,strand);
		float lips=1.-smoothstep(.025,.16,abs(strand-.39));
		float foam=smoothstep(.53,.79,.71*froth+.2*bank+.09*granule);
		foam*=clamp(channel+.47*lips,0.,1.)*(.34+.66*crest);
		vec3 bed=vec3(.004,.023,.036)+vec3(.011,.043,.051)*granule;
		vec3 flow=vec3(.012,.255,.341)*channel*(.26+.67*froth+crest);
		flow+=vec3(.023,.17,.193)*(lips*(.18+.82*bank)+seam*crest);
		ALBEDO=bed+amplitude*(flow+vec3(.94,1.04,1.01)*foam);
	}else{
		float glint=pow(max(0.,1.-jag*1.21),5.);
		float rim=1.-smoothstep(.0,.128,abs(jag-.405));
		vec3 edge=ember*(.28+.72*granule)*(.25+.75*stone(pos.xz*3.));
		vec3 hot=mix(edge,vec3(1.,.85,.44),.54*heat);
		ALBEDO=coal*(.9+jag*1.13+granule*.54)+edge*rim*.22;
		ALBEDO+=amplitude*(hot*(glint*(.29+heat*3.72)+rim*(.065+.54*heat))+edge*seam*heat*.71);
	}
	ALPHA=darken*clamp(smoothstep(-.025,.018,lead)*seam+.42*heat*(1.-smoothstep(.5,1.,jag)),0.,1.)*COLOR.a;
}
