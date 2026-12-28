shader_type spatial;
render_mode cull_disabled,shadows_disabled,depth_draw_never,unshaded;

// The mesh is grounded in the same two triangles as Landform.sample.
// It follows the game radius, including where a ring crosses the bank.
#include "res://chronicle/effects/ground.gdshaderinc"
#include "res://chronicle/effects/cinders.gdshaderinc"
uniform vec3 ink : source_color=vec3(.95,.58,.31);
uniform float extent=1.;
uniform float age=0.;
uniform float fade=1.;
uniform int style=0;
uniform int mark=0;
uniform int orbit_trim=0;
uniform float quiet_center=0.;
uniform float ice_cross=0.;
uniform vec2 broadside=vec2(.0);
uniform bool starfall=false;
varying vec2 point;
varying vec2 soil;
void vertex(){
	vec3 pos=MODEL_MATRIX[3].xyz;
	point=VERTEX.xz;
	VERTEX.xz*=extent;
	soil=pos.xz+VERTEX.xz;
	VERTEX.y=max(.025,ground(soil))+.083-pos.y;
}
float band(float offset, float width){
	float aa=min(.03,max(fwidth(offset)*.77,.001));
	return 1.-smoothstep(max(.0,width-aa),width+aa,abs(offset));
}

// OrbitAxesFx. The perimeter never scrolls. All distances below are fractions
// of the actual radius, measured inwards from its edge. Zero keeps Li Kui's rim.
float orbit_cell(float turns,float count){
	return (fract(turns*count+.5)-.5)*(TAU/count);
}
float orbit_line(float distance_to_line,float width,float px){
	float feather=.69*px;
	return (1.-smoothstep(max(.0,width-feather),width+feather,abs(distance_to_line)))
		*min(1.,1.7*width/px);
}
vec4 orbit_edge(float r){
	// Evaluate derivatives before the annulus cut, never across a fract/atan seam.
	float px=clamp(max(length(dFdx(point)),length(dFdy(point))),.0006,.046);
	float w=max(.021/max(1.,extent),.65*min(.034,fwidth(r)));
	float y=1.-r;
	if(y<=.0 || y>=.18){return vec4(.0);}
	float rim=smoothstep(.0,1.24*w,y)*(1.-smoothstep(1.58*w,3.08*w,y));
	float detail=smoothstep(max(.014,3.08*w),max(.029,4.57*w),y)
		*(1.-smoothstep(.138,.18,y))*(1.-smoothstep(.016,.044,px));
	vec3 edge=mix(ink,vec3(.98,.86,.69),.13);
	if(detail<=.001){return vec4(edge,rim*.57);}
	float a=atan(point.y,point.x+.00001);
	float turns=a/TAU;
	float pen=max(.031/extent,.48*px);
	float glint=.5+.5*cos(2.*a-1.59*age);
	vec3 tint=ink;
	float weight=.0;
	if(orbit_trim==1){
		// 汤隆，斜磨的锯齿。齿背短，刃口长，只让铜色反光沿齿缘走。
		float x=orbit_cell(turns,28.);
		float h=clamp((y-.033)/.084,.0,1.);
		float bevel=abs(x-.046*h)-.088*(1.-h);
		float span=smoothstep(.021,.039,y)*(1.-smoothstep(.114,.123,y));
		float iron=1.-smoothstep(-px,px,bevel);
		weight=span*(.14*iron+.34*orbit_line(bevel,pen*1.46,px));
		tint=mix(vec3(.46,.54,.59),vec3(1.09,.51,.119),.22+.67*glint);
	}else if(orbit_trim==2){
		// 郝思文，长短冰棱成簇，半透明切面中央透出细棱。
		float x=orbit_cell(turns,24.);
		float h=.073+.017*cos(12.*a)+.007*cos(3.*a);
		float prism=abs(x)+.51*abs(y-h)-.51*(h-.031);
		float face=1.-smoothstep(-px,px,prism);
		weight=.31*orbit_line(prism,pen,px)+face*(.1+.22*orbit_line(x,pen,px));
		tint=mix(ink,vec3(.81,1.04,1.16),.39+.44*glint);
	}else if(orbit_trim==3){
		// 蔡福，刑刀电脉先挑高再折返。每 .6 秒沿固定折线送过一抹冷光。
		float x=orbit_cell(turns,8.);
		float peak=max(.0,.083-1.36*abs(x+.036));
		float dip=max(.0,.034-.74*abs(x-.061));
		float wave=orbit_line(y-.065-peak+dip,pen*1.59,px);
		float current=.5+.5*cos(8.*a-TAU*age/.6);
		weight=wave*(.29+.13*current)*(1.-smoothstep(.17,.32,abs(x)));
		tint=mix(vec3(.93,.067,.073),vec3(.96,.69,.76),current*current*.74);
	}else if(orbit_trim==4){
		// 杨雄，焦壳钉在地面坐标，燃痕只沿裂口透出，不随脚步滑动。
		float grit=coal(soil*1.71);
		float seam=coal(soil*.76+.28*grit);
		float burnt=smoothstep(.23,.72,grit);
		float ember=orbit_line(seam-.53,.038,px*extent)*burnt;
		float heat=.77+.19*cos(age*3.71+grit*5.82);
		weight=.156*burnt+.26*ember*heat;
		tint=mix(vec3(.062,.024,.016),vec3(1.18,.154,.019),ember*heat);
	}else if(orbit_trim==5){
		// 邓飞，弹丸两侧各扣一枚横链，链孔透出泥地。
		float x=orbit_cell(turns-.009*age,10.);
		vec2 p=vec2(abs(x),y-.073);
		float ball=length(p);
		float bead=1.-smoothstep(.029-px,.029+px,ball);
		float eye=length(vec2(max(.0,abs(p.x-.111)-.025),p.y));
		float link=orbit_line(eye-.023,pen*1.28,px);
		float neck=orbit_line(p.y,pen*1.41,px)*(1.-smoothstep(.064,.082,p.x));
		weight=max(.44*bead,.35*max(link,neck));
		tint=mix(vec3(.41,.46,.5),vec3(1.07,.55,.191),max(bead,.48*glint));
	}else if(orbit_trim==6){
		// 卢俊义，双股游丝短暂交叠，金缨从银线下方穿过。
		float wave=sin(6.*a-1.83*age);
		float bend=.023*wave;
		float silver=orbit_line(y-.061-bend,pen*1.27,px);
		float gold=orbit_line(y-.077+bend,pen,px)*smoothstep(-.48,.71,wave);
		weight=max(.37*silver,.31*gold);
		tint=mix(vec3(.73,.89,1.04),ink,gold*(1.-silver));
	}else if(orbit_trim==7){
		// 解宝，风蚀砂脊沿弧面向一侧倾伏，在背风面断开。
		float x=orbit_cell(turns+.008*age,7.);
		float crest=y-.057-.34*x*x+.055*x;
		float dune=orbit_line(crest,pen*1.54,px);
		float lee=orbit_line(crest-.038,pen*.94,px);
		float grain=coal(soil*1.87);
		weight=(.29*dune+.2*lee)*smoothstep(-.38,-.07,x)*(1.-smoothstep(.18,.39,x));
		tint=mix(vec3(.48,.247,.079),vec3(1.,.79,.37),grain);
	}else if(orbit_trim==8){
		// 彭玘，毒液在钩镰外沿结成大小不一的泡孔和小滴。
		float x=orbit_cell(turns,14.);
		float size=.033+.009*sin(5.*a+.83*age);
		float film=length(vec2(x,y-.077)) - size;
		float seed=length(vec2(x-.065,y-.048));
		weight=.32*orbit_line(film,pen,px)+.31*(1.-smoothstep(.009,.021+px,seed));
		tint=mix(ink,vec3(.57,.79,.121),.54+.25*glint);
	}else if(orbit_trim==9){
		// 单廷珪，风眼边缘的三股气流在锋端并拢，与折线雷脉区分。
		float x=orbit_cell(turns-.012*age,6.);
		float tail=clamp(.51-x*1.19,.0,1.);
		float gust=y-.042-.043*tail*tail;
		float gap=.034*tail;
		float tines=orbit_line(abs(gust)-gap,pen,px);
		weight=max(.35*orbit_line(gust,pen*1.31,px),.27*tines)*(1.-smoothstep(.23,.47,abs(x)));
		tint=mix(ink,vec3(.31,.81,1.02),glint);
	}else if(orbit_trim==10){
		// 孟康，箭首两翼和背后的短焰顺着发射方向相接。
		float x=orbit_cell(turns-.013*age,15.);
		float flank=orbit_line(abs(y-.074)+.41*(x-.084),pen*1.28,px);
		float barb=flank*smoothstep(-.041,-.017,x);
		float tail=orbit_line(y-.074,pen*1.34,px)*smoothstep(-.17,-.057,x)*(1.-smoothstep(.051,.08,x));
		weight=max(.41*barb,.29*tail);
		tint=mix(ink,vec3(1.13,.81,.33),barb);
	}else if(orbit_trim==11){
		// 杜迁，踩裂的土块有宽窄错落的断面和两道钝边。
		float x=orbit_cell(turns,12.);
		float grit=coal(soil*1.48);
		float tread=max(abs(x+.022*grit)-.133,abs(y-.075)-.029-.014*grit);
		float split=abs(x+.17*y+.033*grit);
		weight=(.32*orbit_line(tread,pen*1.4,px)+.086*(1.-smoothstep(-px,px,tread)))*smoothstep(.009,.023,split);
		tint=mix(vec3(.49,.216,.073),vec3(.88,.57,.25),grit);
	}else if(orbit_trim==12){
		// 郁保四，灼壳下沿留下带缺口的紫晶六角片。
		float x=abs(orbit_cell(turns+.006*age,20.));
		float bevel=max(abs(y-.078),x*.54+.5*abs(y-.078)-.031)-.037;
		float gap=smoothstep(.012,.031,x+.071-y);
		weight=orbit_line(bevel,pen*1.25,px)*(.17+.22*gap);
		tint=mix(ink,vec3(.66,.42,1.07),.48+.31*glint);
	}else{
		// 段景住，两排反向弧刃留出交替的刀口，刀背在根部渐厚。
		float x=orbit_cell(turns-.011*age,9.);
		float z=orbit_cell(turns+.011*age+.05556,9.);
		float front=orbit_line(y-.041-.51*(x+.17)*(x+.17),pen*(1.32-.99*x),px);
		float back=orbit_line(y-.105+.42*(z-.17)*(z-.17),pen*(1.14+.94*z),px);
		weight=max(.37*front*(1.-smoothstep(.13,.274,abs(x))),.28*back*(1.-smoothstep(.11,.259,abs(z))));
		tint=mix(vec3(.72,.81,.89),ink,back);
	}
	return vec4(mix(tint,edge,rim),rim*.57+detail*weight);
}

