shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/near_lens80.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"
#include "res://shaders/brocade79.gdshaderinc"
// A sewn hanging standard, tied across the top. Both sides carry readable
// lettering. The one-off viewport contains only the opacity of the ink.
uniform sampler2D scroll : filter_linear, repeat_disable;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 extent=vec2(120.);
uniform vec3 ground_dye : source_color;
uniform vec3 braid : source_color;
uniform vec3 letters : source_color;
uniform float column=0.;
uniform float cloth_phase=0.;
uniform float wind=0.;
uniform float rain=0.;
varying vec3 world_position;
varying vec3 cloth_right;
varying float hem;
varying float fold;

vec3 woven(vec2 q){
	float l=clamp(q.y,0.,1.22);
	float y=q.y;
	float x=q.x;
	float w=.12+wind*.88;
	float time=cloth_phase;
	float phase=time-3.12*y+column*1.921;
	float lift=sin(phase+1.43*x);
	float billow=sin(phase*.731-2.44*y+5.2*x);
	float rhythm=sin(phase*.57)*.34;
	// Closely gathered folds descend from each tie, broadening into loose ripples.
	float crease=sin(x*26.04-.87+rhythm+2.34*y+lift*.39);
	float curl=sin(x*12.13+lift*1.1+phase*.43-2.731*y);
	float flare=.51+.38*sin(time*.794-y*2.3);
	float tip=smoothstep(.0,.071,l);
	float bend=tip*l*(.307+.67*w);
	float slack=sin(x*13.02-.435);
	vec3 p=vec3(.129+1.31*x,5.712-3.584*y,0.);
	p.x+=bend*(.038+.18*flare+.13*lift+.079*billow+.091*x*curl);
	// The taper and iron hoops reach 99 mm near the flying ends.
	p.x=max(.111+.08*x,p.x);
	p.y+=-.019*slack*slack*(1.-tip)+bend*bend*(.124+.213*flare+.072*billow+.065*curl);
	p.z+=tip*(.028*crease*exp(-2.31*l)+.056*curl)+bend*(.098*billow+.37*lift+.29*flare+.107*curl);
	// Hang the fine puckers from the five hemp ties of the existing crossbar.
	// Their scale and phase travel with the fabric, including its four tails.
	float tuck=(p.x-.193)*20.39995;
	float tension=exp(-3.47*l);
	float gather=sin(tuck+1.23*l*billow)+.33*sin(2.*tuck+.38*lift);
	float dart=sin(x*39.71+3.78*y+2.11*curl+.82*lift+column);
	float edge=1.-smoothstep(.0,.139,min(x,1.-x));
	p.z+=tip*(.0156*gather*tension+dart*(.004+.006*edge)*(.99-.36*rain));
	p.y+=tip*bend*(.019*dart*edge-.094*rain);
	// The right-hand loop gathers a little cloth inward below the tie.
	// Leave the top anchored, with clearance around the weighted fringe.
	float under=smoothstep(4.79,4.963,p.y)*(1.-smoothstep(5.264,5.568,p.y));
	p.x-=smoothstep(.78,1.,x)*under*(1.-smoothstep(.116,.212,abs(p.z)))*.042;
	return p;
}

