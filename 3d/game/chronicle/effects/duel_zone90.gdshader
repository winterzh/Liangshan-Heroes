shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec4 ends;
uniform vec3 zone;
uniform vec4 tint : source_color;
varying vec2 foot;

void vertex(){
	foot=VERTEX.xz;
}

// Width is specified in metres. Beyond the readable range the outer rim
// remains two pixels thick, centred on exactly the same gameplay boundary.
float line90(float dist,float half_width,float pixel){
	float w=max(half_width,pixel*.932);
	return 1.-smoothstep(w-pixel*.55,w+pixel*.49,abs(dist));
}

void fragment(){
	vec2 relative=foot-ends.xy;
	vec2 axis=ends.zw-ends.xy;
	float travel=length(axis);
	vec2 heading=travel<.01?vec2(1.,0.):axis/max(.01,travel);
	float along=dot(heading,relative);
	float across=dot(relative,vec2(-heading.y,heading.x));
	vec2 closest=relative-clamp(along,.0,travel)*heading;
	float r=max(.13,zone.x);
	float phase=zone.y;
	float gap=r-length(closest);
	float pixel=clamp(fwidth(gap),.004,.145);
	vec2 angular=closest/max(.005,length(closest));
	float octant=abs(angular.x*angular.y);
	float diagonal=abs(abs(angular.x)-abs(angular.y))*r;
	float spoke=octant*r;
	vec2 speed=fwidth(vec2(along,across));
	float aa=clamp((speed.x+speed.y)*.57,.006,.151);
	if(gap < -.36){discard;}
	bool counter=zone.z>1.5;
	bool charge=zone.z>.5 && !counter;
	// Material between the hairlines stays dark enough to read on pale paving.
	float ink=line90(gap,.083+pixel*.71,pixel);
	float cut=line90(gap,.038,pixel);
	float rim=line90(gap-.139,.011,pixel*.67);
	float slope=1.-smoothstep(.035,.779,abs(gap));
	float inside=smoothstep(-pixel*.49,pixel*.49,gap);
	float beat=smoothstep(.01,.99,phase);
	vec3 dye=tint.rgb;
	vec3 gold=mix(vec3(1.,.667,.267),vec3(1.,.92,.716),beat);
	vec3 warm=mix(dye,gold,counter?.09:beat*.362);
	float pressure=.0;
	float pin=.0;
	float vapor=.0;
	float base=.0;
	if(counter){
		float hatch=1.-smoothstep(.059,.103,octant);
		cut*=.37+.51*hatch;
		ink*=.59;
		rim*=hatch*.62;
		pin=line90(spoke,.069,aa)*(1.-smoothstep(.186,.433,gap))*inside;
		// Keep an accurate boundary at every distance. A broad opaque band
		// at low angles previously pulled the eye away from the kick.
		vapor=.154*inside*(1.-smoothstep(.019,.298,abs(gap)));
	}else{
		base=inside*(.103+.093*beat);
		vapor=.47*slope*inside;
		if(charge){
			float span=max(.43,travel);
			float arrows=clamp(floor(span/2.6+.45),1.,5.);
			float march=span/arrows;
			float guide=along-((.563+.256*phase)*march)+abs(across)*.848;
			float d=abs(fract(guide/march+.5)-.5)*march;
			float centre=1.-smoothstep(.15*r,.35*r,abs(across));
			float lane=smoothstep(-.03,.10,along)*(1.-smoothstep(span-.064,span+.09,along));
			pin=centre*lane*line90(d,.062,aa);
			float front=phase*travel-along;
			pressure=inside*line90(front,.058,aa)*(.67+.31*beat);
			vapor+=inside*.221*exp(-abs(front)*1.54)*lane;
		}else{
			// The rim itself stays fixed. An inner shock edge meets it at impact.
			float pushed=gap-r*(.84-.84*phase);
			pressure=inside*line90(pushed,.038,aa)*(.62+.35*beat);
			vapor+=inside*.269*exp(-abs(pushed)*2.35);
			float spur=1.-smoothstep(.04*r,.18*r,gap);
			// Four chevrons travel outward. Stops short of the fixed outline.
			float wing=diagonal*.7071;
			float tip=.633-.444*beat;
			float taper=1.-smoothstep(.33,.67,wing);
			float barb=line90(gap-tip-wing*.88,.056,aa);
			float quill=line90(wing,.039,aa)*smoothstep(tip,tip+.12,gap)*(1.-smoothstep(tip+.56,tip+.74,gap));
			pin=inside*max(taper*barb,quill*.741);
			rim*=.46+.44*spur;
		}
	}
	float goldline=max(pin,pressure);
	float energy=max(max(cut,rim*.67),goldline);
	vec3 paint=mix(dye,vec3(.027,.013,.012),ink*.841);
	paint=mix(paint,warm,energy);
	ALBEDO=mix(paint,gold,goldline*.698);
	ALPHA=max(max(ink*.74,energy*.974),clamp(base+vapor,.0,.556));
}
