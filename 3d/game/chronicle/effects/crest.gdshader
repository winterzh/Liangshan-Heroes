shader_type spatial;
render_mode cull_disabled;
// 板冰沿局部 Y 生长。表层裂隙固定在物体上，深处的积冰层隔着棱面看。
varying flat vec3 hue;
varying vec3 coord;
varying flat vec4 signs;
varying vec3 interior;

void vertex(){
	hue=COLOR.rgb;
	coord=VERTEX;
	signs=INSTANCE_CUSTOM;
	interior=vec3(0.);
	if(INSTANCE_CUSTOM.x<.5){
		// 冰的折射率约 1.31。只在顶点沿折射方向取一个内部位置。
		// 实例的长宽比差异很大，分别消去三个轴的缩放。
		vec3 incoming=normalize((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD);
		vec3 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		vec3 ray=refract(incoming,dot(incoming,face)<.0?face:-face,.763);
		vec3 local_ray=vec3(dot(ray,normalize(MODEL_MATRIX[0].xyz)),
			dot(ray,normalize(MODEL_MATRIX[2].xyz)),dot(ray,normalize(MODEL_MATRIX[1].xyz)));
		interior=VERTEX.xzy*vec3(.5,.5,1.)+local_ray*vec3(.24,.24,.093);
	}
}

void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float sig=signs.x;
	if(sig<.5){
		vec3 p=coord.xzy*vec3(.5,.5,1.);
		float h=clamp(p.z,.0,1.);
		float grazing=1.-clamp(abs(dot(n,VIEW)),.0,1.);
		float rim=grazing*grazing;
		float core=1.-smoothstep(.016,.234,dot(interior.xy,interior.xy));
		float density=(.23+.77*core)*(1.-.54*h)*(1.-.56*rim);

		// 斜向冻结的层面在相邻棱面上错位。背面的切口有一段深蓝光带。
		float layer=dot(interior,vec3(-.34,.19,1.))+.29*abs(interior.y+.43*interior.x);
		float px=length(fwidth(p));
		float fine=1.-smoothstep(.022,.102,px);
		float bands=sin(layer*24.+1.1*sin(9.*interior.x-6.*interior.y))*fine;
		float back=1.-smoothstep(.006,.042+min(.058,px),abs(layer-.42));
		float vein=abs(dot(p,vec3(.74,.47,-.29))-.051);
		float split=dot(p,vec3(.46,-.23,1.))-.63+.43*vein;
		float fork=dot(p,vec3(-.83,.36,.33))-.14-.29*abs(split-.13);
		// 表面一条主裂缝带一侧分叉，暗沿与亮边相隔很近，一起随像素占比隐去。
		float cut=min(abs(split),max(abs(fork),-split));
		float crack=(1.-smoothstep(.0,.006+.64*px,cut))*fine;
		crack*=1.-smoothstep(.28,.51,abs(fork)+.46*abs(split));
		float lip=(1.-smoothstep(.0,.024+px,abs(split-.017)))*fine;
		float ridge=1.-smoothstep(.0,.049+min(px,.054),min(UV.x,1.-UV.x));
		float cap=smoothstep(.72,.993,h+.041*bands);
		float frost=(.48*cap+.32*rim+.26*ridge*fine+.059*(1.+bands))*(1.-.66*density);

		vec3 glass=vec3(.026,.139,.204)+hue*vec3(.21,.32,.38);
		vec3 body=mix(glass,vec3(.009,.054,.112)+.044*hue,density);
		body*=.87+.21*h+.092*bands-.25*lip;
		vec3 rime=vec3(.51,.77,.84);
		float scatter=clamp(frost+.59*crack+.17*back,.0,.82);
		float sky=smoothstep(.07,.91,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n)).y);
		float heat=clamp(signs.y,.0,1.);
		ALBEDO=mix(body,rime,scatter);
		EMISSION=body*(.093+.14*heat)+rime*(.052*back+.12*crack+.044*frost+
			(.041+.14*rim)*sky+.13*heat*(rim+scatter));
		ROUGHNESS=clamp(.185+.32*frost+.15*crack+.073*density,.17,.61);
		SPECULAR=.26;
		METALLIC=.0;
		NORMAL=n;
	}else if(sig<1.5){
		float planes=.87+.13*fract(42.*abs(dot(n,vec3(.73,.21,.67))));
		ALBEDO=hue*planes;
		ROUGHNESS=.93;
	}else{
		ALBEDO=mix(hue*.38,vec3(.88,.76,.44),step(.79,UV.y));
		EMISSION=hue*signs.y;
		ROUGHNESS=.44;
		METALLIC=.26;
	}
}
