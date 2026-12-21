shader_type spatial;
uniform float extent = 1.;
uniform vec3 slate : source_color = vec3(0.27,0.32,0.32);
uniform vec3 brass : source_color = vec3(0.76,0.57,0.32);
uniform float ritual : hint_range(0,1) = 0.0;
varying vec3 local;

float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.11369,.10733,.10311));
	q+=dot(q,q.zyx+19.19);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 st) {
	vec2 i=floor(st);
	vec2 f=fract(st);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float strip(float x, float w) {
	float aa=max(.0004,fwidth(x)*.6);
	return 1.-smoothstep(w-aa,w+aa,abs(x));
}
void vertex() {
	local=VERTEX;
}
void fragment() {
	vec2 p=local.xz/extent;
	float r=length(p);
	float a=atan(p.y,p.x);
	float t=fract(a*1.27323954+.5)-.5;
	float curl=grain(p*3.9)+.49*grain(p*12.)+.17*grain(p*45.);
	float freckles=grain(p*165.);
	vec3 base=slate*mix(.5,1.13,curl*.76+.37*freckles);
	float rings=strip(r-.68,.003)+strip(r-.711,.005)+strip(r-.972,.0035)+strip(r-1.02,.008)+strip(r-1.29,.005);
	float radial=strip(t,.003)*step(.99,r);
	float inlay=strip(t,.0018)*step(.715,r)*step(r,.968);
	float d0=strip(r-.817,.014);
	float d1=strip(r-.865,.014);
	float d2=strip(r-.913,.014);
	float id=floor(a*1.27323954+.5)+4.;
	float bars=step(abs(t),.18)*(d0*step(.018*mod(id,2.),abs(t))+d1*step(.018*mod(floor(id/2.),2.),abs(t))+d2*step(.018*mod(floor(id/4.),2.),abs(t)));
	float petals=strip(r-.587+.041*cos(a*8.),.0032)+strip(r-.56+.05*cos(a*8.),.0021);
	float gold=clamp(rings+inlay+bars+petals,0.,1.)*step(.02,local.y);
	float joints=strip(r-.76,.003)+strip(r-1.239,.007)+radial;
	base*=1.-.67*clamp(joints,0.,1.);
	base*=.63+.37*smoothstep(.02,.51,r);
	ALBEDO=mix(base,brass*(.72+.3*freckles),gold*.91);
	ROUGHNESS=.77-.37*gold;
	METALLIC=.56*gold;
	EMISSION=gold*ritual*vec3(1.25,.72,.22);
}