void vertex(){
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	hem=UV2.x;
	if(hem>1.5){
		// Loose threads below the knot lag behind the heavy inner tassel.
		float loose=UV2.y;
		float side=sign(VERTEX.x-.629);
		float phase=cloth_phase*.811+column*1.921+side*.739-.64*loose;
		float pull=loose*(.34+.66*wind)*(1.-.38*rain);
		float ripple=sin(2.71*phase+VERTEX.z*17.);
		float drift=.063*sin(phase)+.019*ripple;
		VERTEX.z+=pull*drift;
		VERTEX.x+=side*pull*(.017+.011*sin(1.233*phase));
		VERTEX.y+=pull*loose*abs(drift)*.184;
		NORMAL=normalize(NORMAL+vec3(.0,pull*drift*4.3*NORMAL.z,.0));
		cloth_right=vec3(1.,.0,.0);
		fold=.0;
	}else{
		vec2 q=UV;
		q.y+=.0012*UV2.y*sin(71.*q.x+column*2.71);
		VERTEX=woven(q);
		vec3 left_hem=woven(q-vec2(.012,0.));
		vec3 right_hem=woven(q+vec2(.012,0.));
		vec3 across=right_hem-left_hem;
		vec3 vertical=woven(q+vec2(0.,.002))-VERTEX;
		NORMAL=normalize(cross(vertical,across));
		// A hollow on one side is a raised fold on the other. Use signed
		// curvature for the portion of the diffuse sky hidden by the cloth.
		fold=clamp(dot(left_hem+right_hem-2.*VERTEX,NORMAL)*37.,-.163,.163);
		cloth_right=normalize(mat3(MODELVIEW_MATRIX)*across);
	}
	world_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"
void fragment(){
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float seen=texture(sight,world_position.xz/extent).r;
	vec3 daylight=surface_daylight(world_position);
	if(hem>1.5){
		// Rope and aged brass. Both sample the same cloud mask as the cloth.
		float bronze=step(2.5,hem);
		float patina=yarn_dye(UV*23.27+column)*(1.-smoothstep(.013,.061,length(fwidth(UV))));
		NORMAL=normalize(FRONT_FACING?NORMAL:-NORMAL);
		ALBEDO=COLOR.rgb*seen*daylight*(.96+.28*patina-.185*rain);
		METALLIC=.52*bronze;
		SPECULAR=seen*(.147+.194*bronze);
		ROUGHNESS=.851-.274*bronze-.077*patina-.129*rain;
		BACKLIGHT=vec3(.0);
		AO=.922;
	}else{
		// Mirror only the calligraphy. Ink soaks into the same uneven fibres
		// on both faces. It receives the light of the scene, with no emission.
		vec2 q=vec2(FRONT_FACING?UV.x:1.-UV.x,UV.y);
		vec2 at=vec2((q.x+column)/3.,q.y);
		vec2 radius=min(vec2(.019,.037),.33*fwidth(at));
		float centre=texture(scroll,at).a;
		float corners=texture(scroll,at+radius).a+texture(scroll,at-radius).a;
		corners+=texture(scroll,at+vec2(radius.x,-radius.y)).a+texture(scroll,at+vec2(-radius.x,radius.y)).a;
		float text=smoothstep(.063,.848,(corners+centre*2.)/6.)*(1.-step(.5,hem));
		vec2 metres=UV*vec2(1.31,3.584);
		vec2 pixel=fwidth(metres);
		float footprint=max(pixel.x,pixel.y);
		float detail=1.-smoothstep(.007,.018,footprint);
		vec2 wrap=min(UV,1.-UV)*vec2(1.31,3.584);
		float horizontal=step(wrap.y,wrap.x);
		float along=mix(metres.y,metres.x,horizontal);
		float waviness=sin(13.83*along+column)+.41*sin(27.93*along+1.13*column);
		float rim=min(wrap.x,wrap.y)+.0028*waviness;
		float aa=max(.003,.588*fwidth(rim));
		float line=smoothstep(.116-aa,.116+aa,rim)-smoothstep(.138-aa,.138+aa,rim);
		float band=1.-smoothstep(.083-aa,.083+aa,rim);
		float cord=max(line,band);

		// Streaks of sun-bleached dye follow the hanging warp. Scuffing and
		// faded patches build up towards the exposed hem, not uniformly.
		vec2 batch=metres+column*vec2(.413,1.915);
		float blot=yarn_dye(batch*vec2(4.23,2.12))*(1.-smoothstep(.069,.217,footprint));
		float streak=yarn_dye(batch*vec2(21.31,4.97))*(1.-smoothstep(.014,.064,footprint));
		float fade=smoothstep(.026,.461,blot+.62*streak+.059*UV.y);
		float worn=clamp(.122+.238*smoothstep(.39,1.,UV.y)+.396*fade
			+.531*(1.-smoothstep(.0,.072,rim))+.166*hem,.0,1.);
		vec4 yarn=brocade79(metres,pixel,column,cord,worn);

		// Two-tone saddle stitch and a row of lozenges in the binding.
		// Integrate both to their mean before they reach tactical zoom.
		float stitch=smoothstep(.057-aa,.057+aa,rim)-smoothstep(.071-aa,.071+aa,rim);
		float roll=smoothstep(.069-aa,.081+aa,rim)-smoothstep(.081-aa,.093+aa,rim);
		float tooth=cos(along*163.17+column+.39*waviness+rim*56.)*detail;
		float diamond=abs(fract(along*11.43+.5)-.5)*.049+abs(rim-.033);
		float a=max(.002,.47*footprint);
		float brocade=smoothstep(.015-a,.015+a,diamond)-smoothstep(.026-a,.026+a,diamond);
		brocade*=smoothstep(.059,.107,max(wrap.x,wrap.y))*(1.-smoothstep(.011,.031,footprint));
		float ridge=(.081-rim)*roll*detail;
		vec2 edge_normal=mix(vec2(sign(.5-UV.x),.0),vec2(.0,sign(.5-UV.y)),horizontal);

		// Broken, finer diagonal creases between the large simulated folds.
		// The warp stays attached to the fabric as the rain softens it.
		float pleat=sin(47.2*batch.x+4.5*batch.y+2.76*sin(batch.y*2.81)+2.82*blot);
		float wrinkle=sin(76.1*batch.x-15.96*batch.y+1.51*pleat+4.62*streak);
		vec2 crinkle=vec2(.103,.021)*pleat*(.67+.57*blot)*(1.-smoothstep(.022,.061,footprint));
		crinkle+=vec2(.055,-.018)*wrinkle*(.82+streak)*(1.-smoothstep(.011,.035,footprint));
		vec3 n=normalize(NORMAL);
		vec3 right=normalize(cloth_right-n*dot(n,cloth_right));
		vec3 down=cross(right,n);
		vec2 slope=yarn.xy*1.43+edge_normal*(ridge*16.+.119*stitch*tooth)+crinkle*(1.-rain*.372);
		NORMAL=normalize((FRONT_FACING?n:-n)+right*slope.x+down*slope.y);
		float grazing=1.-clamp(dot(NORMAL,VIEW),.0,1.);
		float damp=clamp(rain*(.8+.17*UV.y+.42*(1.-yarn.z)),.0,1.);
		vec3 dyed=mix(ground_dye,braid,cord);
		vec3 silk=fibre_colour79(dyed,yarn,grazing,damp,cord);
		silk*=1.+.138*streak-.156*roll+stitch*(.059+.413*tooth)-hem*.135+.226*brocade;
		silk=mix(silk,silk*vec3(.991,1.104,1.133)+vec3(.009,.009,.006),fade);
		vec3 ink=letters*(.931+.782*(yarn.z-1.)+.197*streak-.152*damp);
		silk=mix(silk,ink,text*(.954-.094*fade-.113*yarn.w));
		ALBEDO=silk*seen*daylight;
		METALLIC=.0;
		ROUGHNESS=clamp(.819-.179*damp-.152*cord+.174*(1.-yarn.z)+.081*yarn.w-.048*tooth*cord-.071*brocade,.475,.96);
		SPECULAR=seen*(.151+.136*cord+.061*damp);
		AO=1.-.197*roll-.129*(1.-smoothstep(.0,.121,UV.y))-max(.0,FRONT_FACING?fold:-fold);
		BACKLIGHT=silk*seen*daylight*(.111-.051*cord-.024*damp-.027*text);
	}
	RECEIVE_SUN(world_position);
}
