shader_type spatial;
// shape77_gaze and eyes81 mark dense eyes at U=2..3. Only the two
// coarse grids get U=4..5. Preserve all other dark jade and fittings.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
#include "res://shaders/prelight.gdshaderinc"

uniform float cloak_dusk=0.;
// Per fitted actor, never a shared material override. At the iris the
// markings travel on the curved surface. The corner and lid seams stay put.
instance uniform float glance81_mm : instance_index(8) = 0.;

void vertex() {
	float u = UV.x - (UV.x > 3.9 ? 4. : 2.);
	if (u > .06 && u < .94 && abs(glance81_mm) > .001) {
		// The two U charts run in opposite directions. Include handedness
		// so the eyes always read the same side of the scene together.
		float side = sign(dot(cross(NORMAL,TANGENT),BINORMAL));
		float x = smoothstep(.06,.325,min(u,1.-u));
		float y = smoothstep(.012,.215,min(UV.y,1.-UV.y));
		float distance_mm = clamp(glance81_mm,-1.14,1.14) * x * y;
		vec3 along = TANGENT * (side*distance_mm);
		// Arc and outward normal of an 8.82 mm radius cornea. Keep the
		// vertical bend, do not offset the rest of the head or the lids.
		VERTEX += .001 * (along - NORMAL * (distance_mm*distance_mm*.05669));
		NORMAL = normalize(NORMAL + along*.11338);
	}
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 colour = COLOR.rgb;
	ROUGHNESS = .485;
	SPECULAR = .137;
	bool coarse = UV.x > 3.9 && UV.x < 5.1;
	if (coarse || (UV.x > 1.9 && UV.x < 3.1)) {
		vec2 lid = UV - vec2(coarse ? 4. : 2.,0.);
		vec3 bounce = prelight_transfer(UV2,COLOR.a);
		float sky = dot(bounce,vec3(.233,.686,.081));

		// The eye aperture is roughly 30 by 8 mm. U goes from the medial
		// corner to the temple in BOTH eyes. The artist's vertex colours
		// already hold pupil, amber fibres, limbus and a darker upper lid.
		vec2 mm = (lid - vec2(.486,.481)) * vec2(30.56,-8.1);
		mm.y += .091 * mm.x;
		float footprint = max(.001, max(fwidth(mm.x),fwidth(mm.y)));
		float distant = smoothstep(.58,3.64,footprint);
		float radius = length(mm);
		float feather = .335 + .46 * footprint;
		float cornea = 1. - smoothstep(5.89-feather,5.89+feather,radius);
		float ring = 1. - smoothstep(.18,.96+feather,abs(radius-5.58));
		float duct = 1. - smoothstep(.041,.246,lid.x);
		float canthus = 1. - smoothstep(.024,.268,min(lid.x,1.-lid.x));
		float top = 1. - smoothstep(.021,.472,lid.y);
		float base = smoothstep(.739,.998,lid.y);
		// Refine only the resolved part of the vertex iris. The thin
		// outer edge is integrated in mm to soften the grid silhouette.
		float iris = smoothstep(1.94,2.87,radius)*cornea;
		// A 14 or 17 column eye has as few as two interpolants across
		// the pupil. Resolve its coverage here and retain the original
		// sclera, eye corners, pigmentation and the new corneal normals.
		if (coarse) {
			float pupil = smoothstep(2.37-feather,2.37+feather,radius);
			float amber = pupil*(1.-smoothstep(4.06,5.54,radius));
			amber *= .833+clamp(COLOR.r*3.7,.0,.219)+.263*smoothstep(.37,.892,lid.y);
			vec3 core = vec3(.0058,.0042,.004)+vec3(.046,.021,.0072)*amber;
			vec3 white = vec3(.194,.163,.148)*(1.-.326*top-.177*base);
			colour = mix(colour,mix(white,core*(1.-.397*top),cornea),
					1.-smoothstep(6.51,8.61,radius));
		}
		if (radius < 7.25 && footprint < 1.22) {
			float resolved = 1.-smoothstep(.26,1.22,footprint);
			if (!coarse) {
				float pigment = smoothstep(4.68,5.49,radius)*(1.-smoothstep(6.34,7.25,radius));
				vec3 margin = mix(vec3(.0068,.0053,.0046),vec3(.192,.157,.138),1.-cornea);
				colour = mix(colour,margin*(1.-.299*top-.165*base),.754*resolved*pigment);
			}
			if (radius > 1.94 && radius < 5.56) {
				// Fade each set of striae at its own projected angular pitch.
				float pitch = footprint/radius;
				float theta = atan(mm.y,mm.x);
				float radial = sin(17.*theta-.548*radius)*(1.-smoothstep(.063,.179,pitch));
				radial += .659*sin(31.*theta+.712*radius)*(1.-smoothstep(.032,.1,pitch));
				float fibres = resolved*iris*(1.-smoothstep(4.28,5.56,radius));
				colour *= 1.+(.153*radial+.098)*fibres;
			}
		}
		float lower = iris*smoothstep(.43,.93,lid.y)*(1.-ring);
		colour *= mix(vec3(1.),transferred_chroma(bounce),.196);
		colour *= mix(vec3(.718,.696,.669),vec3(.852,.834,.807),cornea);
		colour *= vec3(1.) - vec3(.11,.213,.255)*canthus - .261*top - .062*base;
		colour *= 1. - .233*ring*(1.-distant);
		colour += vec3(.0082,.0041,.0013)*lower*sky;

		// The lower meniscus is broadest at the tear duct. It picks up
		// the key only where the moving lid leaves the eye surface visible.
		float film = 1. - smoothstep(.047,.469+.33*footprint+.187*duct,abs(8.1*lid.y-7.71));
		film *= (1.-.62*canthus+.213*duct) * (1.-distant);
		float wet = (.421+.579*cornea)*(1.-.664*top-.22*canthus);
		float facing = clamp(dot(VIEW,NORMAL),0.,1.);
		float fresnel = (1.-facing)*(1.-facing);
		SPECULAR = (.036+.139*wet+.045*film)*(1.-.459*distant);
		ROUGHNESS = clamp(.509-.287*wet-.072*film+.242*distant,.205,.716);

		// A filtered bright opening and softer sky reflection travel with
		// the true corneal normals. Normalize their energy as pixels grow.
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 delta = ray-vec3(-.376,.314,.872);
		vec3 dd = fwidth(ray);
		float area = .113*dot(dd,dd);
		float cone = .0096+area;
		float sheen = exp(-dot(delta,delta)/cone)*.0096/cone;
		float vault = smoothstep(.036,.571,ray.y+.104*ray.x)*(1.-.617*top);
		float room = (.411+.589*sky)*(1.-.719*cloak_dusk)*(1.-.781*distant);
		colour += room * (vec3(.814,.772,.697)*sheen*wet
				+ vec3(.013,.019,.026)*vault*(wet+.409*fresnel)
				+ vec3(.039,.036,.029)*film*(.321+.679*wet));
		AO = (.56+.44*sky)*(1.-.17*top-.117*canthus);
		AO_LIGHT_AFFECT = .108;
	}
	ALBEDO = colour*projected_daylight((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
