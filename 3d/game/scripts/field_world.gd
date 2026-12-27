extends Node3D
const Landscape=preload("res://scripts/landscape.gd")
var surface_clock:=preload("res://chronicle/terrain/surface_motion.gd").new()
const Map=preload("res://maps/liangshan.gd")
const Sight=preload("res://scripts/logic/sight.gd")
const Reflection=preload("res://scripts/reflection.gd")
const Ink=preload("res://ui/ink.gd")
const GRAIN=preload("res://materials/hill_grain.png")
const FORT=preload("res://shaders/wood.gdshader")
const FLAG=preload("res://shaders/flag.gdshader")
const GROUND=preload("res://shaders/loess.gdshader")
const GRAY=preload("res://shaders/stone.gdshader")
const SKY=preload("res://shaders/scroll_sky.gdshader")
const WARM=Color("e4cf9b")
const SIGNS:={
	"Hall":["忠 義 堂",Vector3(0,3.232,3.526),.458],
	"Tavern":["水 泊 客 舍",Vector3(0,2.729,2.342),.312],
	"Barracks":["步 軍 營",Vector3(0,2.374,3.099),.316],
	"Gate":["梁 山 泊",Vector3(0,2.761,1.299),.468]
}
var map:Map
var vision:Sight
var fog_mask:ImageTexture
var previous_mask:=-1
var geo:Landscape
var mirror:Reflection
var camera:Camera3D
var env:Environment
var sun:DirectionalLight3D
var sky:ShaderMaterial
var loess:ShaderMaterial
var stone:ShaderMaterial
var clear_wood:ShaderMaterial
var wood:ShaderMaterial
var hull:ShaderMaterial
var cloth:Array[ShaderMaterial]=[]
var visible_signs: Array=[]
var bounce:OmniLight3D
var lights: Array[OmniLight3D]=[]
var rng:=RandomNumberGenerator.new()
var focus:=Vector3.ZERO
var night:=0.
var storm:=0.
var wind:=0.
var buildings:={}
var terrain_mesh:MeshInstance3D
var shading:=1
var style:="day"
var previous_tick:=-100
var reflection_tick:=-1
var sun_strength:=1.55
var climate=preload("res://effects/climate/weather.gd").new()
var lighting=preload("res://scripts/lighting.gd").new()

func setup(chart:Map,sight:Sight,view:Camera3D,quality:=1) -> void:
	map=chart
	vision=sight
	camera=view
	shading=quality
	rng.seed=87190
	get_viewport().mesh_lod_threshold=1.47
	_sky()
	geo=Landscape.new()
	add_child(geo)
	geo.load_library("village")
	geo.load_library("harbour")
	geo.chunk_size=19.
	geo.forest_cells=not DesktopHost.mobile
	update_mask()
	geo.sight=fog_mask
	clear_wood=surface_material(FORT)
	clear_wood.set_shader_parameter("block",true)
	wood=surface_material(FORT)
	hull=surface_material(FORT)
	hull.set_shader_parameter("hull",true)
	geo.architecture=clear_wood
	for ink in [Color("b03f28"),Color("217371"),Color("d9af63")]:
		var mat:=ShaderMaterial.new()
		mat.shader=FLAG
		mat.set_shader_parameter("sight",fog_mask)
		mat.set_shader_parameter("dye",ink)
		cloth.append(mat)
	_terrain()
	geo.water(274.,0.,Vector2(60.,60.),1.08)
	_village()
	_forest()
	geo.finish()
	mirror=Reflection.new()
	add_child(mirror)
	mirror.setup(view,geo.lake,geo.water_mat)
	set_quality(shading)
	add_child(climate)
	climate.setup(self)
	print("Field environment ",geo.draw_stats," | batches ",geo.patches.size())