vec4 ordinary(float grazing){
	float r=length(point);
	if(style==4 && orbit_trim>0){return orbit_edge(r);}
	float a=atan(point.y,point.x+.00001);
	float f=sin(6.*a+3.*age+sin(13.*a-1.8*age))+sin(17.*a-2.*age);
	float s=clamp(.063/max(1.,extent),.004,.05);
	float rim=band(r-.991,s);
	float surge=fract(.57*age);
	float tide=band(r-surge,s*2.2)*(1.-surge);
	float ring=band(r-.958,s*.67);
	float divs=abs(fract(a*3.819719+age*.122)-.5);
	float studs=band(r-.929,.021)*smoothstep(.41,.475,divs);
	float dust=sin(point.x*18.+age)*sin(point.y*20.-age*1.3+sin(point.x*5.3));
	float inside=1.-smoothstep(.77,.997,r+.017*f);
	vec3 c=ink;
	float opacity=0.;
	if(style==0){
		// A stitched hem, matching the edge of the silk pennant.
		float fold=abs(fract(a*1.2732395+.5)-.5);
		float piping=1.-smoothstep(.086,.128,fold);
		float brass=band(r-.919-1.19*fold,s)*piping;
		float pulse=band(r-surge,s*.63)*(1.-surge);
		opacity=rim*.61+ring*.31+studs*.44+pulse*.32+brass*.63+inside*.024;
		c=mix(ink,vec3(1.32,.85,.32),brass)*(.98+pulse+rim*.33);
	}else if(style==1){
		// Patchy saturation leaves the original dirt, grass, footprints
		// and shadows readable. Only the reflected sky moves on the film.
		vec2 q=point*extent;
		float basin=sparks(q*.81+vec2(13.42,6.73));
		float grit=coal(q*4.71+.97*basin);
		float wet=basin+.21*(grit-.5);
		float soaked=1.-smoothstep(.81,.994,r+.11*(.53-wet));
		float pool=smoothstep(.48,.72,wet)*smoothstep(.0,.68,age);
		vec2 sweep=vec2(q.x*6.43+.78*basin,q.y*14.6+2.16*grit);
		float wave=coal(sweep+age*vec2(-1.27,.74));
		float glint=smoothstep(.66,.96,wave+.16*(grit-.5))*pool;
		float sky=pool*(.19+.23*grazing+.29*wave);
		vec3 mud=mix(vec3(.026,.039,.058),vec3(.071,.108,.127),grit);
		vec3 film=mix(mud,vec3(.216,.333,.422),sky)+vec3(.161,.247,.334)*glint;
		// One thin, fixed tactical perimeter. The small expanding waves
		// are emitted in 3D at the actual strike sites by downburst77.
		float perimeter=band(r-.994,s*.33);
		c=mix(film,mix(vec3(.47,.76,.87),ink,.34),perimeter);
		opacity=soaked*(.167+.102*wet+.118*pool+.16*glint)+perimeter*.67;
	}else if(style==2){
		// Scorched soil stays in place. Only the heat running through the
		// broken crust changes; the outer range and tactical studs stay legible.
		vec2 q=point*extent*.79;
		float n=sparks(q);
		float crust=coal(q*3.87+n*.43);
		float grain=coal(q*9.12+crust*.7);
		float pulse=.82+.18*sin(6.4*age+q.x*2.7+q.y*1.41+crust*4.6);
		float crack=abs(n+.084*(grain-.5)-.547);
		float wick=(1.-smoothstep(.003,.021+min(.038,fwidth(n)),crack));
		wick*=smoothstep(.41,.76,crust)*smoothstep(.21,.65,grain)*pulse;
		float hot=smoothstep(.44,.84,n+.19*(grain-.5)+.28*(crust-.5))*pulse;
		vec3 charred=mix(vec3(.021,.009,.006),vec3(.167,.038,.012),grain);
		vec3 ember=mix(charred,vec3(1.32,.124,.009),hot);
		c=mix(ember,vec3(2.68,.46,.026),wick);
		// The pressure front moves across the full radius in .30 s; local
		// ignition takes .06 s more. Keep the outline visible from impact.
		float since=age-.30*r;
		float lit=smoothstep(.0,.06,since);
		float rush=1.-smoothstep(.044,.146,since);
		float heart=1.-smoothstep(.03,.42,r);
		c+=vec3(.52,.054,.004)*heart*(.52+hot+.37*grain);
		c+=vec3(1.28,.247,.013)*rush*(.39+.74*crust+.38*grain);
		if(starfall){
			// Glow travels down the broken seams. Cool crust separates
			// pockets of heat. Never move the actual damage perimeter.
			float seam=1.-smoothstep(.019,.126,abs(.51-crust-.12*(grain-.5)));
			float heat=smoothstep(.435,.87,.61*grain+.39*n+.13*sin(q.x*3.9-q.y*1.73-5.64*age));
			float wave=smoothstep(.045,.21,since);
			vec3 glow=vec3(1.02,.083,.006)*seam*(heat+.17*heart)*wave;
			c=c*(1.-wave*vec3(.69,.72,.31)*(1.-.76*heat))+glow;
		}
		c=mix(c,mix(ink,vec3(1.93,.75,.17),studs),rim);
		opacity=inside*lit*(.54+.25*hot+.19*wick+.15*rush)+rim*(starfall?.57+.27*grain:.79)+studs*.42;
	}else if(style==3){
		c*=1.35+studs*.77;
		opacity=inside*(.12+.09*dust)+rim*.77+ring*.55+tide*.71+studs*.83;
	}else{
		// Keep the reach of the blades legible without a rotating ground fan.
		float rivet=1.-smoothstep(.024,.054,abs(fract(a*1.909859+.5)-.5));
		c=mix(ink,vec3(1.,.76,.4),studs*.64);
		opacity=rim*.52+ring*rivet*.46+studs*.42;
	}
	return vec4(c,opacity);
}

