shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float age=0.;
uniform vec3 dye : source_color=vec3(.123,.314,.548);
uniform bool loyal=true;
uniform bool hostile=false;
varying flat float section;

// The hoist stays in the bindings. A long travelling billow pulls the free
// end inwards. Smaller creases start at the laces and die across the field.
vec3 fold(vec2 p,float part,float t){
	float u=p.x, v=p.y;
	float a=u*6.87-t+.83*v+.24*sin(v*4.7-t*.47);
	float b=u*14.36-t*1.65+v*1.36;
	if(part>4.5){
		float side=part>5.5?-1.:1.;
		float curl=u*8.42-t*1.27+side;
		return u*vec3(-.068*u-.052*smoothstep(.84,1.,u)*sin(PI*v),
			.104-.046*side+.064*cos(curl)-.026*sin(b),
			.176*side+.138*sin(curl)+.043*sin(b)+.055*(v-.5)*cos(curl));
	}
	float notch=.244*smoothstep(.68,1.,u)*sin(PI*v);
	float pull=.035+.065*u+.015*u*sin(2.*a);
	float crease=.041*sin(PI*u)*sin(17.8*v+2.4*u-.42*t);
	float curl=.153*sin(a)+.048*sin(b)+.019*u*sin(22.3*u-2.16*t+2.9*v);
	return vec3(-u*pull-notch,-.05*sin(PI*u)+u*(.052*cos(a)-.097+.021*sin(b)),u*curl+crease);
}

void vertex(){
	section=floor(UV2.x);
	if(section==3. || section>4.5){
		// Rebuild both tangents from the displaced surface. UV2 stores
		// width in metres and one tenth of the height after the part id.
		float t=age*4.79+dot(MODEL_MATRIX[3].xz,vec2(.137,.253));
		vec3 shift=fold(UV,section,t);
		vec3 along=vec3(UV2.y,0.,0.)+(fold(UV+vec2(.002,0.),section,t)-shift)*500.;
		vec3 down=vec3(0.,-fract(UV2.x)*10.,0.)+(fold(UV+vec2(0.,.002),section,t)-shift)*500.;
		VERTEX+=shift;
		NORMAL=normalize(cross(down,along));
	}
}

// A tapered brush. The two faces have separate, correctly oriented lettering.
float stroke(vec2 p,vec3 a,vec3 b){
	vec2 d=b.xy-a.xy;
	float t=clamp(dot(p-a.xy,d)/dot(d,d),0.,1.);
	return length(p-a.xy-d*t)-mix(a.z,b.z,t);
}

float inscription(vec2 p){
	float d=1.;
	if(hostile){
		// 军中三矢纹。避开友军的“忠”“义”字样及旗色。
		float x=abs(p.x-.5);
		d=stroke(vec2(x,p.y),vec3(.0,.07,.071),vec3(.313,.416,.036));
		d=min(d,stroke(vec2(x,p.y),vec3(.0,.36,.063),vec3(.326,.649,.028)));
		d=min(d,stroke(vec2(x,p.y),vec3(.0,.649,.06),vec3(.25,.834,.018)));
		return d;
	}
	if(loyal){
		// 忠
		d=min(d,stroke(p,vec3(.145,.132,.021),vec3(.206,.415,.041)));
		d=min(d,stroke(p,vec3(.172,.168,.033),vec3(.779,.111,.046)));
		d=min(d,stroke(p,vec3(.802,.139,.046),vec3(.746,.364,.031)));
		d=min(d,stroke(p,vec3(.217,.391,.023),vec3(.785,.351,.038)));
		d=min(d,stroke(p,vec3(.438,.028,.016),vec3(.483,.056,.051)));
		d=min(d,stroke(p,vec3(.483,.056,.051),vec3(.497,.435,.037)));
		d=min(d,stroke(p,vec3(.497,.435,.037),vec3(.478,.536,.009)));
		d=min(d,stroke(p,vec3(.157,.617,.011),vec3(.089,.782,.045)));
		d=min(d,stroke(p,vec3(.089,.782,.045),vec3(.066,.844,.012)));
		d=min(d,stroke(p,vec3(.278,.616,.02),vec3(.313,.802,.041)));
		d=min(d,stroke(p,vec3(.313,.802,.041),vec3(.401,.863,.046)));
		d=min(d,stroke(p,vec3(.401,.863,.046),vec3(.649,.878,.049)));
		d=min(d,stroke(p,vec3(.649,.878,.049),vec3(.749,.849,.055)));
		d=min(d,stroke(p,vec3(.749,.849,.055),vec3(.718,.706,.006)));
		d=min(d,stroke(p,vec3(.438,.577,.012),vec3(.551,.68,.053)));
		d=min(d,stroke(p,vec3(.781,.544,.009),vec3(.907,.686,.055)));
	}else{
		// 义
		d=min(d,stroke(p,vec3(.362,.04,.013),vec3(.523,.17,.069)));
		d=min(d,stroke(p,vec3(.523,.17,.069),vec3(.531,.229,.025)));
		d=min(d,stroke(p,vec3(.749,.178,.021),vec3(.783,.242,.064)));
		d=min(d,stroke(p,vec3(.783,.242,.064),vec3(.633,.49,.051)));
		d=min(d,stroke(p,vec3(.633,.49,.051),vec3(.485,.663,.046)));
		d=min(d,stroke(p,vec3(.485,.663,.046),vec3(.287,.806,.039)));
		d=min(d,stroke(p,vec3(.287,.806,.039),vec3(.036,.92,.006)));
		d=min(d,stroke(p,vec3(.123,.288,.015),vec3(.424,.581,.038)));
		d=min(d,stroke(p,vec3(.424,.581,.038),vec3(.679,.787,.052)));
		d=min(d,stroke(p,vec3(.679,.787,.052),vec3(.831,.87,.069)));
		d=min(d,stroke(p,vec3(.831,.87,.069),vec3(.968,.849,.005)));
	}
	return d;
}