func update_mask() -> void:
	if previous_mask==vision.version:
		return
	previous_mask=vision.version
	var pixels:=Image.create_from_data(Map.SIDE,Map.SIDE,false,Image.FORMAT_R8,vision.data)
	if fog_mask:
		fog_mask.update(pixels)
	else:
		fog_mask=ImageTexture.create_from_image(pixels)
	for entry in visible_signs:
		var sign_label:Label3D=entry[0]
		sign_label.modulate=entry[2]*Color.WHITE.darkened(1.-vision.value(entry[1])/255.)

func surface_material(shader:Shader) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("grain",GRAIN)
	mat.set_shader_parameter("sight",fog_mask)
	if shader==FORT:
		mat.set_shader_parameter("wood_data",preload("res://materials/heartwood.png"))
		mat.set_shader_parameter("planking",preload("res://materials/ground126_pine.png"))
		mat.set_shader_parameter("rock_data",preload("res://materials/granite.png"))
	return mat

func _sky() -> void:
	var environment:=WorldEnvironment.new()
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky=ShaderMaterial.new()
	sky.shader=SKY
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9def0")
	env.ambient_light_energy=.53
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=4.68
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=38.
	env.fog_depth_end=142.
	env.fog_depth_curve=1.18
	env.fog_density=.964
	env.fog_aerial_perspective=.18
	env.fog_sky_affect=.032
	env.fog_light_color=Color("c6d9cf")
	environment.environment=env
	add_child(environment)
	sun=DirectionalLight3D.new()
	sun.light_color=Color("ffeac5")
	sun.light_energy=sun_strength
	sun.rotation_degrees=Vector3(-42.,-37.,0.)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=63.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=.78
	sun.shadow_bias=.074
	add_child(sun)
	lighting.setup(env,sun,camera)
	# Short range simulated bounce from the ground, strongest behind a sunlit face.
	bounce=OmniLight3D.new()
	bounce.name="PortraitBounce"
	bounce.omni_range=4.7
	bounce.light_specular=.23
	bounce.light_volumetric_fog_energy=0.
	bounce.light_cull_mask=4
	bounce.visible=false
	add_child(bounce)

func _terrain() -> void:
	var outer:=21
	var stride:=Map.STRIDE+outer*2
	var n:=stride*stride
	var pos:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var mix_data:=PackedVector2Array()
	var indices:=PackedInt32Array()
	pos.resize(n)
	normals.resize(n)
	mix_data.resize(n)
	var depth:=PackedByteArray()
	depth.resize(Map.STRIDE*Map.STRIDE)
	var occlusion:=PackedFloat32Array()
	occlusion.resize(Map.STRIDE*Map.STRIDE)
	occlusion.fill(1.)
	for c in map.woods:
		shade_foot(occlusion,Map.meters(c),1.93,.37)
	for record in Map.ROOMS:
		var rect:Rect2i=record[0]
		shade_foot(occlusion,Map.center(rect),rect.size.x*1.49,.58)
	for rect in Map.WALLS:
		for z in range(rect.position.y,rect.end.y):
			for x in range(rect.position.x,rect.end.x):
				shade_foot(occlusion,Map.meters(Vector2i(x,z)),2.11,.19)
	for iy in stride:
		for ix in stride:
			var i:=iy*stride+ix
			var x:=ix-outer
			var z:=iy-outer
			var p:=Vector2(x,z)
			var y:=0.
			if x>=0 and z>=0 and x<=Map.SIDE and z<=Map.SIDE:
				var cell:=z*Map.STRIDE+x
				y=map.surface[cell]
				mix_data[i]=Vector2(clampf(map.roads[cell],-4.,4.),occlusion[cell])
				depth[cell]=clampi(roundi(-y*96.),0,255)
			else:
				var border:=p.clamp(Vector2.ZERO,Vector2.ONE*Map.SIDE)
				var rim:=p.distance_to(border)
				var hill:=map.shape(p,Map.coast(x,z),10.)
				y=lerpf(map.height_at(border),hill,smoothstep(.0,4.,rim))
				y=lerpf(y,-2.4,smoothstep(10.,float(outer),rim))
				mix_data[i]=Vector2(3.,.9)
			pos[i]=Vector3(x,y,z)
			if ix<stride-1 and iy<stride-1:
				indices.append_array(PackedInt32Array([i,i+1,i+stride,i+1,i+stride+1,i+stride]))
	for j in stride:
		for i in stride:
			var k:=j*stride+i
			normals[k]=Vector3(pos[k-1 if i>0 else k].y-pos[k+1 if i<stride-1 else k].y,2.,
				pos[k-stride if j>0 else k].y-pos[k+stride if j<stride-1 else k].y).normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV2]=mix_data
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	loess=surface_material(GROUND)
	preload("res://chronicle/terrain/ground126.gd").apply(loess)
	loess.set_shader_parameter("silt",preload("res://materials/earth/silt.png"))
	loess.set_shader_parameter("thatch",preload("res://materials/earth/thatch.png"))
	loess.set_shader_parameter("shale",preload("res://materials/earth/shale.png"))
	loess.set_shader_parameter("trails",preload("res://materials/earth/trails.png"))
	terrain_mesh=MeshInstance3D.new()
	terrain_mesh.name="LiangshanHeightfield"
	terrain_mesh.mesh=mesh
	terrain_mesh.layers=2
	terrain_mesh.material_override=loess
	add_child(terrain_mesh)
	geo.terrain_map=ImageTexture.create_from_image(Image.create_from_data(Map.STRIDE,Map.STRIDE,false,Image.FORMAT_R8,depth))

