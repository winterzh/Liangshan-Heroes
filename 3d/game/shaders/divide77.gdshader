shader_type spatial;
render_mode cull_disabled, specular_disabled;

// All trees and ridges share the ground fog. A second, thinner veil settles
// into valleys, picking up light from the sky and the direction of the sun.
uniform vec3 origin;
uniform float span=1.;
uniform sampler2D granite : filter_linear_mipmap,repeat_enable;
uniform vec3 aerial=vec3(.32,.48,.55);
uniform vec3 solar=vec3(0.,1.,0.);
uniform vec3 moisture=vec3(0.);
varying vec3 ridge;
varying vec3 normal_world;
varying vec3 sightline;

void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ridge=(world-origin)/span;
	sightline=(world-CAMERA_POSITION_WORLD)/span;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec3 wing=normalize(normal_world);
	float horizon=length(sightline);
	float band=1.-COLOR.a;
	float night=moisture.x;
	float cloud=moisture.y;
	vec2 seam=vec2(ridge.x*.081+ridge.z*.043,ridge.y*.034+ridge.z*.022);
	vec4 rock=texture(granite,seam);
	vec4 woods=texture(granite,ridge.xz*.063+wing.xz*.11);
	vec4 drifts=texture(granite,ridge.xz*.013);
	float spur=1.-smoothstep(.47,.91,wing.y+.41*(rock.a-.49));
	vec3 foliage=mix(vec3(.028,.06,.057),vec3(.105,.148,.096),woods.a);
	vec3 shale=mix(vec3(.078,.11,.12),vec3(.239,.245,.218),rock.a);
	vec3 surface=mix(foliage,shale,spur)*COLOR.rgb;
	surface*=clamp(.903+.873*(rock.b-.51)+.535*(woods.b-.5)+.318*(drifts.a-.5),.53,1.51);
	float y=max(.0,ridge.y);
	float valley=1.-smoothstep(.0,12.5+13.*band,y+(drifts.b-.51)*7.9);
	float humid=1.+.65*cloud+.126*night;
	float canopy=smoothstep(.0,.43,band);
	float scatter=exp2(-horizon*(.0075+.012*valley+.0036*band)*humid);
	float depth=mix(1.,.704-.46*band+.29*scatter,smoothstep(.04,.68,band));
	float angle=max(.0,dot(normalize(sightline),solar));
	float glint=pow(angle,6.);
	float light=(1.-.78*night)*(1.-.7*cloud);
	vec3 tint=aerial*mix(vec3(.53,.67,.75),vec3(1.588,1.508,1.421),band);
	tint+=vec3(.245,.176,.113)*glint*light;
	tint*=1.+valley*.173+.107*moisture.z;
	float trough=valley*smoothstep(.36,.78,drifts.b+.207*(woods.b-.5));
	ALBEDO=surface*depth*mix(vec3(.769,.807,.787),vec3(1.),.493*spur+.356*band);
	tint*=mix(vec3(.757,.886,1.03),vec3(1.),.25*valley+.53*night);
	EMISSION=tint*(1.-depth)+vec3(.002,.004,.005)*canopy+tint*trough*.215;
	ROUGHNESS=.96;
}
