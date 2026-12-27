shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 仅水纹随时间移动。岸与水下卵石按米落在同一位置，不跟着屏幕或波峰游移。
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform sampler2D shale : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D pebbles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform float air_time;
uniform vec2 origin;
varying vec2 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz-origin;
}
void fragment(){
	vec3 depthmap=texture(field,(world+vec2(28.,15.))/vec2(80.,45.)).gba;
	vec2 chart=depthmap.yz;
	if(chart.x<.071 || world.y < -15.61)discard;
	vec3 slow=texture(noise_map,world*vec2(.132,.174)).rgb-.5;
	vec3 bank=texture(noise_map,world*.725+slow.rg*.053).rgb-.5;
	float from_edge=(chart.x-.51)*1.39+.367*slow.g+.186*bank.r;
	float depth=smoothstep(-.082,.64,from_edge+.148*bank.g);
	vec2 flow=vec2(-world.y,world.x);
	float junction=smoothstep(.071,.929,chart.y);
	vec3 primary=mix(texture(ripple,world*vec2(.361,.213)-vec2(.079,.004)*air_time).rgb,
		texture(ripple,flow*vec2(.361,.213)-vec2(.079,.004)*air_time).rgb,junction)-.5;
	vec3 ripple2=mix(texture(ripple,world*vec2(.789,.438)-vec2(.15,-.028)*air_time).rgb,
		texture(ripple,flow*vec2(.789,.438)-vec2(.15,-.028)*air_time).rgb,junction)-.5;
	vec2 swell=.5*primary.rg+.28*ripple2.gb;
	vec4 pebble=texture(shale,world*.69+.026*swell).rgba-.5;
	vec4 bed=texture(pebbles,(world+.039*swell)/4.21)-vec4(.5,.5,.47,.484);
	float hollow=1.-smoothstep(.0,.157,abs(from_edge+.006));
	float smooth_water=smoothstep(.07,.58,depth);
	float eddy=4.*junction*(1.-junction);
	if(from_edge<-.076){discard;}
	float lap=primary.b+.76*ripple2.g;
	float backwater=smoothstep(.37,.784,lap+bank.b*.21);
	vec3 stone=mix(vec3(.081,.059,.036),vec3(.139,.162,.111),.43+bank.g);
	stone*=.769+.883*pebble.b+.33*pebble.a+.955*bed.b+.312*bed.a;
	stone*=1.-.32*hollow;
	vec3 water=mix(vec3(.025,.079,.061),vec3(.009,.042,.049),depth);
	vec3 wave=mix(water*.51,water*1.82,clamp(.47+lap*.76+.27*slow.g,.0,1.));
	float scum=(1.-smoothstep(.001,.088,abs(from_edge-.051+.10*bank.r)))*smoothstep(-.16,.383,bank.g+.45*lap);
	float foam=backwater*.29+.27*scum;
	foam+=eddy*.18*smoothstep(.054,.45,ripple2.g+.48*bank.g);
	wave=mix(wave,vec3(.043,.102,.085)*(.89+.693*bed.b+.53*ripple2.g),.341*eddy+.279*(1.-smooth_water));
	vec3 c=mix(stone,wave,.13+.78*depth);
	c=mix(c,vec3(.358,.415,.364),foam*.71);
	c*=1.-.17*hollow;
	vec2 slope=mix(swell,vec2(swell.y,-swell.x),junction)*.529+(pebble.rg*.41+bed.rg*.67)*(1.-depth);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz);
	ALBEDO=c*(1.+slow.g*.27)*(1.-.67*depthmap.x);
	EMISSION=vec3(.059,.137,.163)*(.139*depth+.716*foam);
	ROUGHNESS=mix(.56,.245,depth);
	SPECULAR=.156+.153*depth;
}