func shade_foot(data:PackedFloat32Array,p:Vector2,rad:float,opacity:float) -> void:
	for z in range(maxi(0,int(p.y-rad)),mini(Map.STRIDE,ceili(p.y+rad)+1)):
		for x in range(maxi(0,int(p.x-rad)),mini(Map.STRIDE,ceili(p.x+rad)+1)):
			var t:=1.-smoothstep(rad*.419,rad,p.distance_to(Vector2(x,z)))
			data[z*Map.STRIDE+x]*=1.-t*opacity

func piece(which:String,parent:Node3D,p:Vector3,rot:=0.,material:Material=null) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.name=which
	mesh.mesh=geo.library[which]
	mesh.position=p
	mesh.rotation.y=rot
	mesh.material_override=wood if not material else material
	mesh.lod_bias=.78
	parent.add_child(mesh)
	geo.joinery.attach(mesh,which)
	return mesh

func banner(parent:Node3D,p:Vector3,dye:int,scale_by:=1.) -> MeshInstance3D:
	var flag:=piece("Pennant",parent,p,-.22,cloth[dye])
	flag.scale=Vector3.ONE*scale_by
	flag.extra_cull_margin=.83
	flag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flag

func board(parent:Node3D,text:String,local:Vector3,h:float,ink:=WARM,theta:=0.) -> void:
	var sign_label:=Label3D.new()
	parent.add_child(sign_label)
	sign_label.text=text
	sign_label.font=Ink.face(1)
	sign_label.font_size=88
	sign_label.pixel_size=h/82.
	sign_label.position=local
	sign_label.rotation.y=theta
	sign_label.outline_size=1
	sign_label.modulate=ink
	sign_label.double_sided=false
	sign_label.visibility_range_end=53.
	sign_label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p:=sign_label.global_position
	visible_signs.append([sign_label,Vector2(p.x,p.z)*Map.SCALE,ink])

func lamp(point:Vector3,strength:float=1.) -> void:
	var light:=OmniLight3D.new()
	light.position=point
	light.omni_range=6.8
	light.omni_attenuation=.89
	light.light_volumetric_fog_energy=.63
	light.set_meta("output",strength)
	light.light_color=Color("ff9d54")
	light.light_energy=strength
	light.shadow_enabled=false
	light.distance_fade_enabled=true
	light.distance_fade_begin=40.
	light.distance_fade_length=22.
	light.visible=false
	add_child(light)
	lights.append(light)

