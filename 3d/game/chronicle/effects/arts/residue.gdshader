shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never,shadows_disabled;

#include "res://chronicle/effects/ground.gdshaderinc"
#include "res://chronicle/effects/cinders.gdshaderinc"
uniform int kind=0;
uniform float extent=1.;
uniform vec3 tone:source_color=vec3(1.);
uniform vec3 clock=vec3(.0,1.,1.);
varying vec2 q;
varying vec2 xz;

void vertex(){
	q=VERTEX.xz;
	vec3 at=MODEL_MATRIX[3].xyz;
	VERTEX.xz*=extent;
	xz=at.xz+VERTEX.xz;
	VERTEX.y=max(.022,ground(xz))+.059-at.y;
}

float cut(float d,float w){
	float width=clamp(fwidth(d)*.69,.001,.045);
	return 1.-smoothstep(max(.0,w-width),w+width,abs(d));
}

void fragment(){
	float r=length(q);
	if(r>1.)discard;
	float a=atan(q.y,q.x+.00001);
	float pix=clamp(fwidth(r),.002,.023);
	float age=clock.x;
	float beat=clock.y;
	float noise=coal(xz*1.28);
	float fine=coal(xz*5.16+noise*.48);
	float vein=coal(xz*2.31+vec2(3.42,1.77));
	float f=noise+.31*(fine-.5);
	float body=1.-smoothstep(.68,.99,r+(f-.5)*.13);
	float sheen=.0;
	float density=.18;
	vec3 charred=vec3(.032,.017,.011);
	vec3 hot=tone;
	if(kind<=1){
		// Only the arrows themselves mark exact landings. Heat seeps into
		// irregular patches of soil instead of a second grid of drawn holes.
		vec2 grain=kind==0?xz:vec2(.8*xz.x+.6*xz.y,.8*xz.y-.6*xz.x);
		float grit=coal(grain*vec2(9.8,18.6)+vec2(noise,vein)*1.43);
		float charred_soil=smoothstep(.34,.69,noise+(.21*vein+.32*fine-.265));
		float mottles=smoothstep(.37,.79,vein+.24*(grit-.5));
		float ash=smoothstep(.51,.78,fine+.47*(grit-.5));
		float heat=1.-smoothstep(.0,.063+pix,abs(.53-.17*(grit-.5)-fine));
		sheen=.67*heat*mottles*charred_soil+.23*ash*charred_soil;
		density=.025+charred_soil*(.24+.21*mottles+.14*ash);
		charred=mix(vec3(.017,.009,.006),vec3(.13,.095,.071),grit*ash);
		hot=mix(vec3(.81,.071,.008),tone*1.34,.53*grit+.36*beat);
	}else if(kind==2||kind==17){
		float spike=sin((kind==2?7.:13.)*a+1.62*noise-.7*fine);
		float cleft=cut(spike,.045+.19*(1.-r));
		float crack=cut(vein+.27*noise-.586,.029)*(1.-smoothstep(.18,.72,abs(spike)));
		float course=kind==2?1.-r:r;
		float run=.19+.81*pow(.5+.5*cos(course*14.+age*4.+noise),4.);
		sheen=(cleft+crack)*run;
		density=(kind==2?.37:.17)+.19*crack+.26*cleft;
		charred=vec3(.013,.011,.025);
	}else if(kind==3||kind==4){
		vec2 st=abs(q);
		float bevel=length(vec2(st.x*.86-.079,st.y-.044));
		float barb=cut(bevel-.55,.032)*(1.-smoothstep(.23,.33,st.y));
		float hook=cut(st.x-.17-.42*st.y,.042)*(1.-smoothstep(.3,.58,st.y));
		float teeth=cut(vein-.51,.034);
		float bars=cut(abs(st.x-.37)-.18,.027);
		sheen=kind==3?max(barb,hook):max(teeth*.53,bars*smoothstep(.13,.59,noise));
		density=.33+.18*noise;
	}else if(kind==5||kind==7||kind==14||kind==15){
		// Viscous pitch, green venom and miasma retain different edges.
		float basin=f+.11*vein+.04*sin(age*4.+fine*16.);
		float lip=cut(basin-.519,.042);
		float puddle=smoothstep(.4,.56,basin);
		float shade=kind==7?.1:.27;
		charred=mix(vec3(.011,.008,.004),tone*shade,puddle);
		if(kind==15)charred=vec3(.087,.026,.126)*(1.1+noise);
		density=.155+puddle*(kind==7?.47:.29);
		float bulge=sin(19.*r+a*4.-age*3.2+3.3*noise);
		float cell=cut(fine-.57,.048)*smoothstep(.37,.87,noise);
		sheen=kind==7?lip*(.36+.64*vein):cell*.49+.24*lip+.22*max(.0,bulge)*puddle;
		if(kind==14)sheen+=cut(r-.54-.14*cos(7.*a),.019)*vein;
		if(kind==15)hot=mix(tone,vec3(.37,.99,.23),cell);
	}else if(kind==8||kind==13){
		vec2 p=vec2(abs(q.x)+abs(q.y),abs(abs(q.x)-abs(q.y)))*.7071;
		float seal=cut(p.y-.105,.021)+.51*cut(p.x-.66,.057);
		float knot=cut(length(q-vec2(.29,.0))-.39,.015)+cut(length(q+vec2(.29,.0))-.39,.015);
		sheen=kind==8?seal*(1.-smoothstep(.64,.77,p.x)):knot;
		density=.13+.19*noise+.17*sheen;
		charred=vec3(.052,.013,.053);
	}else if(kind==9||kind==11){
		float turns=kind==11?3.:7.;
		float wind=sin(turns*a-4.14*r-age*(kind==11?3.:.51)+.42*noise);
		float spine=cut(wind,.084);
		float plume=cut(wind-.13,.175)*smoothstep(.4,.97,cos(59.*r+2.*wind));
		sheen=(spine+plume*.7)*smoothstep(.04,.29,r);
		density=.068+.18*noise;
		if(kind==11)hot=mix(tone,vec3(1.4,.18,.042),.5+.5*sin(a+age*1.13));
	}else if(kind==10){
		vec2 p=vec2(abs(q.x),q.y);
		float horns=cut(length((p-vec2(.23,-.18))*vec2(1.,.74))-.38,.048)*smoothstep(.15,.31,p.x);
		float eyes=cut(p.y+.23*(p.x-.24)-.16,.047)*(1.-smoothstep(.066,.18,abs(p.x-.24)));
		sheen=horns*(.4+.6*noise)+eyes+cut(vein-.5,.066)*.27;
		charred=vec3(.044,.014,.033);
		density=.24+.3*noise;
	}else if(kind==12){
		float lane=r-.62-.045*cos(a*3.);
		float link=length(vec2(max(.0,abs(fract(a*2.2281692)-.5)-.19)*.28,lane));
		sheen=cut(link-.043,.023)*(.49+.5*sin(a*3.+age*4.))+.36*cut(lane,.017);
		density=.11+.15*noise+.31*cut(lane,.094);
	}else{
		// Dark brass plates and splines under the moving, physical mechanism.
		float shaft=cut(r-.183,.014);
		float casing=cut(r-.38,.065);
		float groove=abs(fract(3.8197186*a)-.5);
		float notch=cut(groove-.23,.061)*casing;
		float rib=cut(r-.456,.011)*smoothstep(.08,.24,groove);
		sheen=(shaft+.54*notch+.57*rib)*(.64+.34*sin(4.*a+age*3.74));
		charred=mix(vec3(.013,.019,.022),vec3(.126,.071,.026),.51*noise+casing*.31);
		density=.058+.43*(1.-smoothstep(.24,.49,r))+.24*notch;
	}
	float rim=cut(r-(1.-1.87*pix),max(.0037,pix*.72));
	float sheen_run=pow(max(.0,cos(6.*a+age*1.47)),9.);
	float warning=.27+.22*noise+.16*beat+.24*sheen_run;
	warning*=.84+.16*smoothstep(.11,.52,vein);
	float stain_edge=(1.-smoothstep(.81,.992,r))*smoothstep(.7,.976,r);
	density+=.09*stain_edge;
	float stains=clamp(density*body,.0,.68);
	float lit=clamp(sheen*(.36+.48*beat)*(.53+.41*fine)*body+rim*warning,.0,.86);
	float opacity=mix(stains,1.,lit);
	vec3 color=mix(charred,hot*(1.+.44*beat),lit/max(.0001,opacity));
	ALBEDO=color;
	ALPHA=opacity*clock.z*(1.-smoothstep(1.-pix,1.,r));
}
