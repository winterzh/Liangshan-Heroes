// The hall and its near joinery share a metre frame. Seed wear in this
// frame so it stays on the clay and timber in reflections and during LOD.
instance uniform float hall_age79 = 0.;

float kiln_batch79(vec2 cell) {
	vec3 h=fract(cell.xyx*vec3(.11319,.12417,.11753));
	h+=dot(h,h.yzx+29.61);
	return fract((h.x+h.y)*h.z);
}

// Estimate diffuse return from the stone apron and the lower stairs. A
// vertical Lambertian patch over an infinite horizontal strip sees half
// the difference in h / sqrt(h^2 + d^2) at its two edges. Fade the second
// strip at the ends of the stairs. This restores a fraction of occluded
// skylight only. It neither bypasses scene lighting nor lights the lamps.
float porch_return79(vec3 p, vec3 n, float sky, float wetness, float dusk) {
	float portal=1.-smoothstep(1.349,2.862,abs(p.x));
	float edge=max(2.836-p.z,.0);
	float front=max(3.934-p.z,.0);
	float foot=max(1.852-p.z,.097);
	float h=max(.157,p.y-.673);
	float lower=h+.244;
	float deck=h*(inversesqrt(h*h+foot*foot)-inversesqrt(h*h+edge*edge));
	float stair=lower*(inversesqrt(lower*lower+edge*edge)-inversesqrt(lower*lower+front*front));
	float facing=smoothstep(.113,.952,n.z-.53*n.y);
	float wall=facing*smoothstep(.645,.979,p.y)*(1.-smoothstep(3.429,3.887,p.y));
	// Wet stone reflects less diffusely. After dusk the baked lamp
	// transfer in V is the local source, and this correction goes to zero.
	float day=(1.-smoothstep(.048,.846,dusk))*(1.-.673*wetness);
	float scattered=(.36+.64*sky)*day;
	float strip=.5*(deck+stair*portal);
	return clamp(strip*2.37*wall*scattered,.0,.646);
}

// Track the roof grid built by buildings/tiles.py. The lower skirt is a
// 68 x 46 tile ring, the upper roof has 56 x 34 runs terminating at a ridge.
// Positions rather than UV identify a pan even where the thin laps retract.
void fired_clay79(vec3 p, vec3 n, float footprint, vec3 field, vec4 relief,
		vec4 weather, float shelter, inout vec3 color, inout float rough,
		inout float shine, inout float soak) {
	bool upper=p.y>5.27;
	vec2 eave=upper?vec2(4.705,2.865):vec2(5.675,3.83);
	vec2 span=upper?vec2(1.8909,2.865):vec2(2.08326,1.851);
	vec2 lane=upper?vec2(28.,17.):vec2(34.,23.);
	vec2 f=(eave-abs(p.xz))/span;
	bool side=f.x<f.y;
	float course=min(f.x,f.y);
	float along=side?p.z*lane.y/eave.y:p.x*lane.x/eave.x;
	float row=course*(upper?(side?4.:7.):(side?5.:4.));
	float valid=(1.-smoothstep(.021,.082,footprint))*(1.-smoothstep(.96,1.05,course));
	float edge=abs(fract(along)-.5);
	float cover=smoothstep(.232,.312,edge);
	float joint=1.-smoothstep(.0,.164,min(fract(row),1.-fract(row)));
	float lap=1.-smoothstep(.0,.115,abs(edge-.267));
	vec2 lot=vec2(floor(along+.5*cover),floor(row))+
		vec2((upper?53.:0.)+(side?92.:0.),(side?p.x:p.z)>0.?81.:0.);
	float firing=(kiln_batch79(lot)-.5)*valid;
	// At a grazing angle a pixel can cover the whole joint. Keep its
	// mean moisture instead of flickering between a cap and a gutter.
	cover=mix(.456,cover,valid);
	joint=mix(.164,joint,valid);
	lap=mix(.23,lap,valid);
	float glaze=clamp(.48+firing*.59+(weather.a-.55)*.85+(field.g-.5)*.44,.0,1.);
	float grey=dot(color,vec3(.24,.68,.08));
	color=mix(color,grey*vec3(.974,1.,1.025),.56);
	color*=mix(vec3(.887,.939,.974),vec3(1.139,1.065,.987),glaze);
	// A dark slip on the convex backs keeps the sunlit tile runs from
	// reading as white pinstripes. Preserve the sun and sky highlights.
	color*=max(.294,1.053-.28*cover+firing*.41+(weather.b-.511)*.734-.111*joint-.096*lap);
	// Cooler patches under the clerestory and at the laps hold moisture.
	// Mineral deposits run toward the lip. Moss follows the narrow gutters.
	float shade=clamp(.63*shelter+.28*max(-n.z,.0)+.26*course,.0,1.);
	float retained=clamp(.61+.25*shade+.14*lap-.37*cover,.0,1.);
	float spores=.378*field.b+.204*field.g+.26*relief.a+.158*weather.a;
	float growth=smoothstep(.597,.774,spores+.074*shade+.058*lap-.065*cover
			+.095*(weather.b-.52))*retained;
	float deposit=smoothstep(.622,.87,weather.a*.48+relief.b*.35+.17*field.r)
			*(1.-growth)*(.31+.69*joint);
	vec3 moss=mix(vec3(.02,.035,.022),vec3(.079,.107,.058),smoothstep(.308,.706,weather.b));
	color=mix(color,moss,.807*growth);
	color+=vec3(.051,.043,.028)*deposit;
	rough=clamp(rough+.086-.125*(glaze-.5)+.119*growth+.137*(weather.a-.56)+.038*cover,.44,.93);
	shine=.236+.052*(glaze-.5)-.067*growth;
	soak*=1.-.61*growth;
}

