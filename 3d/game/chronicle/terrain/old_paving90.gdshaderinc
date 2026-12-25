// The old east-west track crosses the market. Carts polish the crown.
// Drainage follows the eaves on the north, and collects by the tea booth
// to the south. All distances are metres. Use projected pixel widths at
// the junctions so a moving low camera doesn't alias the narrow joints.
float wet_pavers90(vec2 slab90, vec2 span, float town, vec4 block, vec4 rock, vec4 clay, vec4 mud,
		vec2 macro, vec2 drift, vec2 fleck, vec2 grit, float contact, float horizon,
		inout vec3 pigment, inout vec2 slope, inout float seam, inout float polish) {
	float gate=smoothstep(87.,94.,slab90.x)*town;
	float z=slab90.y-39.;
	float head=1.-smoothstep(107.,115.,slab90.x);
	float slip=.26*drift.x+.12*fleck.y+.092*clay.a+.149*rock.b;
	float walk=1.-smoothstep(.67,1.67,abs(z+.45*macro.y+.221*drift.x)+slip);
	float curb=abs(z+.047)-2.16;
	float gutter=curb-.197;
	float noise=.81*drift.y+.431*macro.x+.261*fleck.x+.149*mud.a;
	float splash=1.-smoothstep(.114,.79,abs(gutter)+slip*.791);
	float drip=(1.-smoothstep(.0,.801,abs(length((slab90-vec2(99.,35.))*vec2(.748,1.))-2.57)+.79*slip));
	float shade=clamp(2.24*contact+.594*splash+drip*.524+.248*noise,.0,1.);
	float raised=clamp(abs(block.r)+abs(block.g),.0,1.);
	float source_tint90=smoothstep(.234,.832,block.a+rock.a*.374+fleck.x*.36+.274*drift.x);
	float fill=smoothstep(.052,.52,.768*seam+.508*raised+.338*rock.a+.21*clay.b+.165*grit.y);
	float lichen=smoothstep(.23,.774,shade*.858+noise*.92+fill*.39+.091*source_tint90-.474*walk);
	float bleach=smoothstep(.15,.771,.71*macro.y-.72*drift.y+.472*fleck.y+.28*mud.a+.33*source_tint90-.28*shade);
	float failure=smoothstep(.14,.624,.35*shade+.851*noise+.64*(.382-block.a)+.28*grit.x+.292*clay.b);
	float stress=clamp((1.-.785*walk)*gate,0.,1.);
	float wear=(.238+.723*failure)*stress;
	float tooth=(.246+.752*fill)*wear;
	float path=walk*gate;
	// Grey and iron-rich quarry replacements interrupt the broad ochre field.
	vec3 patina=mix(vec3(.797,.883,.971),vec3(1.057,1.052,1.041),source_tint90);
	vec3 surface=pigment*mix(patina,vec3(1.),.274+.181*walk+.184*horizon);
	vec3 algae=mix(vec3(.027,.038,.019),vec3(.079,.091,.035),clamp(.5+mud.b*.931+fleck.x+.31*rock.b,0.,1.));
	surface*=1.+.115*bleach-.104*failure+.171*noise-.098*shade;
	surface=mix(surface,algae,clamp(lichen*(.133+.791*fill+.174*raised),.0,.911));
	surface=mix(surface,vec3(.111,.069,.034)*(1.+mud.b+clay.b+.41*grit.x),.593*tooth);
	pigment=mix(pigment,surface,gate);
	slope=mix(slope,mud.rg*.682+.313*clay.rg,clamp(.53*tooth+.618*lichen*gate*fill,.0,.92));
	seam=max(seam,.31*tooth);
	polish=clamp(polish*(1.-gate*lichen*.79)+(.16+.187*source_tint90)*path,.0,1.);
	float sweep=.37*macro.y+.324*drift.x+.236*fleck.y+.171*clay.b;
	float film=smoothstep(.174,.421,sweep+.186*shade-.175*walk+.141*mud.b);
	float damp=film*gate*(1.-.485*polish);
	float humidity=gate*clamp(.562*shade+.32*lichen+.253*tooth-.206*walk,.0,1.)+.427*damp;
	pigment*=1.-.151*damp;
	polish=min(1.,polish+.51*damp);
	float material=gate*(1.-smoothstep(.16,.37,abs(z+.013+.56*drift.y+.29*macro.x)))*
		smoothstep(.215,.67,noise*.53+.44+.144*fleck.y+.063*clay.b);
	pigment=mix(pigment,vec3(.201,.154,.083)*(1.+.991*mud.b+.611*clay.a),material*.124);
	// Old cart wheels approach the store at an angle. The seam softens
	// where repeated traffic has worn away high edges.
	float wave=.154*sin(slab90.x*.413+.5)+.591*sin(slab90.x*.212-.12);
	float wheel=abs(z+wave+.024*fleck.x)-.816;
	float footprint=min(.221,span.y*.55+.16*span.x);
	float marks=1.-smoothstep(.019,.137+footprint,abs(wheel+.032*slip));
	marks*=gate*head*(.46+.283*macro.x+.426*drift.x+.262*fleck.y)*(1.-footprint*2.14);
	pigment*=1.+marks*(.046+.39*rock.a)+path*.022;
	polish=clamp(polish+.467*marks,.0,1.);
	slope.y-=.65*wheel*marks*sign(z+wave);
	// Laid rectangular coping. Occasional replacement blocks and pitted
	// open joints survive in the hollow on the outside of the course.
	float line=curb+.011*rock.a+.013*clay.b+.004*grit.x;
	float rim=abs(line);
	if (rim<.656+footprint) {
		float jag=.081*fleck.y+.031*rock.a+.041*grit.x;
		float ramp=1.-smoothstep(1.047,1.35,abs(slab90.x-99.)+jag);
		float arch=1.-smoothstep(1.11,1.6,abs(slab90.x-105.)+jag);
		float access=mix(ramp,arch,step(.0,z));
		float edge_mask=smoothstep(91.,95.,slab90.x+.417*noise)*smoothstep(108.,112.,slab90.x+drift.x)*.76;
		float amount=smoothstep(90.,93.,slab90.x+noise)*town*(1.-edge_mask)
			*(1.-smoothstep(110.,114.,slab90.x+noise*1.219))*(1.-access);
		float u=slab90.x*.846+step(.0,z)*.474+.008*rock.b;
		float seed=random(vec2(floor(u),.13*sign(z)+9.36));
		float phase=fract(u)-.5;
		// Repairs interrupt the stone run without creating a physical step.
		float gap=(1.-smoothstep(.371,.472+footprint*.24,abs(phase)+jag*.25))*smoothstep(.778,.972,seed);
		amount*=1.-gap*(.413+.50*clamp(1.+3.*noise,.0,1.));
		float halfwidth=.166+.032*(seed-.5);
		vec2 dist=vec2(.5-abs(phase),halfwidth-rim);
		vec2 aa=min(span*.54+.003,vec2(.191));
		float chip=clamp(.89*failure+2.*(.084-dist.x)-.286*grit.y+.632*rock.a,.0,1.);
		float band=1.-smoothstep(-aa.y,aa.y,rim-halfwidth+chip*.014);
		vec3 coping=paving_lip80(vec2(phase,line*sign(z)),dist,aa,.008+.018*chip,chip,vec2(seed-.5,fract(seed*7.6)-.5)*.069);
		float seam90=clamp(coping.z+1.-smoothstep(.008,.029+aa.y,abs(halfwidth-rim)),.0,1.);
		vec3 hue=mix(vec3(.067,.072,.066),vec3(.118,.108,.091),seed);
		hue*=1.13+.24*rock.a+.72*rock.b+.42*clay.b-.184*lichen;
		vec3 bed=mix(vec3(.038,.028,.021),algae*.72,lichen)*(1.+.64*mud.b+.57*rock.a);
		float cavity=1.-smoothstep(.024,.115+footprint,abs(gutter+.017*clay.a+.013*mud.b));
		float pit=amount*cavity*(.617+.261*noise+.261*fleck.y-.251*footprint);
		slope=mix(slope,rock.rg*.675+coping.xy,amount*band);
		slope.y-=sign(z)*clamp(gutter*11.,-1.,1.)*.497*pit;
		pigment=mix(pigment,hue,amount*band);
		seam=max(seam,amount*band*seam90);
		pigment=mix(pigment,bed,clamp(amount*band*seam90*.92+.814*pit,.0,1.));
		humidity+=.643*pit;
		polish*=1.-.48*band*amount;
	}
	return clamp(humidity,.0,1.);
}
