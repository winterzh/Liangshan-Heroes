// 7.2 metres per repeat. The channels describe rolled pebbles and broken
// stalks in the soil, never a camera-facing overlay. One sample also supplies
// the height used by standing rainwater, occlusion and the local normal.
uniform sampler2D track_bed81 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool track_ready81=false;

vec2 pressed81(vec2 coord,vec2 dx,vec2 dy,float strength,float worn,vec2 drift,
		vec2 grit,float clay_height,inout vec2 relief,inout vec3 pigment){
	const mat2 rot=mat2(vec2(.92387953,-.38268343),vec2(.38268343,.92387953));
	const float scale81=1./(.244*7.2);
	vec4 chip=textureGrad(track_bed81,rot*(coord*scale81),rot*(dx*scale81),rot*(dy*scale81));
	vec2 features=smoothstep(vec2(.046,.039),vec2(.335,.308),vec2(.502-chip.a,chip.a-.502));
	float rock=features.x, reed=features.y;
	// Muted green-gold fibres on the verge, cooler flint in compacted soil.
	// Vary exposure rather than filling a clearing with evenly spaced dots.
	float cap=clamp(.73+.54*drift.x+.44*grit.y+.29*clay_height,.25,1.);
	float earth=strength*cap*mix(.48,1.,worn);
	float fibre=reed*strength*mix(1.,.58,worn);
	float mineral=rock*earth;
	float w=max(earth,fibre);
	float h=(chip.b-.49)*w;
	vec3 pebble=mix(vec3(.103,.099,.084),vec3(.219,.194,.157),clamp(.43+.83*grit.x-.224*drift.y,.0,1.));
	pigment=mix(pigment,pebble,.85*mineral);
	pigment=mix(pigment,vec3(.247,.176,.073)*(1.+.676*grit.x),.83*fibre);
	pigment*=1.+h*(.746+.287*rock);
	relief+=transpose(rot)*(chip.rg-.5)*w*(.57+.384*rock+.312*reed);
	return vec2(h*.427,.051*fibre-.135*mineral);
}
