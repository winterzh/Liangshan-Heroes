shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D patina : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D silk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float seconds = 0.;
uniform float wind = 0.;
uniform float sight = 1.;
varying vec3 fixed_point;
varying float cloth;

void vertex(){
	// Only the small table curtain, cords and tassels move. Keep the rail fixed.
	fixed_point = VERTEX;
	cloth = step(abs(VERTEX.x),.48)*step(VERTEX.y,.55)*step(-1.789,VERTEX.z);
	float v = smoothstep(.0,.44,.544-VERTEX.y) * cloth;
	float t = seconds*(3.4+wind*3.7) - 6.63*VERTEX.x;
	VERTEX.x += v*v*wind*(.17+.046*sin(t));
	VERTEX.y += v*wind*(.046+.014*cos(t*.77));
	VERTEX.z += v*(.004+.058*wind)*(.78+.47*sin(t+.31)+.23*sin(2.*t));
}

void fragment(){
	vec3 p = fixed_point;
	vec3 dye = COLOR.rgb;
	float x = abs(p.x);
	float cup = smoothstep(1.63,1.79,x)*(1.-smoothstep(.194,.254,abs(abs(p.z)-1.76)));
	float fire = smoothstep(1.042,1.401,p.y) * (1.-smoothstep(1.39,1.64,p.y)) * cup;
	float flicker = .82+.116*sin(seconds*9.04+p.x*6.07)+.064*sin(seconds*16.27+p.z);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	if(cloth>.5){
		vec4 fib = texture(silk,p.xy*3.63);
		float embroidery = smoothstep(.02,.17,dye.r-dye.b);
		ALBEDO = dye * (.48+.74*fib.b) * sight;
		METALLIC = .32*embroidery;
		ROUGHNESS = clamp(fib.a-.12*embroidery,.43,.93);
		NORMAL_MAP = vec3(fib.rg,1.);
		NORMAL_MAP_DEPTH = .42;
		SPECULAR = .24;
		BACKLIGHT = dye*.24*sight;
	} else if(x<.65 && p.z < -1.71 && p.y>.579 && p.y<1.24 && dye.r>4.8*dye.b) {
		vec4 fibre = texture(silk,vec2(p.x*.91+p.z*.57,p.y)*4.6);
		float lantern = smoothstep(.19,.34,x);
		float height = 1.-smoothstep(.04,.198,abs(p.y-.859));
		ALBEDO = dye * (.37+.77*fibre.b) * sight;
		ROUGHNESS = .753;
		NORMAL_MAP = vec3(fibre.rg,1.);
		NORMAL_MAP_DEPTH = .29;
		SPECULAR = .21;
		EMISSION = dye * (.32+.86*height) * (.57+fibre.b*.89)*lantern*sight;
	} else {
		vec2 uv = vec2(.83*p.x+.57*p.z,.19*p.x+p.y-.33*p.z);
		vec4 wear = texture(patina,uv*3.48);
		float stain = smoothstep(.396,.693,wear.a);
		vec3 copper = mix(dye,dye*vec3(.29,.62,.58),stain*.58)*(.94+(wear.b-.5)*1.18);
		ALBEDO = copper*sight;
		METALLIC = .69-.29*stain;
		ROUGHNESS = clamp(wear.a,.266,.761);
		NORMAL_MAP = vec3(wear.rg,1.);
		NORMAL_MAP_DEPTH = .61;
		SPECULAR = .36;
		vec3 warmth = vec3(.057,.011,.003) + copper*vec3(1.33,.55,.19);
		EMISSION = (copper*.049+warmth*fire*flicker*(1.-.47*stain))*sight;
	}
}
