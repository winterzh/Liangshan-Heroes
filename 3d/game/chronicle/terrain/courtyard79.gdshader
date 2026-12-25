shader_type spatial;
#include "res://shaders/daylight.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/near_lens80.gdshaderinc"

uniform sampler2D sight : filter_linear, repeat_disable;
uniform sampler2D grade : filter_nearest, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 extent=vec2(120.);
uniform float air_time;
uniform float wind;
uniform float rain;
varying vec3 wp;
varying vec3 local_pos;
varying flat int kind;

// Same diagonal as Landform.sample. Use a relative offset, not an absolute
// world height, so the whole garden moves with its owner's destruction.
float bed_height(vec2 p){
	ivec2 last=textureSize(grade,0)-ivec2(2);
	ivec2 ij=clamp(ivec2(floor(p)),ivec2(0),last);
	vec2 f=clamp(p-vec2(ij),vec2(0.),vec2(1.));
	float b=texelFetch(grade,ij+ivec2(1,0),0).r;
	float c=texelFetch(grade,ij+ivec2(0,1),0).r;
	if(f.x+f.y<=1.){
		float a=texelFetch(grade,ij,0).r;
		return a*(1.-f.x-f.y)+b*f.x+c*f.y;
	}
	float d=texelFetch(grade,ij+ivec2(1,1),0).r;
	return b*(1.-f.y)+c*(1.-f.x)+d*(f.x+f.y-1.);
}

void vertex(){
	viewer80=lens_view80(INV_VIEW_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz,PROJECTION_MATRIX[3].w<.5);
	kind=int(floor(UV.x));
	local_pos=VERTEX;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Fallen leaves (1) hug the terrain. Stems (2) flex a little at the
	// tips, never at the roots. All movement follows paused battle time.
	if(kind<=2){
		vec3 offset=vec3(0.,bed_height(wp.xz)-bed_height(MODEL_MATRIX[3].xz),0.);
		if(kind==2){
			float t=air_time*(1.47+.24*wind);
			float phase=dot(wp.xz,vec2(-1.81,-.93));
			float ripple=.63*sin(phase+t)+.24*sin(2.71*phase+2.013*t)+.32*sin(.63*phase+.588*t);
			float flex=smoothstep(.0,.57,VERTEX.y);
			float bend=flex*(.062*wind+ripple*(.019+.046*wind));
			offset+=vec3(.946*bend,-.132*abs(bend),.318*bend);
		}
		// Uniform scale on Hall and its banner poles.
		VERTEX+=transpose(mat3(MODEL_MATRIX))*offset/max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
		wp+=offset;
	}
}

#define SUN_TRANSMISSION
#include "res://shaders/sunlight79.gdshaderinc"

void fragment(){
	if(lens_cut80(viewer80,SCREEN_UV,-VERTEX.z,FRAGCOORD.xy)){discard;}
	float known=texture(sight,wp.xz/extent).r;
	vec3 c=COLOR.rgb;
	float gloss=.21;
	float rough=.815;
	vec3 through=vec3(0.);
	vec2 plane=local_pos.xz+vec2(.221,.873)*local_pos.y;
	vec3 pores=texture(grain,plane*3.87).rgb-.5;
	if(kind<=2){
		float live=kind==2?1.:0.;
		float crown=smoothstep(.036,.262,local_pos.y);
		float vitality=live*(.37+.63*crown);
		c*=(1.+.24*pores.r-.187*rain)*mix(vec3(1.),vec3(.87,.99,1.03),vitality);
		// Fitted UVs run from petiole to tip. The finest ribs ease out
		// before they alias, leaving the geometric fold at battlefield scale.
		float span=abs(fract(UV.x)-.5);
		float midrib=1.-smoothstep(.011,.055+fwidth(span),span);
		float veins=sin((UV.y+span*.491)*39.2);
		float near_detail=1.-smoothstep(.03,.199,fwidth(UV.y)+fwidth(span));
		c*=1.+near_detail*(.19*midrib+.033*veins);
		through=vec3(.178,.238,.132)*vitality;
		rough-=.137*live+.153*rain;
		gloss+=.118*rain;
	}else if(kind==3){
		// Iron-rich glaze. Wavering throw lines follow the actual pot, never
		// camera space. Keep them below the pixel frequency of a tactical view.
		float mm=local_pos.y+.0017*pores.b;
		float fade=1.-smoothstep(.002,.011,fwidth(mm));
		float throw_line=sin(mm*651.+pores.g)*fade;
		vec3 fines=texture(grain,plane*16.37).rgb-.5;
		float patina=pores.g*.3+fines.r*.267;
		c*=1.+patina+.047*throw_line;
		float slip=smoothstep(.146,.185,local_pos.y);
		rough=clamp(mix(.81,.347,slip)+.134*pores.r+.071*fines.g-.099*rain,.209,.912);
		gloss=mix(.194,.423,slip);
		vec3 roughness_offset=vec3(fines.x,.26*throw_line+pores.b,fines.y);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(roughness_offset*.064));
	}else{
		// Still water bounded by the real ceramic rim. The sheltered surface
		// picks up the sky and rain without another reflection viewport.
		vec2 q=local_pos.xz-vec2(-3.23,3.395);
		float t=air_time*1.94;
		float ripple=sin(17.*q.x+9.*q.y+t)*(.009+.028*wind);
		vec2 slope=vec2(1.,.431)*ripple;
		vec2 ray=q-vec2(.101,-.083);
		slope+=ray*sin(length(ray)*112.-t*4.3)*.125*rain;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
		rough=.154+.077*rain;
		gloss=.362;
	}
	ALBEDO=c*known*surface_daylight(wp);
	BACKLIGHT=through;
	ROUGHNESS=rough;
	SPECULAR=gloss*known;
	RECEIVE_SUN(wp);
}
