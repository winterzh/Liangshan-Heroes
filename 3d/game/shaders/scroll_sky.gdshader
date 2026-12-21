shader_type sky;

// Shared by the battlefield, its planar reflection and the portrait studio.
// The studio has no field projection and keeps the default centre.
uniform float night=0.;
uniform float mountain_air=0.;
uniform float storm=0.;
uniform float drift=0.;
uniform vec3 solar=vec3(-.65,.08,-.76);
uniform vec3 cloud_eye=vec3(0.);

#include "res://shaders/strata.gdshaderinc"

// One extra lookup about six metres up the low cloud along the sunlight.
// Average the two fine octaves away for a soft penumbra. The base sample
// still carries all five octaves and exactly matches the ground projector.
float shoulder_density(vec2 p) {
	float total=.0;
	float weight=.52;
	for (int i=0;i<3;i++) {
		total+=weight*cloud_noise(p);
		p=cloud_octave(p);
		weight*=.495;
	}
	return total+weight*.7475;
}

vec3 daylight_sky(vec3 ray,vec3 sun,float dark,float wet,bool radiance) {
	float h=max(.0,ray.y);
	float high=smoothstep(.02,.61,h);
	float bank=smoothstep(.008,.157,h);
	float evening=smoothstep(.071,.319,night)*(1.-smoothstep(.43,.72,night));
	float low_sun=1.-smoothstep(.32,.70,sun.y);
	float clear=mountain_air*(1.-wet);
	vec3 delta=ray-sun;
	float axis=dot(delta,delta);
	float lobe=1./(1.+10.1*axis);
	float haze=1./(1.+51.*axis);

	// Intersect the ray with the same y=0 plane as the light receiver.
	// Keep high tactical cameras below the low deck by sliding the eye
	// along the sun ray. Its intercept (and thus the shadow) stays exact.
	float above=max(0.,cloud_eye.y-32.);
	float shift=above*above/(13.+above);
	vec2 slope=ray.xz/max(.26,h);
	vec2 intercept=cloud_eye.xz-slope*cloud_eye.y;
	intercept+=(slope-sun.xz/max(.26,sun.y))*shift;
	vec3 layers=cloud_layers(ray,intercept,drift,wet);
	float cover=cloud_cover_at(layers,h);
	float high_veil=smoothstep(.44,.69,layers.x)*smoothstep(.07,.31,h);
	vec2 base=low_deck(ray,intercept,vec2(1.,.23)*drift,layers.x);
	vec2 towards=sun.xz*(.164*h/((.195+h)*max(.26,sun.y)));
	float shoulder=shoulder_density(base+towards);
	float blocked=smoothstep(.401,.712,shoulder+.13*(layers.x-.5)+.18*wet);
	float exposure=smoothstep(-.079,.14,layers.y-shoulder);
	float column=layers.z*bank;
	// Dense low cloud conceals the light source. The fine high veil spills
	// light into a much wider halo before it reaches the nearer deck.
	float through=(1.-smoothstep(.14,.94,cover))*(1.-.52*high_veil)*(1.-wet);
	float edge=4.*layers.z*(1.-layers.z)*(.22+.78*exposure)*(1.-.65*blocked);

	// Cool overhead, warm grey close to the horizon. A low sun warms the
	// belt facing it rather than tinting the entire opposite half of the sky.
	vec3 horizon=mix(vec3(.805,.871,.886),vec3(.606,.783,.918),clear);
	vec3 zenith=mix(vec3(.092,.232,.405),vec3(.085,.158,.246),evening);
	horizon=mix(horizon,vec3(1.065,.762,.544),evening*(.58+.42*lobe));
	vec3 air=mix(horizon,zenith,smoothstep(-.006,.42-.151*clear,h));
	vec3 sun_tint=mix(vec3(1.57,1.39,1.104),vec3(2.143,1.033,.479),evening);
	air+=sun_tint*((.502+.146*low_sun)*lobe+.926*haze);
	vec3 cirrus=mix(vec3(1.203,1.213,1.19),vec3(1.371,.926,.611),evening);
	air=mix(air,cirrus+sun_tint*(.297*lobe+.76*haze),high_veil*.272);

	// The underside is lit by pale blue skylight, with a warmer, softer
	// transition into the sunlit shoulder. Thin edges scatter toward the eye.
	vec3 underside=mix(vec3(.338,.453,.571),vec3(.305,.291,.304),evening);
	underside*=1.-.202*clear;
	float lit=(1.-.755*blocked)*(.582+.418*exposure)*(1.-.33*layers.z);
	vec3 silver=mix(vec3(1.227,1.172,1.007),vec3(1.52,.862,.474),evening);
	vec3 cumulus=underside+silver*(lit+.226*edge);
	cumulus+=sun_tint*((.11+.407*lit)*lobe+edge*(.39*lobe+1.41*haze));
	cumulus=mix(cumulus,horizon,.177*(1.-high));
	vec3 day=mix(air,cumulus,.964*column);

	// The broad scatter remains visible beside rainclouds. The emissive
	// centre itself is filtered over a larger solid angle in the 64 px
	// irradiance cube, so tiny solar motion cannot flash a whole reflection.
	vec3 slate=mix(vec3(.26,.339,.379),vec3(.043,.077,.112),high);
	slate*=1.1-.458*column-.13*blocked*bank+.367*(layers.x-.5);
	slate+=vec3(.17,.188,.201)*lobe*(1.-.86*column);
	day=mix(day,slate,wet);
	float disc=radiance?.085*exp(-2028.*axis):1.-smoothstep(.000021,.000047,axis);
	day+=sun_tint*through*(.469/(1.+433.*axis)+1.202/(1.+3670.*axis)+disc*6.36);

	// The moon uses the direction of the same single shadow-casting light.
	vec3 dusk=mix(vec3(.055,.106,.145),vec3(.005,.014,.033),smoothstep(.02,.53,h));
	dusk+=vec3(.017,.027,.043)*bank*(layers.x+layers.z*.74+lit*.45-.80);
	dusk*=1.-.461*wet;
	dusk+=vec3(.392,.528,.684)*through*(.251/(1.+69.*axis)+.315/(1.+1260.*axis)+1.84*disc);
	return mix(day,dusk,dark);
}

void sky() {
	vec3 ray=normalize(EYEDIR);
	vec3 sun=normalize(solar);
	float dark=smoothstep(.025,.92,night);
	float wet=smoothstep(.07,1.,storm);
	// Ground bounce for the lower hemisphere of the radiance map.
	vec3 floor_hue=mix(vec3(.253,.191,.126),vec3(.123,.169,.167),.36+.44*wet);
	floor_hue*=.81+.23*max(0.,dot(ray.xz,-sun.xz));
	vec3 ground=mix(floor_hue*(1.-.53*wet),vec3(.012,.023,.036),dark);
	vec3 result=ground;
	if(ray.y>-.28){
		vec3 dome=daylight_sky(ray,sun,dark,wet,AT_CUBEMAP_PASS);
		result=mix(dome,ground,smoothstep(.012,.28,-ray.y));
	}
	COLOR=max(vec3(.0),result);
}