float thread(float d,float width,float aa){
	return (1.-smoothstep(width-aa,width+aa,abs(d)))*min(1.,1.6*width/aa);
}

void fragment(){
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	vec3 brass=vec3(.787,.442,.119);
	vec3 gold=vec3(.988,.654,.204);
	vec3 cinnabar=vec3(.433,.035,.013);
	if(section<.5){
		ALBEDO=dye*.56;
		METALLIC=.13;
		ROUGHNESS=.29;
	}else if(section<1.5){
		float patina=.5+.5*sin(UV.x*TAU*8.+3.4*sin(UV.y*26.));
		ALBEDO=brass*(.84+.23*patina);
		METALLIC=.73;
		ROUGHNESS=.234+.116*patina;
		EMISSION=brass*.047;
	}else if(section<2.5){
		float rings=TAU*UV.x;
		float grain=sin(rings*13.+1.62*sin(rings*4.+UV.y*3.)+.66*cos(UV.y*7.+rings));
		ALBEDO=mix(vec3(.082,.022,.009),vec3(.204,.068,.019),.5+.27*grain+.169*sin(5.*rings));
		ROUGHNESS=.528+.08*grain;
	}else if(section==4.){
		float twist=TAU*(UV.x*4.+UV.y*52.);
		float cord=cos(twist)*(1.-smoothstep(1.,4.,fwidth(twist)));
		ALBEDO=mix(cinnabar,brass,.29+.17*cord);
		ROUGHNESS=.73;
	}else if(section>4.5){
		float edge=min(UV.y,1.-UV.y);
		float braid=thread(edge-.09,.051,clamp(fwidth(UV.y)*.59,.01,.5));
		ALBEDO=mix(section>5.5?gold:cinnabar,dye,braid);
		BACKLIGHT=ALBEDO*.36;
		EMISSION=ALBEDO*.17;
		ROUGHNESS=.78;
	}else{
		vec2 p=UV;
		float px=clamp(max(fwidth(p.x),fwidth(p.y))*.62,.00038,.12);
		float fine=1.-smoothstep(.007,.032,px);
		vec2 from_edge=min(p,1.-p)*vec2(1.24,1.);
		float hem=min(from_edge.x,from_edge.y);
		float selvage=1.-smoothstep(.066-px,.066+px,hem);
		// Diagonal brocade between two continuous rows of gold couching.
		float chevron=abs(fract((from_edge.x-from_edge.y)*13.)-.5);
		float braid=thread(hem-.019-.032*chevron,.0046,px)*fine;
		float trim=thread(hem-.009,.007,px)+thread(hem-.056,.004,px)+braid;
		vec2 medallion=(p-vec2(.458,.5))*vec2(1.198,1.);
		float r=length(medallion);
		float disk=1.-smoothstep(.357-px,.357+px,r);
		float piping=thread(r-.366,.008,px)+thread(r-.393,.0026,px);
		if(!FRONT_FACING){medallion.x=-medallion.x;}
		vec2 pen=medallion*1.618+.5;
		float ink=inscription(pen);
		float radius=clamp(.56*length(fwidth(pen)),.001,.1);
		float glyph=1.-smoothstep(-radius,radius,ink);
		float weave=1.+(.023*cos(p.x*785.)+.026*sin(p.y*641.+p.x*.76))*(1.-smoothstep(.0013,.0045,px));
		vec3 border=loyal?vec3(.012,.039,.092):vec3(.284,.042,.009);
		if(hostile){border=vec3(.078,.011,.004);}
		vec3 silk=mix(dye*1.18,border,selvage);
		silk=mix(silk,dye*(loyal?.51:1.17),disk);
		silk=mix(silk,gold,clamp(trim,0.,1.));
		silk=mix(silk,loyal?gold:cinnabar,clamp(piping,0.,1.));
		silk=mix(silk,loyal?vec3(1.,.855,.532):vec3(.059,.012,.007),glyph);
		ALBEDO=silk*weave;
		ROUGHNESS=.824-.156*glyph;
		BACKLIGHT=silk*.267;
		EMISSION=silk*(.189+.091*disk+.224*glyph);
	}
}