func _village(managed_bases:=false) -> void:
	for data in Map.ROOMS:
		var area:Rect2i=data[0]
		# 正式战场由建筑系统放置可受击、遮挡、训练和摧毁的忠义堂与营房。
		if managed_bases and area in [Map.ROOMS[0][0],Map.ROOMS[1][0]]:continue
		var local:=Map.center(area)
		var kind:String=data[1]
		var y:=map.ground(local)
		var house:=piece(kind,self,Vector3(local.x,y-.025,local.y),deg_to_rad(data[2]))
		if kind in SIGNS:
			var plaque:Array=SIGNS[kind]
			board(house,plaque[0],plaque[1],plaque[2])
		if kind=="Hall":
			buildings.hall=house
			for side in [-1.,1.]:
				lamp(house.to_global(Vector3(2.86*side,3.06,3.13)),1.11)
		if kind=="Barracks" and area.position.x<31:
			buildings.barracks=house
		if kind=="Tavern":
			board(house,"酒",Vector3(3.007,2.89,2.272),.51,Color("602f22"))
			lamp(house.to_global(Vector3(.0,1.96,2.5)),.92)
	for rect in Map.WALLS:
		for y in range(rect.position.y,rect.end.y):
			for x in range(rect.position.x,rect.end.x):
				var c:=Vector2i(x,y)
				if c in Map.TOWERS:
					continue
				var point:=map.world(Map.at(c))
				geo.place("Wall",point-Vector3.UP*.074,1.,PI/2. if rect.size.y>1 else 0.)
	for c in Map.TOWERS:
		var point:=map.world(Map.at(c))
		geo.place("Tower",point-Vector3.UP*.063,1.,0.)
		_pole(point+Vector3(-.36,4.88,.0),2.14,1,.91)
	for c in [Map.EAST_GATE,Map.GATE]:
		var point:=map.world(Map.at(c))
		var gate:=piece("Gate",self,point,PI/2. if c==Map.EAST_GATE else 0.)
		board(gate,"梁 山 泊",SIGNS.Gate[1],.468)
		board(gate,"梁 山 泊",SIGNS.Gate[1]*Vector3(1.,1.,-1.),.468,WARM,PI)
		lamp(gate.to_global(Vector3(0.,2.32,1.49)),1.28)
	piece("Bridge",self,Vector3(81.,Map.GROUND_BRIDGE,65.))
	piece("Jetty",self,Vector3(41.,Map.DOCK_Y,100.))
	geo.place("Ferry",Vector3(35.67,0.,105.28),1.,1.27)
	geo.place("Ferry",Vector3(25.27,0.,104.79),.934,1.67)
	lamp(Vector3(41.,2.,98.))
	_pole(Vector3(37.5,map.ground(Vector2(37.5,98.)),98.),3.96,1,1.03)
	_pole(map.world(Map.at(Vector2i(47,30))),4.78,0,1.39)
	_pole(map.world(Map.at(Vector2i(52,33))),4.46,0,1.31)
	_altar()

func _pole(point:Vector3,h:float,dye:int,f:float) -> void:
	var post:=MeshInstance3D.new()
	var rod:=CylinderMesh.new()
	rod.height=h
	rod.bottom_radius=.075
	rod.top_radius=.047
	rod.radial_segments=7
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("764a2b")
	rod.material=mat
	post.mesh=rod
	post.position=point+Vector3.UP*h*.5
	add_child(post)
	banner(self,point+Vector3.UP*(h-.45*f),dye,f)