// Ink and line are separate layers. Folding them into one coverage value keeps
// the pale boundary crisp over a nearly transparent interior in a single pass.
vec4 imprint(vec3 stain, float body, vec3 line, float coverage){
	float upper=clamp(coverage,.0,.86);
	float opacity=mix(body,1.,upper);
	return vec4(mix(stain,line,upper/max(.001,opacity)),opacity);
}

// Wards. The firing direction belongs to the weapon on the post. Only
// fixed rivets, leaves and small mechanical details appear in its footprint.
vec4 ward(float r,float turns,float w,float rim){
	if(mark==1){
		// Hou Jian's four almond-shaped openings and a toothed brass collar.
		float u=abs(fract(4.*turns+.5)-.5);
		float tip=min(1.,u*7.4);
		float slot=.047*(1.-tip*tip);
		float lids=band(abs(r-.879)-slot,w)*(1.-smoothstep(.123,.14,u));
		float slit=band(u,w*.86)*(1.-smoothstep(.019,.036,abs(r-.879)));
		float tooth=band(r-.955,.012)*smoothstep(.27,.37,abs(fract(32.*turns)-.5));
		float order=.5+.5*cos(25.13274*turns-3.3*age);
		vec3 bronze=mix(vec3(.83,.33,.084),vec3(1.45,.77,.27),order);
		vec3 red=mix(ink,vec3(1.34,.094,.033),.55);
		return imprint(vec3(.176,.012,.004),.027, mix(red,bronze,max(tooth,lids)),
			.69*rim+.44*tooth+.56*lids+.66*slit);
	}
	if(mark==2){
		// Gun carriage. Paired bronze brackets and short, alternating scale marks.
		float sector=abs(fract(8.*turns+.5)-.5);
		float bracket=band(max(abs(r-.903),.47*sector)-.042,w*1.16)*smoothstep(.863,.892,r);
		float notch=abs(fract(48.*turns+.5)-.5);
		float short_tick=band(notch,.052)*band(r-.962,.011);
		float long_tick=band(sector,.012)*band(r-.881,.054);
		float powder=coal(soil*.88);
		float foot=(1.-smoothstep(.06,.27,r+.08*(powder-.5)))*(.17+.19*powder);
		vec3 gold=mix(ink,vec3(1.32,.65,.2),.5+.38*bracket);
		return imprint(vec3(.037,.019,.009),.024+foot,gold,
			.71*rim+.56*bracket+.43*short_tick+.54*long_tick);
	}
	if(mark==3){
		// Thorned vine. A second winding stem tucks under every other thorn.
		float coil=sin(37.69911*turns+age*.38);
		float stem=band(r-.914-.024*coil,w);
		float under=band(r-.914+.024*coil,w*.79);
		float k=fract(12.*turns+.5+age*.120958)-.5;
		float spine=band(r-.844-.57*abs(k),w*1.33)*(1.-smoothstep(.104,.137,abs(k)));
		float bloom=coal(soil*1.15+1.4);
		float bruise=.10*smoothstep(.5,.78,bloom)*(1.-smoothstep(.0,.56,r));
		vec3 purple=mix(ink,vec3(.51,.19,.88),.66);
		return imprint(vec3(.056,.018,.089),.039+bruise,mix(purple,vec3(.58,.96,.27),max(spine,stem*.72)),
			.71*rim+.39*stem+.26*under+.47*spine);
	}
	// Healing salve. A thin gold midrib runs along each pointed jade leaf.
	float x=r-.886;
	float y=(fract(turns*12.+.5)-.5)*.47-.43*x;
	float boundary=abs(y)+8.1*x*x-.037;
	float leaf=1.-smoothstep(-w,w,boundary);
	float vein=band(y,.62*w)*leaf;
	float glint=band(boundary,.74*w);
	float breath=.5+.5*cos(6.283185*(age*.99-r*.86));
	vec3 jade=mix(ink,vec3(.14,.82,.42),.5);
	vec3 thread=mix(jade,vec3(1.33,.96,.36),max(vein,glint*.57));
	return imprint(vec3(.091,.52,.234),.023+.045*breath*breath,thread,
		.63*rim+.22*leaf+.34*vein+.31*glint);
}

