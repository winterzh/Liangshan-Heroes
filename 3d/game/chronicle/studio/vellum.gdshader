shader_type canvas_item;
render_mode unshaded;
// The texture is a compact cartographic key. RGB holds the author's swatch,
// alpha is an exact terrain index + 1. Never interpolate across tile borders.
uniform float pixels = 18.0;
uniform bool grid_enabled = true;

float seed(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 f=fract(p);
	vec2 i=floor(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(seed(i),seed(i+vec2(1,0)),f.x),mix(seed(i+vec2(0,1)),seed(i+vec2(1)),f.x),f.y);
}
float stroke(float d,float w,float aa) {
	return 1.0-smoothstep(w-aa,w+aa,abs(d));
}
float shore(float d,vec4 neigh,float same,float aa) {
	// Neighbouring land and water share an engraved bank.
	float water=1.0-step(.006,neigh.a);
	return abs(same-water)*(1.0-smoothstep(0.0,0.20+aa,d));
}
void fragment() {
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec2 f=fract(p);
	vec2 i=floor(p);
	vec2 center=(i+.5)*TEXTURE_PIXEL_SIZE;
	vec4 v=texture(TEXTURE,center);
	vec3 color=v.rgb;
	int t=int(round(v.a*255.0))-1;
	float aa=.65/max(pixels,2.0);
	float h=seed(i);
	float a=grain(p*.192);
	float b=grain(p*2.3);
	float d=seed(floor(p*max(2.,pixels)));
	color*=.918+.135*a+.041*b+.054*(d-.5);
	float wet=float(t==0);
	float bank=0.0;
	bank=max(bank,shore(f.x,texture(TEXTURE,center-vec2(TEXTURE_PIXEL_SIZE.x,0.)),wet,aa));
	bank=max(bank,shore(f.y,texture(TEXTURE,center-vec2(0.,TEXTURE_PIXEL_SIZE.y)),wet,aa));
	bank=max(bank,shore(1.-f.x,texture(TEXTURE,center+vec2(TEXTURE_PIXEL_SIZE.x,0.)),wet,aa));
	bank=max(bank,shore(1.-f.y,texture(TEXTURE,center+vec2(0.,TEXTURE_PIXEL_SIZE.y)),wet,aa));
	float detail=smoothstep(5.0,12.0,pixels);
	if (t==0 || t==1 || t==2) {
		float line=fract(2.5*p.y+.097*sin(4.5*p.x+3.*a)+.38*a);
		float ripple=stroke(line-.5,.03,aa*2.5)*smoothstep(.50,.83,grain(p*vec2(.74,3.8)));
		color+=vec3(.146,.162,.128)*ripple*detail;
		color+=vec3(.095,.105,.074)*bank;
	} else {
		color*=1.0-.20*bank;
	}
	if (t==6) {
		// A canopy is three layers of dry ink with a narrow trunk.
		vec2 w=f-vec2(.44+.12*h,.48+.16*fract(h*30.));
		float dark=stroke(max(abs(w.x)*.87,abs(w.y-.21)*.28),.039,aa);
		float tree=1.0-smoothstep(.197-aa,.197+aa,abs(w.x)+.56*abs(w.y+.11));
		tree=max(tree,1.-smoothstep(.27-aa,.27+aa,abs(w.x)+.78*abs(w.y-.08)));
		color=mix(color,vec3(.094,.231,.176),detail*max(dark,tree)*.73);
		color+=vec3(.32,.34,.21)*tree*step(w.x+.3*w.y,-.09)*detail*.50;
	} else if (t==3 || t==4 || t==13) {
		vec2 w=f-vec2(.2+.52*h,.35+.32*fract(h*24.));
		float frond=max(stroke(w.x-.36*w.y,.025,aa),stroke(w.x+.64*w.y,.024,aa));
		frond*=smoothstep(.17,.31,h)*(1.-smoothstep(.185-aa,.21+aa,abs(w.y)));
		color*=1.0-detail*frond*(t==3?.30:.095);
	} else if (t==8 || t==9) {
		float peak=abs(f.x-.50)*.92+.24;
		float trace=stroke(f.y-peak,.031,aa)*smoothstep(.05,.23,min(f.x,1.-f.x));
		float rock=smoothstep(peak,peak+.14,f.y)*(1.-smoothstep(.65,.80,f.y));
		color*=1.-detail*(.29*trace+.16*rock*step(f.x,.5));
	} else if (t==12 || t==14 || t==7 || t==10 || t==11) {
		float slat=fract((t==12?f.y+.4*f.x:f.y)*3.0);
		float seam=stroke(slat-.5,.05,aa*2.0);
		if (t==10 || t==11 || t==7) {
			seam=max(seam,stroke(fract(f.x*2.+.5*floor(f.y*3.))-.5,.045,aa*1.8));
		}
		color*=1.0-seam*.146*detail;
	}
	if (grid_enabled && pixels>4.0) {
		vec2 edge=min(f,1.-f)*pixels;
		float line=1.-smoothstep(.02,.87,min(edge.x,edge.y));
		vec2 group=min(mod(p,5.),5.-mod(p,5.))*pixels;
		float major=1.-smoothstep(.04,1.1,min(group.x,group.y));
		color*=1.-(.218*line+.124*major)*smoothstep(4.,8.,pixels);
	}
	COLOR=vec4(color,1.);
}