func _altar() -> void:
	stone=ShaderMaterial.new()
	stone.shader=GRAY
	stone.set_shader_parameter("extent",1.61)
	var pos:=map.world(Map.at(Map.WIND))
	for j in range(3):
		var base:=MeshInstance3D.new()
		var slab:=CylinderMesh.new()
		slab.top_radius=Map.DAIS_RADII[j]
		slab.bottom_radius=Map.DAIS_RADII[j]+.03
		slab.height=Map.SLAB
		slab.radial_segments=64
		slab.material=stone
		base.mesh=slab
		base.position=pos-Vector3.UP*(Map.SLAB*.5+Map.RISER*j)
		add_child(base)
	geo.place("Offerings",pos+Vector3(0,0,-2.21),1.)
	for side in [-1.,1.]:
		for z in [-1.76,1.76]:
			geo.place("Torch",pos+Vector3(1.99*side,0,z),.82)
		_pole(pos+Vector3(side*2.06,0,-2.044),3.92,2,1.)
	lamp(pos+Vector3.UP*2.)

func _forest() -> void:
	var timber:Array=map.get_meta("timber",[])
	for tile in map.woods:
		var p:=Map.meters(tile)+Vector2(rng.randf_range(-.69,.69),rng.randf_range(-.7,.7))
		var ground:=map.height_at(p)
		var loc:=Vector3(p.x,ground-.097-.244*smoothstep(.02,.38,1.-map.normal_at(p).y),p.y)
		var species:="Pine"
		if tile.y>43 or absf(p.x-81.)<8.:
			species="Willow" if rng.randf()<.55 else "Bamboo"
		elif tile.y>22 and rng.randf()<.26:
			species="Bamboo"
		elif rng.randf()<.113:
			species="Maple"
		var k:=rng.randf_range(.7,1.59) if tile.y<21 else rng.randf_range(.674,1.09)
		var heading:=rng.randf()*TAU
		if tile not in timber:geo.place(species,loc,k,heading)
		if ground>5. and rng.randf()<.36:
			geo.place("Crag",loc-Vector3.UP*.61,rng.randf_range(.77,2.19),rng.randf()*TAU)
	for data in [["PineInk",27.,63.,1.02],["PineInk",46.8,57.,.92],["MapleInk",46.2,62.5,1.05],
			["WillowInk",34.,98.,.946],["MapleInk",53.,72.,.82],["PineInk",46.3,86.41,.823],
			["WillowInk",70.2,82.4,.95],["MapleInk",66.,70.,1.],["Bamboo",25.2,71.2,1.17],
			["Bamboo",19.6,65.,1.],["PineInk",38.,52.,1.14]]:
		var p:=Vector2(data[1],data[2])
		geo.place(data[0],Vector3(p.x,map.ground(p)-.05,p.y),data[3],rng.randf()*TAU)
	for k in 6600:
		var p:=Vector2(rng.randf()*120.,rng.randf()*105.)
		var h:=map.height_at(p)
		if h<.04 or map.field(map.roads,p)<-.37 or p.distance_squared_to(Map.meters(Map.WIND))<9.:
			continue
		var q:=Vector3(p.x,h-.044,p.y)
		geo.place("Grass",q,rng.randf_range(.33,1.04),rng.randf()*TAU)
		if k%17==0:
			geo.place("Stone",q,rng.randf_range(.19,.59),rng.randf()*TAU)
	for k in 1363:
		var p:=Vector2(rng.randf()*120.,rng.randf_range(73.,111.))
		var h:=map.height_at(p)
		if h<-.59 or h>.37 or p.distance_to(Vector2(41,100))<5. or p.distance_to(Vector2(73.36,84.25))<4.48:
			continue
		if h<-.29:
			geo.place("Lotus",Vector3(p.x,.007,p.y),rng.randf_range(.74,1.45),rng.randf()*TAU)
		else:
			for j in 3:
				var q:=p+Vector2(rng.randf_range(-.71,.71),rng.randf_range(-.73,.73))
				geo.place("Reeds",Vector3(q.x,maxf(-.34,map.height_at(q)),q.y),rng.randf_range(.67,1.237),rng.randf()*TAU)
			if k%4==0:
				geo.place("Stone",Vector3(p.x,h-.132,p.y),rng.randf_range(.61,1.83),rng.randf()*TAU)
	preload("res://scripts/ranges.gd").build(geo,Vector3(60.,0.,60.))

