shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler3D eddies : filter_linear,repeat_enable;
uniform bool chip=false;
varying vec3 rest;
varying flat vec2 heat;
void vertex(){
	rest=VERTEX;
	if(chip){
		heat=INSTANCE_CUSTOM.xy;
		float cut=.67+.51*fract(sin(dot(VERTEX,vec3(52.23,-18.1,17.9)))*131.719);
		VERTEX*=cut;
	}else{
		heat=vec2(1.,.0);
	}
}
void fragment(){
	// R tracks temperature deep in the crevices. Occlusion affects only rock.
	vec3 grain=texture(eddies,rest*.84).xyz;
	vec3 chips=texture(eddies,rest*2.36+grain.g*.042).xyz;
	float pores=grain.r*.42+grain.b*.23+chips.g*.35;
	float black=chip?.34:COLOR.g;
	float face=chip?.79:COLOR.b;
	float fissure=chip?(.076+.21*heat.y+1.16*(pores-.58)):COLOR.r;
	float fire=clamp((fissure+.19*(pores-.46))*heat.x,0.,1.);
	vec3 rock=mix(vec3(.009,.006,.005),vec3(.079,.063,.057),clamp(.56*black+1.47*pores-.61,0.,1.));
	float iron=smoothstep(.035,.34,fire);
	vec3 glow=mix(vec3(.57,.032,.004),vec3(3.72,.47,.009),smoothstep(.11,.47,fire));
	glow=mix(glow,vec3(7.7,3.46,.44),smoothstep(.46,.76,fire));
	glow+=vec3(2.2,3.8,1.66)*smoothstep(.72,.98,fire);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	ALBEDO=rock*face*(1.-.44*iron);
	NORMAL=normalize(NORMAL+.23*(chips.zxy-.5)+.19*(grain.xyz-.5));
	EMISSION=glow*iron+vec3(1.42,.17,.013)*rim*heat.x*(chip?.13:.74);
	ROUGHNESS=clamp(.74+.27*pores-.27*iron,.39,1.);
	AO=face;
}
