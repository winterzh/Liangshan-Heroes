uniform sampler2D litter79 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 litter_rect79=vec4(0.);
uniform vec2 maple_root79=vec2(0.);
uniform sampler2D trail_distance79 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec4 trail_rect79=vec4(0.);

// 地图上仅堂前的老枫有这一层，落叶位移、瞬时投影和战争迷雾仍由引擎控制。
float hall_litter79(vec2 metre,vec2 span,float distance_m,vec4 mud,vec4 leaf,inout vec3 pigment){
	vec2 uv=(metre-litter_rect79.xy)*litter_rect79.zw;
	if(litter_rect79.z<=.0 || distance_m>38. || any(greaterThan(abs(uv-.5),vec2(.5)))){return .0;}
	float lod=log2(max(1.,32.*(.6*min(span.x,span.y)+.4*max(span.x,span.y))));
	float fallen=textureLod(litter79,uv,lod).r;
	float fade=1.-smoothstep(29.,38.,distance_m);
	float shade=fallen*fade;
	vec2 toe=metre-maple_root79;
	float collar=fade*(1.-smoothstep(.073,.624,dot(toe,toe)+.148*mud.a+.137*leaf.b));
	vec3 humus=vec3(.049,.034,.019)*(1.+1.03*mud.b+.47*leaf.b);
	pigment=mix(pigment,humus,.71*collar);
	pigment*=1.-vec3(.246,.312,.389)*shade;
	return shade;
}

// 北岸小径。与石层、地被共用放线，路心约六十公分，其余由草泥交错露出。
// 树根的干湿和延伸只取自仍在场的树脚，不保留建造前的根影。
void grove_path79(vec2 metre,vec2 span,vec4 foot,vec2 drift,vec2 fleck,vec4 mud,vec4 leaf,
		float grit,vec3 lane,inout vec3 pigment,inout vec2 relief,inout float track,inout float rut){
	vec2 uv=(metre-trail_rect79.xy)*trail_rect79.zw;
	if(trail_rect79.z<=.0 || any(greaterThan(abs(uv-.5),vec2(.5)))){return;}
	float pixel=max(span.x,span.y);
	float mark=textureLod(trail_distance79,uv,log2(max(1.,pixel*8.))).r;
	if(mark<.058){return;}
	float d=(1.-mark)*1.25;
	float bite=clamp(.273*drift.y+.193*fleck.x+.481*leaf.b-.417*mud.a-.322*grit,-.219,.227);
	float centre=1.-smoothstep(.221,.468,d+.419*bite);
	float fringe=1.-smoothstep(.304,.936,d+bite);
	float roots=smoothstep(.015,.376,foot.r);
	float worn=centre+(1.-centre)*fringe*(.719+.245*drift.x-.331*leaf.b);
	worn*=1.-.534*roots-.228*foot.g;
	worn=clamp(worn,0.,1.);
	if(worn<=.0){return;}

	float dampness=clamp(.273+.72*foot.b+.297*roots-.602*mud.b-.63*drift.x+.209*rain,0.,1.);
	vec3 clay=mix(vec3(.168,.108,.053),vec3(.088,.052,.029),dampness);
	clay*=1.+.563*mud.b+.302*grit+.271*fleck.y;
	clay=mix(clay,lane,.179+.232*centre);
	float chips=smoothstep(.093,.321,.659*mud.a+.714*mud.b+.44*grit);
	vec3 split=mix(vec3(.187,.157,.112),vec3(.103,.093,.079),dampness)*(.88+1.17*mud.b);
	clay=mix(clay,split,chips*(.836-.366*centre));
	vec2 pressed=mud.rg*(1.377-.513*centre+.342*chips)+leaf.rg*.165*(1.-centre);
	// 暴露的侧根沿土棱分叉，细于单像素时连续衰减。路心留给脚步。
	if(roots>.001 && d>.188 && pixel<.096){
		float stem=metre.x+.261*metre.y+.147*sin(metre.y*4.46+.44*metre.x)+.123*drift.x+.043*mud.b;
		vec2 phase=fract(vec2(1.59*stem,1.84*(stem-.714*metre.y)))-.5;
		vec2 dist=abs(phase)*vec2(.6289,.5435);
		float fibre=min(dist.x,dist.y+.014);
		float weight=roots*smoothstep(.188,.553,d)*(1.-smoothstep(.027,.096,pixel));
		float ridge=(1.-smoothstep(.006,.033+pixel*.46,fibre))*weight;
		float margin=(1.-smoothstep(.027,.071+pixel*.38,fibre))*weight;
		vec3 bark=mix(vec3(.135,.071,.032),vec3(.066,.032,.017),dampness);
		clay=mix(clay*(1.-.36*margin),bark*(1.+.811*mud.b+.391*fleck.y),ridge);
		vec2 direction=dist.x<dist.y+.014?vec2(1.,.261)*sign(phase.x):vec2(1.,-.453)*sign(phase.y);
		pressed+=direction*(.239*ridge*smoothstep(.0,.013,fibre));
	}
	pigment=mix(pigment,clay,worn);
	relief=mix(relief,pressed,worn);
	track=max(track,worn);
	rut=max(rut,.317*centre*(.842+.536*drift.y));
}

