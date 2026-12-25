shader_type canvas_item;
render_mode unshaded;

// Relief and shadow from the actual field, clipped to the chart boundary.
// No time, camera or scrolling UV. The paper belongs to the terrain.
uniform sampler2D relief90 : filter_linear, repeat_disable;
uniform sampler2D paper90 : filter_linear_mipmap, repeat_enable;
uniform vec2 span90=vec2(121.,77.);

void fragment(){
	vec2 source=UV;
	vec2 st=(source*(span90-1.)+.5)/span90;
	vec2 step_m=1./span90;
	vec2 pixel=vec2(length(dFdx(st)),length(dFdy(st)));
	vec2 radius=max(step_m*1.07,pixel*.73);
	vec4 field=texture(relief90,st);
	vec4 nw=texture(relief90,st-radius);
	vec4 se=texture(relief90,st+radius);
	vec4 fibre=texture(paper90,source*span90*.018);
	vec4 linen=texture(paper90,source*span90*.049+vec2(.47,.323));
	// Do not slide a bridge, narrow ford, or road. Only mottle the pigment.
	vec3 c=texture(TEXTURE,source).rgb;
	float height=field.r*25.-3.;
	float fall=(se.r-nw.r)*25.;
	float bank=(field.g-.5)*12.;
	float cover=field.b;
	float road=(field.a-.5)*12.;
	float shine=.237*fall+.67*(se.b-nw.b);
	float lit=clamp(shine,-.372,.285);
	float skirt=1.-smoothstep(.08,1.37,abs(bank));
	float path=1.-smoothstep(-.53,.65,road);
	float inland=smoothstep(-.26,.59,bank);
	float canopy=smoothstep(.019,.416,cover);
	float natural=(fibre.r-.5)*.232+(linen.b-.5)*.111;
	float marks=.921+natural+lit+min(max(height,.0)*.012,.081);
	float rings=abs(fract(height*.377)-.5);
	float cut=(1.-smoothstep(.038,.132,rings))*smoothstep(1.47,3.18,height);
	marks-=cut*.098;
	vec3 land=c*marks;
	land=mix(land,vec3(.167,.263,.191)*(1.+natural+lit),canopy*.773);
	land=mix(land,vec3(.652,.526,.349)*(1.+natural*.48+lit*.42),path*.44);
	land+=vec3(.094,.066,.028)*(1.-smoothstep(.018,.76,abs(road)))*.71;
	land+=vec3(.11,.084,.049)*skirt;
	vec3 water=mix(vec3(.104,.191,.229),vec3(.179,.344,.379),smoothstep(-5.76,.0,bank));
	water+=vec3(.128,.152,.139)*skirt+vec3(natural*.283);
	vec3 paint=mix(water,land,inland);
	vec2 sides=min(source,1.-source);
	float edge=min(sides.x,sides.y);
	paint*=.81+.19*smoothstep(.0,.047,edge);
	COLOR=vec4(paint,1.);
}
