shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/prelight.gdshaderinc"

#include "res://shaders/dress_light.gdshaderinc"

void vertex() {
	dress_view=dress_exposure(VERTEX.y,length(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
}

// One surface. Original UV islands still designate livery and spirit inlays.
// The separate portrait pieces carry metalness and roughness through UV0.
uniform vec3 livery : source_color = vec3(0.16, 0.64, 0.65);

// Garment panels keep their own glTF chart. V separates linen, embroidered
// silk and edge braid. The mace wrap reaches 3.888 and must stay untagged.
uniform sampler2D linen_sheet : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_sheet : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D piping_sheet : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weft : filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_thread81 : filter_linear_mipmap, repeat_enable;
uniform sampler2D braid_thread81 : filter_linear_mipmap, repeat_enable;

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float glow=step(24.,UV.x);
	float dyed=step(10.,UV.x)*(1.-glow);
	float fitted=step(4.,UV.x)*(1.-step(-6.,UV.y));
	vec3 transfer=prelight_transfer(UV2,COLOR.a);
	float cavity=1.-dot(transfer,vec3(.233,.686,.081));
	vec3 swatch=COLOR.rgb;
	float neutral=1.-smoothstep(.036,.156,abs(swatch.r-swatch.b)+abs(swatch.g-swatch.b));
	float steel=smoothstep(.173,.461,dot(swatch,vec3(.213,.715,.072)))*neutral;
	float copper=smoothstep(.09,.24,swatch.r-swatch.b)*smoothstep(.055,.182,swatch.g-swatch.b);
	float hardware=max(steel,copper*.79)*(1.-dyed)*(1.-glow);
	float metal=mix(hardware*.59,clamp(UV.x-4.,0.,1.),fitted);
	float grain=mix(.815-.364*hardware,clamp(UV.y+8.,.24,1.),fitted);
	// The battle hair islands store FINISH["Hair and whiskers"] in UV0.
	// They have no longitudinal chart. Keep their baked strand colour
	// and shade the locks as keratin without sampling a constant texel.
	bool locks=abs(UV.x-4.04)<.007 && abs(UV.y+7.412)<.009;
	if(locks){
		metal=.0;
		grain=.647;
	}
	vec3 pigment=mix(vec3(.704,.722,.726),vec3(1.),max(fitted,dyed));
	pigment*=mix(vec3(1.),livery,dyed);
	ALBEDO=swatch*pigment*(1.-.197*cavity)*mix(vec3(1.),transferred_chroma(transfer),.46);
	// Uncharted skirt gores in the field mesh retain the original matte
	// material in the U=4+metal,V=roughness-8 band.
	float matte=fitted*(1.-smoothstep(.02,.095,metal))*smoothstep(.795,.855,grain);
	ALBEDO*=mix(vec3(1.),flax_scatter(dress_view,swatch),matte);
	EMISSION=1.34*swatch*glow;
	ROUGHNESS=clamp(grain+.135*cavity-.037*metal,.292,.941);
	METALLIC=metal;
	SPECULAR=.158+.336*metal;
	if(locks){SPECULAR=.104;}
	AO=clamp(1.-.72*cavity,.232,1.);
	AO_LIGHT_AFFECT=.24;
	RIM=dress_rim(dress_view,metal,dot(NORMAL,VIEW));
	RIM_TINT=.69;
	// Derivatives remain well-defined at the edges of a textile patch.
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	if (UV.y > 5.5 && UV.x < 9.5) {
		vec3 base;
		vec2 tile;
		float silk = 0.;
		if (UV.y < 8.5) {
			base = swatch * textureGrad(linen_sheet, UV, dx, dy).rgb * flax_scatter(dress_view,swatch);
			tile = vec2(2.7,2.4);
		} else if (UV.y < 10.5) {
			// Restore the near material's multiplicative thread colour from
			// a field mesh that already carries the entire blue dye.
			base = swatch * vec3(9.65,7.23,4.91) * textureGrad(cloud_sheet, UV, dx, dy).rgb;
			silk = 1.;
			tile = vec2(5.,7.6);
		} else {
			base = mix(swatch, vec3(.748,.67,.542),.59) * textureGrad(piping_sheet, UV, dx, dy).rgb;
			silk = 1.;
			tile = vec2(1.17,.314);
		}
		vec4 weave = textureGrad(weft, UV*tile, dx*tile, dy*tile);
		vec4 pile = vec4(.5,.5,.5,weave.a);
		if(silk<.5){
			mat2 broad = mat2(vec2(.136,.074),vec2(-.074,.136));
			pile = textureGrad(weft, broad*(UV*tile)+vec2(.17,.32),
				broad*(dx*tile), broad*(dy*tile));
		}
		float raised = smoothstep(-.095,.15,weave.b-.5);
		float thread = silk*smoothstep(.04,.17,base.r-base.b)*smoothstep(.044,.205,base.g);
		float detail = .382*(pile.b-.5)+.67*(weave.b-.5);
		vec3 dye = mix(vec3(.845,.914,.98),vec3(.998,.884,.688),thread);
		float finish = .673+.225*weave.a+.245*(pile.a-weave.a)-thread*(.156+.087*raised);
		if(silk>.5){
			// The integer V offset in shape75_brocade.chart preserves the
			// exact repeat origin. One filtered sample replaces the second
			// hemp layer, disappearing once the cord is too small to read.
			bool cloud_panel=UV.y<10.5;
			vec2 size81=cloud_panel ? vec2(1024.) : vec2(768.,192.);
			float span=max(length(dx*size81),length(dy*size81));
			float read81=1.-smoothstep(17.,101.,span);
			detail*=.57;
			if(read81>.0){
				vec4 cord;
				if(cloud_panel){cord=textureGrad(cloud_thread81,UV,dx,dy);}
				else{cord=textureGrad(braid_thread81,UV,dx,dy);}
				thread=mix(thread,thread*.11+.84*cord.b,read81);
				detail*=1.-.49*cord.b*read81;
				finish=mix(finish,cord.a+.052*cavity+.032*(weave.b-.5),read81);
				vec2 slope=(cord.rg-.5)+(weave.rg-.5)*(.59-.31*cord.b);
				float relief=1.752*(1.-.52*dress_view.y)*read81;
				NORMAL=normalize(NORMAL+relief*(TANGENT*slope.x+BINORMAL*slope.y));
			}
		}
		ALBEDO = base*dye*(1.+.85*detail)*(1.-.125*cavity)*mix(vec3(1.),transferred_chroma(transfer),.431);
		ROUGHNESS = clamp(finish,.477,.96);
		METALLIC = .28*thread;
		SPECULAR = .122+.143*thread;
		AO = clamp((1.-.63*cavity)*(1.-.20*smoothstep(.06,.31,.5-weave.b)),.22,1.);
		RIM += .017*raised;
		RIM_TINT = .84;
		BACKLIGHT = base*vec3(.033,.036,.038)*AO;
	}
	ALBEDO=dress_light(dress_view,dyed,ALBEDO);
	ALBEDO*=projected_daylight((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