// 山寨青石。沿 Z 逐排放线，排内石缝错开。下列长度均为米。
// 由连续地面坐标先算像素覆盖范围，避免在石缝和草地分支内取导数。
// 返回 RG 为边缘法线的水平分量，B 为凹陷覆盖率，A 为每块石料的色差。
vec4 court_blocks79(vec2 metre, vec2 span, vec4 rock, vec4 mud, vec2 grit) {
	vec2 half_size;
	vec4 piece = paving_piece80(metre + vec2(0., .028 * rock.a), .4182, 39.17, half_size);
	vec2 edge = half_size - abs(piece.xy);
	vec2 aa = min(span * .548 + .0038, vec2(.256));
	float far_cell = smoothstep(.124, .362, max(.621 * span.x, span.y));

	// 受踩踏的石心露出细石英，压低粗纹起伏。檐脚和翘起的石缘下保留暗色泥垢。
	float shelter = clamp(2.37 * (1. - shoulder.y), .0, 1.);
	float rubbed = smoothstep(.192, .821, .694 - .184 * course.x + .73 * rock.a + .33 * grit.y - .562 * shelter);
	float loose = clamp((.194 - piece.w) * 6.27, .0, 1.);
	float chip = clamp(.057 - 1.835 * rock.a - 1.377 * grit.x + .877 * mud.g, .0, 1.);
	float corner = clamp(1. - 10.89 * (edge.x + edge.y), .0, 1.);
	float loss = corner * (.017 + .042 * chip + .032 * loose) + .011 * chip;
	float width = .0062 + .004 * piece.z + .0021 * grit.y + .0057 * loose + loss;
	float pitch = fract(piece.z * 12.83) - .5;
	vec2 cant = vec2(piece.z - .5, pitch) * (.018 + .062 * loose);
	vec3 joint = paving_lip80(piece.xy, edge, aa, width, chip, cant);

	// 断纹从一侧起裂，临近缝底的斜面略暗。小于一个像素时按面积滤去。
	if (piece.w > .787 && far_cell < .98) {
		float slope = pitch * 1.58;
		float cleft = piece.x + slope * piece.y + .283 * (fract(piece.z * 36.29) - .5);
		cleft += .247 * abs(piece.y + .091) + .038 * rock.b + .017 * grit.x + .008 * mud.b;
		float footprint = aa.x + aa.y * abs(slope);
		float cut = clamp(min(.0037, .5 * (footprint + .0037 - abs(cleft))) / footprint, .0, 1.);
		cut *= clamp(.964 - 5.13 * piece.y - .379 * rock.a, .0, 1.);
		joint.z = max(joint.z, cut);
		joint.xy -= vec2(1., slope) * (.23 * clamp(cleft / footprint, -1., 1.) * cut);
	}
	float lip = max(abs(joint.x), abs(joint.y));
	float bed = clamp(joint.z + lip * (.128 + .722 * shelter + .343 * chip), .0, 1.);
	float vein = clamp(1. - 10.4 * abs(rock.b + .361 * rock.a + .19 * mud.b + .139 * piece.z), .0, 1.);
	float tone = .019 + .829 * piece.z + .156 * rubbed - .112 * shelter + .174 * vein + .266 * rock.a + .178 * grit.y + .917 * mud.b - .076 * chip;
	joint.xy += rock.rg * (-.022 + .199 * chip - .208 * rubbed) + mud.rg * (.249 - .145 * rubbed);
	return vec4(joint.xy * (1. - far_cell), mix(bed, .073, far_cell), mix(clamp(tone, .0, 1.), .5, far_cell));
}