// Cast ground remains registered to the terrain. Moving zones carry their
// envelope with the actual owner, while the fine sand stays in world space.
vec4 weather(float r,float a,float w,float rim){
	float inside=1.-smoothstep(.82,.988,r);
	if(mark==5){
		// A fixed crust splits along its grain. Heat flows through the fissures.
		vec2 q=soil*.52;
		float rough=coal(q*3.81);
		float n=coal(q+.27*rough)+.12*(rough-.5);
		float heat=.63+.23*sin(7.16*age+3.7*q.x+rough*4.1)+.13*cos(age*4.7-q.y*2.4);
		float fissure=band(n-.524,.016)*smoothstep(.26,.59,rough);
		float hot=smoothstep(.54,.78,n)*heat;
		vec3 rock=mix(vec3(.032,.014,.009),vec3(.41,.058,.008),hot);
		vec3 crack=mix(vec3(1.63,.214,.014),vec3(1.87,.52,.062),heat);
		return imprint(rock,inside*(.18+.13*rough+.09*hot), mix(crack,ink,rim*.61),
			.71*rim+inside*fissure*(.13+.51*heat));
	}
	if(mark==6){
		// A hot wind leaves broken oblique ash streaks above dry scorches.
		vec2 q=mat2(vec2(.89,.456),vec2(-.456,.89))*soil;
		float scar=coal(q*vec2(.77,1.23));
		float streak=coal(q*vec2(.71,4.29)+vec2(-.44*age,scar*1.06));
		float ash=smoothstep(.38,.84,streak)*smoothstep(.19,.51,scar);
		float burnt=smoothstep(.29,.61,scar);
		float fleck=smoothstep(.73,.91,streak)*smoothstep(.43,.65,scar);
		vec3 dry=mix(vec3(.044,.016,.007),vec3(.38,.27,.175),ash);
		vec3 coal_light=mix(vec3(1.44,.22,.037),ink,.67+.33*rim);
		return imprint(dry,inside*(.055+.21*burnt+.075*ash),coal_light,.67*rim+.48*fleck*inside);
	}
	if(mark==7){
		// Shadow of the eight hanging panels, with an iris-coloured narrow hem.
		float lobe=cos(8.*(a-.16*age));
		float depth=r+.043*lobe;
		float scallop=band(depth-.897,w*.89);
		float shade=1.-smoothstep(.67,.986,depth);
		float fold=.5+.5*sin(3.*a+4.1*r-age*.69);
		float glint=.5+.5*cos(age*3.17);
		vec3 silk=mix(vec3(.022,.032,.074),vec3(.005,.007,.019),fold);
		vec3 moon=mix(ink,vec3(.44,.84,.91),.23+.17*glint);
		return imprint(silk,inside*.061+shade*(.17+.069*fold),moon,
			.67*rim+(.12+.13*glint)*scallop);
	}
	// The two counterrotating millstones sweep narrow tracks through grit.
	float grain=coal(soil*2.17);
	float dust=coal(soil*.68+grain*.36);
	float route=r+.035*(dust-.5);
	float turn=.5+.5*cos(5.*(a-age*.73));
	float back=.5+.5*cos(5.*(a+age*1.18-.87));
	float outer=band(route-.83-.019*turn,.028);
	float inner=band(route-.47+.019*back,.022);
	float groove=outer*(.31+.69*turn)+inner*(.27+.73*back);
	float grit=smoothstep(.43,.77,grain);
	vec3 sand=mix(vec3(.106,.05,.023),vec3(.48,.29,.13),grit);
	vec3 ochre=mix(ink,vec3(1.43,.87,.36),grit*.59);
	return imprint(sand,inside*(.051+.096*dust+.13*groove),ochre,
		.67*rim+groove*(.089+.34*grit));
}

