shader_type particles;
render_mode disable_velocity, disable_force, keep_data;

#include "res://chronicle/effects/ground.gdshaderinc"
#include "res://chronicle/effects/arts/twin_hearth78.gdshaderinc"
uniform float age=0.;
uniform int mode=0;
uniform vec3 origin;
uniform float extent=4.2;
uniform float salt=0.;
uniform float fade=1.;
uniform float fire_wind=.12;
uniform bool starfall=false;
// Zero preserves the original camp fire. Other fuels share the same depth
// pass, instance cap, lifetime and wind. Coordinates are local to each patch.
uniform int fuel=0;
uniform vec2 fuel_axis=vec2(1.,0.);

float seed(float x){
	return fract(sin(x*723.172+salt)*7251.267);
}
void process(){
	float id=float(INDEX);
	float role=seed(id+.39);
	float s=seed(id+.66);
	float tick=age*(mode==1?1.34+s*.64:(mode==0?.4+.49*s:.91+.91*s))+seed(id+.23);
	float t=fract(tick);
	float shift=(mode==1 || mode==2)?floor(tick)*13.:.0;
	float a=6.283185*seed(id+shift+.72);
	float dist=sqrt(seed(id+shift+.41));
	vec2 point=vec2(sin(a),cos(a))*dist*extent;
	if(mode==2){
		// Clumps keep their ground attachment throughout the burn. Short
		// tongues, flying cinders and soot share a clump's patch of fuel.
		float hub=floor(id*.25);
		float turn=hub*2.399963+salt+seed(hub+163.71)*.43;
		float ring=sqrt(fract(.41421356*hub+seed(7.51)));
		float offset=seed(id+91.3)*6.283185;
		vec2 site=vec2(cos(turn),sin(turn))*ring*extent*.89;
		float spread=min(.82,extent*.25)*(.27+.73*seed(id+1.67));
		if(hub<.5){
			site=vec2(.0);
			spread*=.61;
		}
		if(fuel>0){
			vec2 p=vec2(.0);
			float path=fract(hub*.61803399+.19);
			if(fuel==1){
				float lane=mod(hub,7.);
				float angle=(lane-3.)*.53;
				float reach=(.73+.2*sin(lane*2.67))*(.21+.79*path);
				p=vec2(cos(angle),sin(angle))*reach;
				spread*=.77;
			}else if(fuel==2){
				float lane=mod(hub,5.);
				float angle=lane*TAU*.2+.31*cos(3.72*lane);
				vec2 knee=vec2(cos(angle),sin(angle))*(.41+.16*sin(lane*2.17));
				float branch=angle+.48*cos(lane*2.);
				vec2 tip=vec2(cos(branch),sin(branch))*(.79+.15*sin(lane*4.54));
				p=path<.5?knee*path*2.:mix(knee,tip,path*2.-1.);
				spread*=.68;
			}else if(fuel==3){
				float fold=mod(hub,7.)*TAU/7.;
				p=vec2(cos(fold),sin(fold))*(.27+.52*path);
			}else if(fuel==4){
				p=vec2(cos(turn),sin(turn))*(.27+.23*ring);
				spread*=1.29;
			}else if(fuel==5){
				p=(vec2(mod(hub,3.),mod(floor(hub/3.),3.))-1.)*.47;
				if(hub>8.){p.x=.79*(2.*path-1.);}
				spread*=.69;
			}else if(fuel==6){
				p.x=path*1.6-.8;
				float along=dot(origin.xz,fuel_axis)+p.x*extent;
				vec2 spine=snake_tracks(along);
				p.y=mod(hub,2.)>.5?spine.x:spine.y;
				spread*=.69;
			}else{
				float foot=mod(hub,2.)*2.-1.;
				p=vec2(.239*foot,.48*(path-.5)-.18*foot);
			}
			site=mat2(fuel_axis,vec2(-fuel_axis.y,fuel_axis.x))*p*extent;
			if(fuel==7 && role>.29){role=.72;}
		}
		if(starfall){
			// Each impact splits the earth into fans of burning debris.
			// Keep the fuel anchored in ground space when changing camera.
			float split=floor(hub*.375);
			float az=split*2.39996+salt+.46*seed(split+5.2);
			vec2 ray=vec2(cos(az),sin(az));
			float radius=pow(seed(hub+21.2),.72);
			if(hub<.5)radius=.0;
			vec2 fan=ray*radius+vec2(-ray.y,ray.x)*(.15*sin(7.2*radius+az));
			site=mix(site,fan*extent*.91,.17+.31*seed(hub+8.9));
			site+=ray*.05*extent;
			spread*=.82+.36*seed(hub+.5);
		}
		point=site+vec2(cos(offset),sin(offset))*spread;
		point*=min(1.,extent/max(.001,length(point)));
	}
	float y=max(.023,ground(point+origin.xz))-origin.y;
	vec3 scale=vec3(1.);
	vec3 off=vec3(point.x,y,point.y);
	float wind=.0;
	float ink=0.;
	float power=fade;
	if(mode==1){
		if(t<.917){
			float h=(.917-t)*(8.4+2.6*s);
			scale=vec3(.019+s*.021,.84+.93*s,.022+s*.015);
			off+=vec3(-.174*h,h+.24,.099*h);
			wind=-.174;
			power*=.69*smoothstep(0.,.17,t);
			ink=1.;
		}else{
			float splash=(t-.917)*12.;
			scale=vec3(.21+.38*splash,.055,.21+.38*splash);
			off.y+=.126;
			power*=.76*(1.-splash);
			ink=2.;
		}
	}else if(mode==2){
		// The emitter extent is .98 times the actual ground marker radius.
		// Match its arrival time and keep airborne particles on local time.
		float since=max(.0,age-.30*.98*length(point)/max(extent,.001));
		float lit=smoothstep(.0,.06,since);
		float rush=lit*(1.-smoothstep(.067,.226,since));
		vec2 outward=point/max(.21,length(point));
		power*=lit;
		float phase=6.283185*s;
		float wave=.5*sin(age*5.26+phase)+.5*cos(age*8.13+point.y*4.19+phase);
		float draught=.126+.47*fire_wind;
		// Nearby fuel pockets share a draught, while smaller eddies travel
		// across the patch. Their bases stay pinned to the sloping ground.
		float plume=.0;
		float cooling=.0;
		if(starfall){
			float sweep=dot(point,vec2(.91,-.43));
			float across=dot(point,vec2(.43,.91));
			float trail=.88*sweep+.26*across+salt*.093;
			plume=.49+.29*sin(age*3.21-trail)+.20*cos(age*6.61+across*1.74-.67*trail);
			float pocket=seed(floor(id*.25)+31.68);
			float finish=.43+.49*pocket;
			cooling=1.-smoothstep(.29,finish,fade);
			draught+=.19*(plume-.37)+.123*sin(trail*1.31-age*6.91);
		}
		if(role<.57){
			float supply=.52+.79*seed(id+1.42);
			float size=supply*clamp(extent*.47,.27,1.13);
			float height=size*(1.04+1.04*s+.32*wave+.14*sin(age*14.+phase));
			float width=size*(1.29+.19*wave);
			wind=draught+.11*wave;
			height*=(.15+.85*lit)*(1.+.34*rush);
			width*=.41+.59*lit;
			if(fuel>0){
				float reach=length(point)/max(extent,.001);
				float flash=.5+.5*cos(TAU*(age*.79+.67*reach)+floor(id*.25)*1.326);
				if(fuel==1){height*=.35+.42*flash*flash;width*=1.09;}
				if(fuel==2){height*=.45+.49*pow(.5+.5*sin(5.72*age-5.1*reach),3.);width*=.72;}
				if(fuel==3){height*=.86+.29*flash;width*=.64;}
				if(fuel==4){height*=.71+.56*flash;width*=.94;}
				if(fuel==5){height*=.56+.45*flash;width*=.84;}
				if(fuel==6){height*=.49+.4*flash;width*=.8;}
				if(fuel==7){height*=.49;width*=.64;}
			}
			if(starfall){
				float mass=seed(floor(id*.25)+53.7);
				float pull=smoothstep(.19,.88,.57*plume+.43*mass+.17*wave);
				float pulse=smoothstep(.04,.68,since);
				height*=(.43+.89*pull+.39*rush)*(1.-.68*cooling);
				height*=1.-.22*smoothstep(1.87,3.3,height);
				width*=1.12;
				width*=mix(1.43,.89,pull)*(.91+.14*mass)*(.88+.12*pulse);
				wind=wind*.57+.21*(s-.5)+.071*wave;
				wind-=.10*point.x/max(.67,extent);
				power*=(1.-.83*cooling)*(.83+.17*pull);
			}
			scale=vec3(width,height*(.29+.71*fade),width*(.78+.32*seed(id+3.1)));
			off+=vec3(wind,1.,-wind*.56)*scale.y*.5;
			off.y-=.046;
			power*=.76+.091*wave;
			t=rush;
			ink=starfall?2.5:3.;
		}else if(role<.88){
			t=fract(max(.0,since-.054*seed(id+.23))*(1.04+.91*s));
			scale=vec3(.039,.068+s*.127,.039)*(1.-.49*t);
			float height=.24+t*(1.21+s*1.63);
			if(fuel==7){
				height=.23+t*(.66+s*1.22);
				scale*=vec3(1.61,.73,1.61);
				power*=.68+.32*cos(21.*t+phase);
			}
			if(starfall){
				height+=t*(.56*plume+1.28*rush);
				scale.y*=1.+.74*rush;
				power*=1.-.57*cooling;
			}
			float drift=height*(draught+.21*t);
			off+=vec3(drift+.21*t*wave,height,-.56*drift+.14*t*cos(phase+age*6.));
			off.xz+=outward*1.14*t*(1.-smoothstep(.17,.54,since));
			wind=draught+.34*wave;
			if(starfall){
				float drift_x=sin(t*5.+phase+age*.62);
				off.xz+=vec2(drift_x,-drift_x)*(.22*t);
				scale.xz*=.65;
				scale.y*=1.5;
			}
			power*=sin(t*3.141593);
			ink=4.;
		}else{
			t=fract(max(.0,since-.147*seed(id+.23))*(.57+.52*s));
			float d=1.34+2.56*t;
			if(starfall){d*=.94+.47*plume;power*=1.63+.24*cooling;}
			if(fuel>0 && fuel!=4){d*=.66;power*=.62;}
			scale=vec3(d,d*.77,d*.86);
			float height=.56+2.39*t;
			float drift=height*(draught+.39*t);
			off+=vec3(drift+.148*wave,height,-.56*drift+.11*wave);
			wind=draught*.74;
			power*=.61*sin(t*3.141593);
			ink=5.;
		}
	}else{
		scale=vec3(.068,.19+s*.12,.068);
		off+=vec3(.17*sin(age*2.3+id),.16+t*(.74+s*1.49),.06*cos(id+age));
		power*=sin(3.141593*t)*.87;
		wind=.093;
		ink=0.;
	}
	TRANSFORM=mat4(vec4(scale.x,0.,0.,0.),vec4(wind*scale.y,scale.y,-wind*scale.y*.56,0.),vec4(0.,0.,scale.z,0.),vec4(off,1.));
	if(mode==2&&role<.57){
		// Follow the bank across the whole foot of each tuft, not just its
		// centre. Leave the rising axis free to bend with the air above it.
		vec2 foot=point+origin.xz;
		vec2 dx=vec2(.5,.0);
		float slope_x=max(.023,ground(foot+dx))-max(.023,ground(foot-dx));
		float slope_z=max(.023,ground(foot+dx.yx))-max(.023,ground(foot-dx.yx));
		TRANSFORM[0].y=scale.x*clamp(slope_x,-.52,.52);
		TRANSFORM[2].y=scale.z*clamp(slope_z,-.52,.52);
		vec2 burst=point/max(.21,length(point))*(.314*t*scale.y);
		if(fuel==1 || fuel==5){
			burst-=point/max(.21,length(point))*scale.y*(fuel==1?.25:.36);
		}
		float swirl=.122*sin(age*3.76+foot.y*1.41+s*6.28)+.041*cos(age*6.94+id);
		burst+=vec2(.56,1.)*(swirl*scale.y*(1.-.72*t));
		TRANSFORM[1].xz+=burst;
		TRANSFORM[3].xz+=burst*.5;
	}
	COLOR=vec4(1.,1.,1.,power);
	CUSTOM=vec4(ink,s,t,age);
}
