shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// 与本作灵兽的材质分区一致。鳞、角、须、眼和鬃根保留不同反光。
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float crest = .0;
uniform float ebb = .0;
varying float spine;
varying flat int hide;
varying vec2 strand;
varying vec2 stains;

void vertex() {
	hide = int(floor(UV.x));
	strand = vec2((fract(UV.x)-.055)/.89,UV.y);
	spine = clamp((VERTEX.z+2.18)/3.81,.0,1.);
	stains = VERTEX.zy*.164+VERTEX.x*vec2(-.13,.091);
}

void fragment() {
	float n = texture(grain,strand*vec2(.73,.57)).b;
	// 尾部先退墨，涡纹同时从颈背、须角和龙腹蚀去，最后随雨汽收散。
	float ink = clamp(.5+2.3*(texture(grain,stains).a-.39),.0,1.);
	float soak = spine*.174+.54*ink+.213*n+.073*strand.x-ebb;
	if (soak < .0) { discard; }
	float rim = 1.-clamp(abs(dot(normalize(NORMAL), VIEW)),.0,1.);
	float leaf = smoothstep(.074,.69,COLOR.r+.47*COLOR.g);
	vec3 jade = mix(vec3(.004,.017,.035),vec3(.047,.244,.277),leaf);
	vec3 pale = vec3(.36,.76,.77);
	float gloss = .28;
	vec3 light = vec3(.0);
	if (hide == 2) {
		jade = mix(vec3(.021,.092,.14),vec3(.126,.446,.463),leaf);
		light += vec3(.0,.14,.19)*(.42+crest)*leaf;
		gloss = .51;
	} else if (hide == 8) {
		jade = vec3(.68,.416,.127);
		light += vec3(2.45,1.36,.46)*(.47+.85*crest);
	} else if (hide == 9) {
		jade = mix(vec3(.373,.176,.062),vec3(.93,.78,.46),leaf);
		light += vec3(.47,.27,.131)*(.24+.35*crest);
	} else if (hide == 4) {
		float facet = smoothstep(.43,.81,COLOR.g*.74+COLOR.r*.71);
		jade = mix(jade,pale,facet*.77);
		light += vec3(.016,.265,.37)*crest*(.045+.83*facet);
	} else {
		jade = mix(jade,vec3(.297,.542,.598),leaf*.61);
	}
	float wet = (.21+.57*crest)*rim*rim;
	light += vec3(.143,.604,.802)*wet;
	light += vec3(.094,.62,.67)*(1.-smoothstep(.0,.052,soak))*smoothstep(.0,.13,ebb);
	ALBEDO = jade*(.83+.31*n);
	METALLIC = hide == 9 ? .42 : .19;
	ROUGHNESS = gloss+.145*n;
	SPECULAR = .51;
	EMISSION = light;
}