vec4 binding(float r,float a,float w,float rim){
	if(mark==9){
		// The gaps in the oblong links are clear. Small cross-links catch passing light.
		vec2 p=vec2(.233*(fract(a*3.819719+.5)-.5),r-.916);
		float hoop=band(length(vec2(max(.0,abs(p.x)-.043),p.y))-.033,w*1.24);
		float pin=band(p.y,w*1.57)*smoothstep(.044,.058,abs(p.x));
		float glint=.5+.5*sin(4.*a-age*3.62);
		vec3 iron=mix(vec3(.23,.28,.31),vec3(.85,.94,.97),glint*.71);
		vec3 brass=mix(ink,vec3(1.23,.64,.19),.62);
		return imprint(vec3(.109,.078,.043),.037,mix(brass,iron,hoop*(1.-pin)),
			.62*rim+.54*hoop+.69*pin);
	}
	if(mark==10){
		// The bell's two pulses carry a low violet standing wave over the shoal.
		float swell=sin(3.*a-age*1.27)+.47*cos(7.*a+1.13*age);
		float wave=cos(23.*r-7.79115*age+.81*swell);
		float crest=smoothstep(.85,.998,wave)*smoothstep(.07,.32,r)*(1.-smoothstep(.78,.96,r));
		float petals=band(r-.925-.026*cos(10.*a+.46*age),w);
		float glint=.5+.5*sin(4.*a-2.13*age+r*12.);
		vec3 foam=mix(vec3(.32,.54,.79),vec3(.79,.56,1.04),glint);
		return imprint(mix(ink,vec3(.043,.23,.34),.63),.056+.019*wave,foam,
			.65*rim+.29*petals+crest*(.07+.124*glint));
	}
	if(mark==11){
		// Seven failing ledges curl towards a dark, quiet centre.
		float grain=coal(soil*1.17);
		float spiral=7.*a+5.1*r-age*.84;
		float shelf=r+.049*sin(spiral)+.045*(grain-.5);
		float edge=band(shelf-.814,w*1.56)+.5*band(shelf-.606,w);
		float depth=1.-smoothstep(.06,.88,shelf);
		float glint=smoothstep(.31,.75,grain)*smoothstep(-.4,.85,cos(spiral));
		vec3 stone=mix(vec3(.076,.044,.105),vec3(.006,.002,.011),depth);
		vec3 silver=mix(vec3(.43,.29,.62),vec3(.86,.81,.92),glint);
		return imprint(stone,.105+.26*depth,silver,.71*rim+edge*(.13+.34*glint));
	}
	// Six ice ribs branch at sixty degrees. Fine frost stays off the units.
	float theta=(fract(a*.95492966+.5)-.5)*1.04719755;
	vec2 ice=vec2(cos(theta),abs(sin(theta)))*r;
	float n=coal(soil*1.46);
	float span=smoothstep(.12,.24,r)*(1.-smoothstep(.85,.947,r));
	float web=band(ice.y,w*1.46);
	float burr=abs(fract((ice.x-.62*ice.y)*6.+.5)-.5)/6.;
	float twig=band(burr,w*.77)*(1.-smoothstep(.021,.145,ice.y));
	float freeze=smoothstep(.0,.28,age-.24*r);
	float sheen=.5+.5*sin(13.1*r-4.62*age+n*2.7);
	vec3 frost=mix(ink,vec3(.72,1.14,1.32),.34+.55*sheen);
	return imprint(vec3(.161,.34,.53),(.044+.086*n)*freeze,frost,
		.68*rim+(.23*web+.18*twig)*freeze*span*(.72+.41*sheen));
}