// Iron-oxide paint thins along the grain. Exterior rails bleach, revealed
// wood lightens to a grey umber, and a narrow dark fissure stays in the split.
void old_lacquer79(vec3 p, vec3 field, vec4 wood, vec4 fiber, float shelter,
		inout vec3 color, inout float rough, inout float shine, inout float soak) {
	float low=1.-smoothstep(.63,1.17,p.y);
	float varnish=clamp(.86-.51*shelter+.28*field.b,.0,1.);
	float stain=.24*field.g+.33*fiber.a+.25*wood.a+.18*field.b;
	float worn=smoothstep(.55,.806,stain+.061*low+.135*(fiber.b-.49));
	float split=1.-smoothstep(.173,.358,wood.b*.64+fiber.b*.36);
	float level=dot(color,vec3(.26,.64,.1));
	vec3 sap=vec3(.089,.065,.044)+level*vec3(.705,.652,.593);
	vec3 lacquer=mix(color,level*vec3(1.15,.974,.858),.23+.18*(1.-shelter));
	color=mix(lacquer,sap,.787*worn);
	color*=1.033+1.095*(fiber.b-.482)+.42*(wood.b-.49)+.22*(field.r-.5);
	color+=vec3(.012,.008,.004)*shelter*(.514+worn);
	color*=1.-.57*split-.14*low*(.52+field.g);
	rough=.709-.126*varnish+.168*worn+.19*(fiber.a-.565);
	shine=.271+.062*varnish-.105*worn;
	soak*=.65+.35*(1.-shelter);
	// Rubbed lacquer follows the projecting handrails and the pair of
	// ring pulls at ±18 cm. The end grain is more exposed on the corners.
	if(p.y<1.41 && (abs(abs(p.x)-4.612)<.07 || (abs(p.x)>1.89 && abs(p.z-2.732)<.065))){
		float eased=smoothstep(1.243,1.324,p.y)*(.52+.399*fiber.a);
		color=mix(color,sap,eased*.331);
		rough-=.147*eased;
		shine+=.047*eased;
	}else if(abs(p.x)<.445 && abs(p.z-1.692)<.12 && abs(p.y-2.012)<.391){
		vec2 mark=vec2(abs(p.x)-.1804,(p.y-2.012)*.729);
		float rub=1.-smoothstep(.057,.211,length(mark)+.118*(fiber.b-.49));
		color=mix(color,sap,rub*(.164+.271*worn));
		rough-=.124*rub;
		shine+=.04*rub;
	}
}

// Stair nosings shed water. The tread centre is smoother, while the
// footing remains coarse and damp where it meets the surrounding soil.
void worn_steps79(vec3 p, vec3 n, vec3 field, vec4 grit, vec4 stone,
		float shelter, inout vec3 color, inout float rough,
		inout float shine, inout float soak) {
	float damp=1.-smoothstep(.065,.512,p.y+(field.b-.52)*.242+(grit.b-.51)*.132);
	float stairs=smoothstep(2.25,2.88,p.z)*(1.-smoothstep(3.908,4.,p.z));
	float passage=1.-smoothstep(.21,1.61,abs(p.x)+.184*(stone.a-.54));
	float polish=stairs*passage*smoothstep(.642,.989,n.y);
	// Three capstones of 1.1849 m per tread, set 19.775 cm apart.
	// Hold the sediment tone across each stone, including its nosing.
	float step_stone=floor((.701-p.y)/.19775);
	float block_tint=kiln_batch79(vec2(floor(p.x/1.1849+.5),step_stone)+vec2(24.,7.))-.5;
	float tread=smoothstep(2.829,2.878,p.z)*(1.-smoothstep(1.742,1.794,abs(p.x)))
			*(1.-smoothstep(.672,.702,p.y));
	float freckles=grit.b*.547+stone.a*.453;
	float lime=smoothstep(.65,.864,freckles+.046*field.r);
	float pits=1.-smoothstep(.186,.405,grit.b*.617+stone.b*.383);
	float roots=clamp(damp*.689+.318*shelter,.0,1.)*(1.-polish);
	float stains=smoothstep(.426,.786,.484*field.g+.25*grit.a+.266*stone.a)*roots;
	float grey=dot(color,vec3(.233,.686,.081));
	color=mix(color,grey*vec3(.942,1.,1.011),.242+.151*roots);
	color*=.968+.254*(field.b-.52)+.665*(grit.b-.518);
	color*=1.-.387*pits-.167*damp*(1.-polish)+.18*block_tint*tread;
	color+=vec3(.037,.032,.026)*lime;
	color=mix(color,vec3(.053,.06,.031)*(.52+grit.b),.781*stains);
	rough=.831+.176*(grit.a-.54)-.237*polish+.068*stains;
	shine=.211+.098*polish-.063*stains;
	soak=clamp(soak*(1.-.514*stains)+damp*(1.-polish)*.127,.0,1.);
}