func set_quality(value:int) -> void:
	shading=clampi(value,0,2)
	geo.canopy.reset(shading)
	geo.joinery.set_quality(shading)
	get_viewport().mesh_lod_threshold=[2.65,1.56,1.][shading]
	lighting.set_quality(shading)
	for surface in [wood,hull,clear_wood]:
		if surface:surface.set_shader_parameter("deep_relief",lighting.relief_enabled)
	mirror.active=lighting.reflection_enabled
	mirror.throttle=2 if shading==1 else 1
	mirror.configure(416 if shading==1 else 704)
	geo.water_mat.set_shader_parameter("mirrored",mirror.active)
	for item in geo.patches:
		var code:=String(item.name).get_slice("_",0)
		if code in ["Grass","Lotus"]:
			item.visibility_range_end=[28.,44.,75.][shading]
		elif code=="Reeds":
			item.visibility_range_end=[48.,75.,102.][shading]

func update_environment(t:float,desired:float,ritual:float,w:float,flash:float,center:Vector3,force:=false,animation_time:=-1.) -> void:
	update_mask()
	focus=center+Vector3.UP*1.12 if center!=camera.focus else center
	var separation:=camera.position.distance_to(camera.focus)
	lighting.focus(separation,true)
	geo.canopy.observe(camera.global_position)
	bounce.visible=separation<19. and shading!=0
	if bounce.visible:
		var ray:Vector3=camera.global_basis.z
		var azimuth:=Vector3(ray.x,0.,ray.z).normalized()
		bounce.position=focus+azimuth*2.19-camera.global_basis.x*.83+Vector3.UP*.619
		var backlit:=smoothstep(-.2,.77,-lighting.solar.dot(azimuth))
		bounce.light_color=Color("ffdcb1").lerp(Color("c5dbff"),night*.58+storm*.32)
		bounce.light_energy=lerpf(.86,3.21,backlit)*(1.-smoothstep(11.,19.,separation))*(1.-night*.37)
	clear_wood.set_shader_parameter("focus",focus)
	for item in geo.materials.values():
		item.set_shader_parameter("focus",focus)
	mirror.active=shading>0 and (camera.position.z>72. or center.z>61. or absf(center.x-81.)<25.)
	geo.water_mat.set_shader_parameter("mirrored",mirror.active)
	mirror.sync()
	var air_time:float=t if animation_time<0. else animation_time
	var frame:=floori(t*30.)
	var moving:=surface_clock.advance(air_time,w)
	var drift:=surface_clock.drift if animation_time>=0. else -1.
	if not force and previous_tick==frame and flash<=.01:
		if moving:
			geo.animate_surface(air_time,drift)
			for banner_mat in cloth:banner_mat.set_shader_parameter("air_time",air_time)
		climate.sync(air_time,night,storm,w,shading,drift)
		return
	previous_tick=frame
	var forced_night:=style=="night"
	night=1. if forced_night else (.0 if style in ["sun","rain"] else .94*smoothstep(.21,.63,-cos(t*.0291)))
	storm=maxf(desired,1. if style=="rain" else 0.)
	wind=w
	lighting.atmosphere(t,night,storm,flash)
	loess.set_shader_parameter("rain",storm)
	loess.set_shader_parameter("gust",w)
	loess.set_shader_parameter("air_time",t)
	stone.set_shader_parameter("ritual",ritual)
	for mat in [hull,wood,clear_wood]:
		mat.set_shader_parameter("rain",storm)
		mat.set_shader_parameter("night",night)
	for light in lights:
		light.visible=night+storm*.66>.25
		light.light_energy=(night+storm*.599)*4.8*float(light.get_meta("output"))
	climate.sync(air_time,night,storm,w,shading,drift)
	for banner_mat in cloth:
		banner_mat.set_shader_parameter("wind",w)
		banner_mat.set_shader_parameter("air_time",air_time)
	geo.gust(w,night,air_time,storm,drift)