void fragment(){
	vec4 layer;
	if(mark==0){
		layer=ordinary(1.-abs((mat3(INV_VIEW_MATRIX)*VIEW).y));
	}else{
		float r=length(point);
		float a=atan(point.y,point.x+.00001);
		// Keep the whole rim inside the real radius, with a pixel floor at RTS zoom.
		float w=clamp(max(.042/max(1.,extent),.62*fwidth(r)),.0022,.021);
		float rim=smoothstep(1.-3.2*w,1.-1.21*w,r);
		if(mark<=4){
			layer=ward(r,a*.15915494,w,rim);
		}else if(mark<=8){
			layer=weather(r,a,w,rim);
		}else if(mark<=12){
			layer=binding(r,a,w,rim);
		}else{
			layer=vec4(ink,.55*rim);
		}
		layer.a*=1.-smoothstep(1.-1.13*w,1.,r);
	}
	if(ice_cross>0.){
		float gap=min(abs(point.x),abs(point.y))-ice_cross;
		layer.a*=1.-smoothstep(-.008,.006,gap);
		float edge=(1.-smoothstep(.0,.018,abs(gap)))*(1.-smoothstep(.978,1.,length(point)));
		layer.rgb=mix(layer.rgb,vec3(.54,.86,.98),edge);
		layer.a=max(layer.a,edge*.78);
	}
	if(quiet_center>0.){
		float gap=length(point)-quiet_center;
		layer.a*=smoothstep(-.006,.008,gap);
		float rim=1.-smoothstep(.0,.016,abs(gap));
		layer.rgb=mix(layer.rgb,vec3(1.,.72,.35),rim);
		layer.a=max(layer.a,rim*.66);
	}
	if(dot(broadside,broadside)>.5){
		float wing=abs(dot(point,broadside))/max(.0001,length(point));
		layer.a*=1.-smoothstep(.892,.914,wing);
	}
	ALBEDO=layer.rgb;
	ALPHA=clamp(layer.a*fade,.0,.95);
}
