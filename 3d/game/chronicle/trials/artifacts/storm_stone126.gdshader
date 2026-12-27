shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 vein;
varying flat vec3 breakage;
void vertex() {
	vein = VERTEX;
	breakage = vec3(floor(UV.x),INSTANCE_CUSTOM.xy);
}

void fragment() {
	vec2 seam = vein.xz + vec2(.47,.83)*vein.y;
	vec4 wear = texture(grain,seam*.29);
	float grit = clamp(.16+wear.a*.89,.0,1.);
	float speckle = texture(grain,seam*.72).b;
	float band = sin((vein.y+.21*vein.x-.12*vein.z+grit*.17)*31.);
	float edge = breakage.x == .0 ? .68 : (breakage.x == 1. ? .115 : .008);
	float crack = (.38+.62*smoothstep(.34,.64,grit)) * smoothstep(-.33,.32,vein.y);
	float lift = breakage.y;
	float fresh = breakage.z;
	ALBEDO = COLOR.rgb*(.17+grit*.84+speckle*.38+.109*band)*(.61+.38*lift);
	NORMAL = normalize(NORMAL+vec3(wear.rg-.5,.13*(speckle-.5))*1.9);
	ROUGHNESS = .88+.11*grit;
	SPECULAR = .17;
	EMISSION = vec3(.692,.179,.048)*edge*crack*fresh;
}
