shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://chronicle/effects/cinders.gdshaderinc"

// Object-space fractures stay registered across the cuts of a single prism.
// The difference between the two nearest grain distances gives a connected
// crack with Y junctions. No refraction buffer, screen copy or volume march.
varying vec3 crystal;
varying flat vec2 state;
uniform vec4 standing[16];
uniform int standing_count = 0;
varying float clearance;

void vertex() {
	crystal=VERTEX;
	state=INSTANCE_CUSTOM.xy;
	clearance=0.;
	// Only the frontmost parts of a wall overlap the projected body. Work at
	// the depth of each visible soldier so zoom never changes the world width.
	// Airborne chips keep their original opacity. No scene depth copy.
	if(COLOR.a>.5 && standing_count>0) {
		vec3 ice=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		for(int i=0;i<standing_count;i++) {
			vec4 foot=standing[i];
			float gap=ice.z-foot.z;
			if(gap<=-.1 || gap>=5.) continue;
			vec2 relative=ice.xy*(-foot.z/max(.1,-ice.z))-foot.xy;
			relative.y-=clamp(relative.y,0.,foot.w);
			float cover=1.-smoothstep(.21,1.22,dot(relative,relative));
			cover*=smoothstep(-.1,.48,gap)*(1.-smoothstep(3.9,5.,gap));
			clearance=max(clearance,cover);
		}
	}
}

float cleavage(vec2 uv) {
	vec2 cell=floor(uv);
	vec2 p=fract(uv);
	vec2 pair=vec2(8.);
	for(int j=-1;j<=1;j++) {
		for(int i=-1;i<=1;i++) {
			vec2 neighbor=vec2(float(i),float(j));
			vec3 k=fract((cell+neighbor).xyx*vec3(.13513,.11931,.13339));
			k+=dot(k,k.zxy+19.71);
			vec2 site=fract((k.xx+k.yz)*k.zy);
			vec2 ray=neighbor-p+.09+.82*site;
			float d=dot(ray,ray);
			pair=vec2(min(pair.x,d),min(pair.y,max(pair.x,d)));
		}
	}
	return pair.y-pair.x;
}

void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 world_normal=mat3(INV_VIEW_MATRIX)*n;
	vec3 sky=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float grazing=1.-clamp(dot(n,VIEW),0.,1.);
	float edge=grazing*grazing;
	float high=smoothstep(.04,1.,crystal.y);
	vec2 uv=UV*vec2(5.33,2.81)+vec2(.18*crystal.z,.16*crystal.x);
	uv+=state.x*vec2(.87,1.76);
	float cloud=coal(uv*2.74);
	float grit=coal(uv*14.4+.74*cloud);
	float pore=coal(uv*38.6);
	float seam=cleavage(uv*vec2(2.13,1.53)+vec2(.22*cloud,.084*grit));
	float aa=min(.117,fwidth(seam)*.61);
	float mineral=(1.-smoothstep(.001,.035+aa,seam))*(.29+.71*cloud);
	float width=length(fwidth(uv));
	mineral*=1.-smoothstep(.086,.26,width);
	// Branching microfractures end within the clearer planes. The thin blue
	// shadow beside a fissure keeps the white part legible in direct light.
	float hair=1.-smoothstep(.007,.051+min(.05,width),abs(grit-.48));
	hair*=smoothstep(.46,.81,cloud)*(1.-smoothstep(.019,.101,width));
	float fracture=clamp(mineral+.73*hair,.0,1.);
	float inclusion=(1.-smoothstep(.07,.22,seam))*(1.-mineral);
	float cap=smoothstep(.75,1.01,crystal.y+.144*(cloud-.5)+.14*(grit-.5));
	float powder=smoothstep(.53,.91,pore+.18*(grit-.5));
	float frost=clamp((.08+.47*cap+.31*max(.0,world_normal.y))*powder+.29*cap,.0,.86);
	vec3 deep=vec3(.008,.066,.103);
	vec3 clear=vec3(.034,.294,.323)+COLOR.rgb*.058;
	vec3 body=mix(deep,clear,.12+.59*high+.23*cloud);
	body*=.81+.23*world_normal.x+.21*grit+.14*high;
	body*=1.-.33*inclusion;
	vec3 white=vec3(.537,.785,.859);
	vec3 scattering=mix(body,white,.57*frost+.15*edge);
	ALBEDO=mix(scattering,white,.61*fracture);
	float glint=smoothstep(.26,.93,sky.y)*(.14+.43*edge);
	EMISSION=body*(.23+.17*state.y)+vec3(.14,.32,.39)*glint+
		white*(.16*fracture+.06*frost+.14*state.y*(fracture+.76*edge));
	ROUGHNESS=.239+.28*frost+.102*fracture+.086*grit;
	SPECULAR=.289;
	float shell=clamp(.55+.13*(1.-high)+.14*edge+.21*frost+.25*fracture+.088*cloud,.49,.94);
	// Keep the thin contact rim and fractures readable even through several facets.
	float toe=1.-smoothstep(.012,.106,crystal.y);
	ALPHA=shell*mix(1.,.095+.08*fracture+.17*toe,smoothstep(.035,.76,clearance));
}
