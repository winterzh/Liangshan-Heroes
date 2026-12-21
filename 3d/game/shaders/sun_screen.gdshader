shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/strata.gdshaderinc"
uniform vec3 sky_direction=vec3(0.,1.,0.);
uniform vec2 field_metres=vec2(180.);
uniform vec4 climate=vec4(0.);
void fragment(){
	vec3 ray=normalize(sky_direction);
	vec2 intercept=(UV-.5)*field_metres;
	vec3 layers=cloud_layers(ray,intercept,climate.x,smoothstep(.07,1.,climate.y));
	float cover=cloud_cover_at(layers,ray.y);
	// Thick rain, lightning and dusk already alter the whole scene.
	float power=(1.-.78*climate.y)*(1.-.9*climate.z)*(1.-.77*climate.w);
	float shadow=cover*power;
	// R is the legacy cloud mask. G is direct transmittance in linear
	// light. The skylight lobe and artificial lights bypass this filter.
	float depth=cover*(.68+cover*1.35);
	float beam=mix(1.,exp(-depth),power);
	COLOR=vec4(shadow,beam,cover,1.);
}
