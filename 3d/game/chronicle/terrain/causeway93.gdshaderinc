// 米制缝宽。大角度和近地掠射时都用像素在地面上的投影做覆盖率。
float slot93(float d,float half_width,float span) {
	float pixel=max(span,.0035);
	return clamp(min(2.*half_width,.5*pixel+half_width-abs(d))/pixel,0.,1.);
}

// 江州府衙街道。土质和青石共用原有世界空间纹理及视差偏移。
// 井院的地被权重由树和杂草的位置产生。没有几何、寻路或碰撞偏移。
void causeway93(vec2 metre,vec2 span,vec4 rock,vec4 clay,vec4 mud,vec4 leaf,
		vec2 macro,vec2 drift,vec2 fleck,vec2 grit,float contact,float town,
		inout vec3 paint,inout vec2 slope,inout float joint,inout float polish) {
	float film=clamp(.13+1.184*rain+.5*macro.y+.32*clay.b,.0,1.);
	float variation=.66*mud.b+.48*rock.b+.362*grit.x;
	float impression=.414*contact+.529*macro.x-.37*fleck.x+.314*clay.a;
	float warm=clamp(.515+impression+.233*drift.y,.0,1.);
	vec3 infill=mix(vec3(.041,.049,.042),vec3(.058,.042,.028),warm);
	// Place the large stones perpendicular to the small ones. Courses end in
	// two solid kerbs and the drainage slot round the foot of the scaffold.
	vec2 q=metre-vec2(61.,37.524);
	vec2 frame=abs(q)-vec2(7.629,6.524);
	float edge=max(frame.x,frame.y);
	if(edge<1.22) {
		float right=step(frame.y,frame.x);
		vec2 axis=mix(vec2(0.,sign(q.y)),vec2(sign(q.x),0.),right);
		float aa=dot(abs(axis),span)+.006;
		float across=mix(q.x,q.y,right);
		float width=mix(span.x,span.y,right)+.004;
		vec4 stone=court_blocks79((metre.yx-vec2(37.519,61.))*.747,span.yx*.747,rock,mud,grit);
		float face=clamp(.63*stone.a+.154+.253*macro.x+.431*grit.y,.0,1.);
		float waterline=slot93(edge-.143,.069,aa);
		float deck=slot93(edge-.053,.532,aa);
		float curb=slot93(edge+.427,.035,aa)+slot93(edge-.546,.04,aa);
		float bedding=1.-smoothstep(.496-.51*aa,.496+.51*aa,edge);
		vec3 centre=mix(vec3(.088,.095,.102),vec3(.162,.158,.138),face);
		float bonds=slot93((fract((across+.375)/1.194)-.5)*1.194,.013,width);
		vec3 trim=mix(vec3(.044,.053,.064),vec3(.062,.076,.086),face);
		vec3 slab=mix(centre,trim,deck);
		slab=mix(slab,vec3(.179,.167,.135),min(curb,1.));
		float join=mix(stone.b,bonds,deck);
		slab=mix(slab,infill,join*.87);
		slab*=.957+variation+.081*warm;
		slab*=1.-.278*film;
		slab=mix(slab,vec3(.012,.017,.019),.912*waterline);
		// Beneath the steps and bearing posts the stone is stained by run-off.
		vec2 mark=abs(q+vec2(.0,.521))-vec2(3.148,1.902);
		float seep=1.-smoothstep(-.31,.872,max(mark.x,mark.y)+.17*drift.y+.29*fleck.x);
		slab*=1.-.484*seep;
		paint=mix(paint,slab,bedding);
		slope=mix(slope,stone.gr*(1.-deck)+rock.rg*.694+.26*mud.rg+
			axis*(.292*curb-.544*waterline*sign(edge-.143)),bedding);
		joint=mix(joint,clamp(join+waterline,.0,1.),bedding);
		polish=mix(polish,(.33+.361*face)*(1.-join)+film*.17*waterline,bedding);
	}
	// The channels belong to individual eaves and straight street segments.
	// Never outline the navigation grid or the hidden perimeter of a cell.
	vec2 run=vec2(metre.x-31.245,metre.y-60.434);
	vec2 eave=vec2(metre.y-35.84,metre.x-22.56);
	if(metre.y<45.5) {
		run=vec2(metre.x-32.567,metre.y-42.654);
		eave=vec2(metre.y-31.34,metre.x-44.782);
		if(metre.x>66.) {
			run=vec2(metre.x-84.16,metre.y-42.538);
			eave=vec2(metre.y-33.84,metre.x-77.217);
		}
	} else if(metre.x>48.6) {
		run=vec2(metre.x-63.372,metre.y-50.262);
		eave=vec2(metre.y-68.785,metre.x-65.167);
	}
	float share=step(abs(eave.y),abs(run.y));
	vec2 drain=mix(run,eave,share);
	float margin=drain.y+.023*drift.x+.013*clay.a+.009*grit.x;
	float ends=mix(9.45,6.573,share);
	float flank=town*(1.-smoothstep(ends-1.439,ends,abs(drain.x)+.991*drift.y));
	if(abs(margin)<1.183 && flank>.0) {
		vec2 fall=vec2(share,1.-share);
		float footprint=dot(span,fall)+.005;
		float lengthwise=dot(span,fall.yx)+.005;
		float gap=slot93(margin,.077,footprint);
		float hd=abs(margin)-.194;
		float setts=slot93(hd,.113,footprint);
		float gutter=1.-smoothstep(.194,1.137,abs(margin)+.433*macro.y+.173*grit.y);
		float scuff=clamp(.57+impression-.153*drift.y,.0,1.);
		float fractured=flank*clamp(.823+.419*drift.y-.406*mud.b+.37*macro.x,.0,1.);
		float bond=slot93((fract((drain.x+.318*sign(margin))*.97)-.5)/.97,.013,lengthwise);
		float slab=1.-smoothstep(.407,.415+lengthwise,abs(fract(drain.x*.135)*7.407-3.703));
		float grills=slot93((fract(drain.x*5.7)-.5)/5.7,.046,lengthwise)*slab;
		vec3 trim=mix(infill,mix(vec3(.064,.077,.082),vec3(.113,.119,.112),scuff),setts);
		trim*=1.+variation-.493*bond;
		trim=mix(trim,mix(vec3(.021,.026,.026),vec3(.101,.108,.101),grills),gap);
		paint*=1.-flank*gutter*(.238+.197*film);
		paint=mix(paint,trim,fractured*clamp(setts*.788+gap*.858,.0,1.));
		slope+=fractured*fall*sign(margin)*(.207*setts*sign(hd)-.537*gap);
		joint=clamp(joint+.537*gap*fractured,.0,1.);
		polish*=1.-.726*gutter*flank;
	}
	// Clay erodes into silt on the public thoroughfare. Soil continues
	// through unwalled corners without marking an exact road border.
	float roadbed=1.-smoothstep(-.328,3.426,shoulder.x+.899*drift.x+1.52*macro.y);
	float dirt=smoothstep(.027,.409,.298+impression+.51*mud.b-.579*rock.a+.69*drift.x);
	float scuffs=town*roadbed*(.248+.59*dirt)*smoothstep(.591,1.644,edge);
	paint=mix(paint,infill*(1.263+.811*clay.b+.623*grit.x),scuffs*.651);
	slope+=scuffs*(.327*clay.rg+.198*mud.rg);
	polish*=1.-.779*scuffs;
	// Broken earth and grasses fill shade beneath a specific verge or tree.
	float sod=clamp(course.x*(1.+.961*leaf.b+.526*clay.a+.295*drift.x)+.29*contact,.0,1.);
	float drift_weight=town*smoothstep(.049,.719,sod+.278*sod*joint);
	float soil=clamp(sod+.682*leaf.a-.418*mud.a+.252*grit.y,.0,1.);
	float fines=clamp(.45*joint+.50*course.y+.35*drift.y+.294,.0,1.);
	vec3 moss=mix(vec3(.026,.043,.016),vec3(.092,.094,.031),soil);
	vec3 straw=mix(vec3(.053,.041,.025),vec3(.114,.088,.046),soil);
	vec3 humus=mix(moss,straw,fines)*(.949+.966*leaf.b+.821*mud.b+.364*grit.y);
	float mix_sod=drift_weight*clamp(.642+.253*soil+.383*joint,.0,1.);
	paint=mix(paint,humus,mix_sod)*(1.-.239*drift_weight);
	slope+=mix_sod*(.622*leaf.rg+.192*mud.rg);
	polish*=1.-.89*mix_sod;
}
