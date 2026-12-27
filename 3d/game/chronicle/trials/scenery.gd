extends Node3D
## 仅接收关卡平面图。道路、墙根阴影和路旁植被共用同一张距离图，不参与寻路。
const Reflection=preload("res://scripts/reflection.gd")
const Iron = preload("res://chronicle/trials/trap_iron.gd")
const Shores = preload("res://chronicle/trials/shore_set.gd")
const Parts = preload("res://chronicle/trials/shore_props.gd")
const Keel = preload("res://chronicle/trials/shore_keel.gd")
const Horse = preload("res://chronicle/fauna/body.gd")
const Atelier = preload("res://chronicle/terrain/atelier.gd")
const Redoubt = preload("res://chronicle/terrain/defense_art.gd")
const GRAIN = preload("res://materials/hill_grain.png")
const ROCK = preload("res://materials/granite.png")
const BARK = preload("res://materials/heartwood.png")
const SOFTNESS := {"Grass":.68, "Maple":.07, "Pine":.045, "Bamboo":.13, "Willow":.09, "Crag":.0, "Stone":.0, "Lotus":.09, "Reeds":.57}
const BOUGHS := {"BlushMaple":.065,"ShoreWillow":.084,"OldPine":.046,"WindPine":.048,"FieldElm":.075}
const TUFTS := {"GrassEdge":.65,"OrchardEdge":.46,"ReleafEdge":.14,"BankSedge":.61,"Sedge":.56,"Bulrush":.38,"WaterLotus":.09}
const HULLS:={"Craft":.817,"Skiff":.719,"Ferry":.86,"ImperialBoat":1.,"Escort":.976}
const MAP_ORIGIN := Vector2(-28., -15.)
const DENSITY := 5
const WIDTH := 80 * DENSITY
const HEIGHT := 45 * DENSITY
const SHALLOWS_Y := .009

var _library := {}
var _shades := {}
var _batches := {}
var _moving:Array[ShaderMaterial] = []
var _rng := RandomNumberGenerator.new()
var _theme := 0
var _time := .0
var _world:Environment
var _sun:DirectionalLight3D
var _options:Dictionary={}
var _quality:=1
var _field:Image
var shallows:Image
var _shoals:Dictionary={}
var _clearings:Array[Rect2]=[]
var _solid_bins:Dictionary[Vector2i,Array]={}
var _lamps := 0
var _floor_no := 1
var _route := 0
var _flames:Array[ShaderMaterial] = []
var _herd:Array[Horse] = []
var _fire_lights:Array[OmniLight3D] = []
var _lake := ShaderMaterial.new()
var _wakes:ShaderMaterial
var _boats:Array=[]
var _surface:MeshInstance3D
var _reflection:Reflection
var _basins:Dictionary={}
var _smoke := []

func build(theme:int, blocks:Array, road:Array = [], props:Array = []) -> void:
	release_lake()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if _library.is_empty():
		_prepare()
	_theme = clampi(theme, 0, 4)
	_clearings.clear()
	_solid_bins.clear()
	_shoals.clear()
	_herd.clear()
	_boats.clear()
	_smoke.clear()
	_fire_lights.clear()
	_floor_no = 1 + 3 * _theme
	_route = 0
	for prop:Dictionary in props:
		if prop.kind == "chapter":
			_floor_no = prop.floor
			_route = prop.route
			break
	_ship_parts()
	# 仅按房间布置取种，不触碰英雄、敌人或抽签使用的随机序列。
	_rng.seed = hash([_theme, blocks, road, props])
	_field = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	_lamps = 0
	_lighting()
	for i in range(1, road.size()):
		_stamp(road[i - 1], road[i], 1.65, true)
	if _theme < 3:
		for x:float in [-14.,38.]:
			_stamp(Vector2(x,-12.),Vector2(x,27.),1.38,true)
		for z:float in [-5.4,20.4]:
			_stamp(Vector2(-14.,z), Vector2(38.,z),1.23,true)
	for block:Rect2 in blocks:
		_obstacle(block.abs())
	for prop:Dictionary in props:
		_prop(prop.kind, prop.p, prop.get("scale", 1.), prop.get("turn", 0.))
	if _theme < 3:
		_litter()
	_marsh()
	Shores.new().dress(self, _theme, _floor_no, _route)
	_moorings()
	if _theme<3:
		preload("res://chronicle/trials/verge126.gd").dress(self,_theme,_rng.seed,OS.has_feature("mobile") or _quality==0)
		_finish_banks()
	_footings()
	_earth()
	_flush()
	shallows = _field if not _shoals.is_empty() else null
	_field = null

func _process(delta:float) -> void:
	_time += delta
	for shader in _moving:
		shader.set_shader_parameter("air_time", _time)
	if _wakes:
		_wakes.set_shader_parameter("air_time",_time)
		_wakes.set_shader_parameter("clock",_time)
		_sway_boats()

	for i in _herd.size():
		_herd[i].sample("Idle", _time * .78 + i * .63)
	if _theme not in [0,3]:
		return
	for i in _flames.size():
		_flames[i].set_shader_parameter("clock", _time)
	for plume in _smoke:
		plume.sync(_time+6.,.9,.85,.89)
	for i in _fire_lights.size():
		_fire_lights[i].light_energy = 7.42 + 1.87 * sin(12.71 * _time + i) + 1.25 * cos(6.91 * _time + i)

func _deck_material(raft:bool,footway:=false)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://chronicle/trials/deck.gdshader")
	material.set_shader_parameter("wood_data",BARK)
	material.set_shader_parameter("pine",preload("res://materials/ground126_pine.png"))
	material.set_shader_parameter("water_marks",GRAIN)
	material.set_shader_parameter("raft",raft)
	material.set_shader_parameter("footway",footway)
	if not raft:
		material.set_shader_parameter("blossom",preload("res://materials/ground126_blossom.png"))
	material.set_shader_parameter("origin",Vector2(position.x,position.z))
	return material

func _ship_parts() -> void:
	if not _library.has("Shallow"):
		var flooded := ShaderMaterial.new()
		flooded.shader = preload("res://chronicle/trials/shore_shallows.gdshader")
		flooded.set_shader_parameter("ripple", preload("res://materials/swell.png"))
		flooded.set_shader_parameter("shale", preload("res://materials/earth/shale.png"))
		flooded.set_shader_parameter("noise_map", GRAIN)
		flooded.set_shader_parameter("pebbles",preload("res://materials/ground126_loam.png"))
		_moving.append(flooded)
		var ford := PlaneMesh.new()
		ford.size = Vector2.ONE
		_library["Shallow"] = ford
		_shades["Shallow"] = flooded
		_library["Bridge"] = Parts.new().footway()
		_shades["Bridge"] = _deck_material(true,true)
		_library["Culvert"]=Parts.new().culvert()
		_shades["Culvert"]=_shades.Racks
		_library["Coping"]=Parts.new().coping()
		_shades["Coping"]=_shades.Racks
	if _theme>=3 and not _library.has("Joinery"):
		_library["Joinery"]=Parts.new().seam()
		_shades["Joinery"]=_shades.Racks
		_library["Spool"]=Parts.new().spool()
		_shades["Spool"]=_shades.Racks
	if _theme == 3 and not _library.has("Pontoon"):
		_library["Pontoon"] = Parts.new().pontoon()
		_shades["Pontoon"] = _deck_material(true)
		_library["Hawser"]=Parts.new().hawser()
		_shades["Hawser"]=_shades.Racks
		_library["RailPost"]=Parts.new().mooring_post()
		_shades["RailPost"]=_shades.Racks
	if _theme == 4 and not _library.has("Hull"):
		_library["Hull"] = Keel.new().hull_frame()
		_shades["Hull"] = _shades.Gate
		_library["Deck"] = Parts.new().deck()
		_shades["Deck"] = _deck_material(false)
		_library["Bollard"] = Parts.new().bollard()
		_shades["Bollard"] = _shades.Racks

func _load_parts(file:String, keys:Array, prefix := "") -> void:
	var source := (load("res://models/%s.glb" % file) as PackedScene).instantiate()
	for item:MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		if String(item.name) in keys:
			_library[prefix + String(item.name)] = item.mesh
	source.free()

func _prepare() -> void:
	_load_parts("nature", SOFTNESS.keys())
	_load_parts("crown80",BOUGHS.keys())
	_load_parts("meadow80",["GrassEdge","OrchardEdge","ReleafEdge"])
	_load_parts("marsh80",["BankSedge","Sedge","Bulrush"])
	_load_parts("marsh80",["Lotus"],"Water")
	_load_parts("lingzhi126",["FirstRain","HighCap","Picked"])
	_library["Hamper"]=Parts.new().split_hamper()
	_load_parts("landmarks/daming",["RiverBooth","SilkBooth"])
	_load_parts("bazaar80",["AgeRiverBooth","AgeFestival","AgeSilkBooth"])
	_load_parts("thicket79", ["Bush", "Fern", "Sward", "Snag"])
	_load_parts("litter81", ["Maple", "Ginkgo", "Needle", "Pebble", "Tile", "Twig"], "Scatter")
	_load_parts("village", ["Gate", "Wall", "Tower", "House", "Tavern", "Barracks"])
	_load_parts("harbour", ["Pennant", "Jetty", "Craft", "Ferry", "Skiff", "ImperialBoat", "Escort"])
	_library["Tent"] = Atelier.new().tent()
	_library["Mast"] = Parts.new().mast()
	_library["Wine"] = Parts.new().wine_store()
	_library["Fence"] = Parts.new().fence()
	_library["Passage"] = Parts.new().passage()
	_library["Cannon"] = Parts.new().battery()
	_library["LampPair"] = Parts.new().dragoon_lamp()
	_library["Crates"] = Parts.new().crates()
	_library["Bales"] = Parts.new().bales()
	_library["Stores"] = Parts.new().stores()
	_library["Powder"] = Parts.new().powder()
	_library["BeamCart"] = Parts.new().timber_cart()
	_library["Silk"] = Atelier.new().stall(Color("375965"),false)
	_library["Rice"] = Atelier.new().stall(Color("b88950"),false)
	_library["Booth"] = Atelier.new().stall(Color("9b3629"),true)
	_library["Festival"] = Atelier.new().stall(Color("a24b37"),true)
	_library["Drum"] = Redoubt.new().make("GuardDrum")
	_library["Brazier"] = Redoubt.new().make("WatchFire")
	_library["Standard"] = Atelier.new().standard()
	_library["Masonry"] = Atelier.new().wall()
	_library["Barrier"] = Redoubt.new().make("Barrier")
	_library["Lantern"] = _lantern()
	_library["Firepit"] = Iron.firepit()
	_library["Racks"] = Iron.casing(false)
	_library["Bolts"] = Iron.casing(true)

	var timber := ShaderMaterial.new()
	timber.shader = preload("res://shaders/wood.gdshader")
	timber.set_shader_parameter("grain", GRAIN)
	timber.set_shader_parameter("rock_data", ROCK)
	timber.set_shader_parameter("wood_data", BARK)
	timber.set_shader_parameter("planking",preload("res://materials/ground126_pine.png"))
	timber.set_shader_parameter("deep_relief", false)
	var pennant := ShaderMaterial.new()
	pennant.shader = preload("res://shaders/flag.gdshader")
	pennant.set_shader_parameter("dye", Color("bd3824"))
	pennant.set_shader_parameter("wind", .41)
	_moving.append(pennant)
	_lake.shader = preload("res://shaders/estuary.gdshader")
	_lake.set_shader_parameter("ripples", preload("res://materials/swell.png"))
	_lake.set_shader_parameter("wind", .195)
	_lake.set_shader_parameter("wave_scale", .957)
	_lake.set_shader_parameter("canyon_lake",true)
	_lake.set_shader_parameter("use_maps",true)
	_moving.append(_lake)
	var leaves := StandardMaterial3D.new()
	leaves.vertex_color_use_as_albedo = true
	leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.roughness = .88
	for kind:String in _library:
		if kind in SOFTNESS or kind in BOUGHS or kind in TUFTS:
			var sway:float = SOFTNESS.get(kind,BOUGHS.get(kind,TUFTS.get(kind,.0)))
			var foliage := ShaderMaterial.new()
			foliage.shader = preload("res://shaders/gallery_leaf.gdshader")
			foliage.set_shader_parameter("rock", ROCK)
			foliage.set_shader_parameter("bark", BARK)
			foliage.set_shader_parameter("periderm", preload("res://materials/bark77.png"))
			foliage.set_shader_parameter("softness", sway)
			foliage.set_shader_parameter("lilypad", kind in ["Lotus","WaterLotus"])
			foliage.set_shader_parameter("wind", .21)
			_shades[kind] = foliage
			if sway > .0:
				_moving.append(foliage)
		elif kind == "Pennant":
			_shades[kind] = pennant
		elif kind.begins_with("Scatter") or kind in ["Fern", "Sward", "Bush", "Snag"]:
			_shades[kind] = leaves
		else:
			_shades[kind] = timber

	var iron:=ShaderMaterial.new()
	iron.shader=preload("res://chronicle/trials/fittings.gdshader")
	iron.set_shader_parameter("rough_iron",ROCK)
	iron.set_shader_parameter("heartwood",BARK)
	iron.set_shader_parameter("planking",preload("res://materials/ground126_pine.png"))
	iron.set_shader_parameter("pitting",preload("res://materials/ground126_loam.png"))
	for kind in ["Racks","Bolts","Firepit"]:_shades[kind]=iron
	var crown:=ShaderMaterial.new()
	crown.shader=preload("res://chronicle/trials/cloud_cap.gdshader")
	crown.set_shader_parameter("grain",GRAIN)
	for kind in ["FirstRain","HighCap","Picked"]:_shades[kind]=crown

	var reflection := ShaderMaterial.new()
	reflection.shader = preload("res://chronicle/trials/shore_lights.gdshader")
	reflection.set_shader_parameter("ripple", preload("res://materials/swell.png"))
	_moving.append(reflection)
	var patch := PlaneMesh.new()
	patch.size = Vector2(2.86,5.2)
	_library["Light"] = patch
	_shades["Light"] = reflection
	# 复用战役烽火网格。它引用了主战局的单例，须待启动完成后才装载。
	var tongues:ArrayMesh = load("res://chronicle/terrain/approach.gd").cluster(18,6)
	for i in 3:
		var material := ShaderMaterial.new()
		material.shader = preload("res://chronicle/terrain/pyre.gdshader")
		material.set_shader_parameter("seed", .22 + i * 3.71)
		material.set_shader_parameter("wind", .67)
		material.set_shader_parameter("torn",.94)
		material.set_shader_parameter("night", .7)
		_flames.append(material)
		_library["Blaze%d"%i] = tongues
		_shades["Blaze%d"%i] = material

func graphic_options(options:Dictionary,grade:int) -> void:
	_options=options
	_quality=grade
	if not _world or not is_instance_valid(_sun):return
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	var high:=grade>=2 and forward
	_world.tonemap_exposure=[1.124,1.092,1.107,1.214,1.014][_theme]*pow(2.,options.ev*.1)
	_world.glow_enabled=options.glow>0 and not OS.has_feature("mobile")
	_world.glow_intensity=(.432 if _theme==3 else .268)*options.glow*.01
	_world.ssao_enabled=grade>=1 and forward
	_world.ssao_radius=.935
	_world.ssao_intensity=1.47
	_world.ssao_power=1.15
	_world.ssao_detail=.58
	_world.ssil_enabled=high
	_world.ssil_intensity=.54
	_world.fog_enabled=options.fog!=2
	_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_split_1=.231 if high else .41
	_sun.directional_shadow_split_2=.421
	_sun.directional_shadow_split_3=.708
	# 高画质保留四级阴影。用固定滤波轮廓避免低太阳角在脚下撒出明显的采样点。
	_sun.light_angular_distance=.0
	_sun.shadow_blur=1.17 if high else 1.36
	_shades.Gate.set_shader_parameter("deep_relief",options.relief!=2)
	if is_instance_valid(_reflection):_reflection.configure(832 if grade>=2 else 568)

func _lighting() -> void:
	var darkness:float = [.78,.99,.79,.96,.28][_theme]
	_shades.Gate.set_shader_parameter("night", darkness)
	_shades.Pennant.set_shader_parameter("wind", .84 if _theme == 3 else .47)
	_shades.Pennant.set_shader_parameter("dye", Color("b12520") if _theme != 2 else Color("214858"))
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("13242b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = [Color("9cbad8"),Color("99acd8"),Color("a2b6c9"),Color("94abdc"),Color("a4c1dc")][_theme]
	env.ambient_light_energy = [.87,.82,.82,.86,1.08][_theme]
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_white = 11.4
	env.tonemap_agx_contrast = 1.37
	env.tonemap_exposure = [1.14,1.14,1.10,1.21,1.01][_theme]
	env.glow_enabled = not OS.has_feature("mobile")
	env.glow_intensity = .48 if _theme == 3 else .32
	env.glow_hdr_threshold = .83
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 112.
	env.fog_depth_end = 194.
	env.fog_density = .86
	env.fog_light_color = [Color("9f6871"),Color("263c63"),Color("475b63"),Color("583338"),Color("ffbe85")][_theme]
	env.fog_light_energy = .54
	env.fog_sky_affect = .0
	sky.environment = env
	add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.light_color = [Color("ffbc84"), Color("abd4ef"), Color("e1d4b7"), Color("a5b5d6"), Color("ffce97")][_theme]
	sun.light_energy = [2.32, 1.73, 1.81, 1.48, 2.67][_theme]
	sun.rotation_degrees = Vector3([-31.,-38.,-39.,-39.,-29.][_theme], [-82.,37.,-67.,23.,-52.][_theme], 0.)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = .41
	sun.directional_shadow_max_distance = 151.
	sun.shadow_bias = .022
	sun.shadow_normal_bias = .24
	sun.shadow_opacity = .84
	sun.shadow_blur = 1.46
	add_child(sun)
	_world=env
	_sun=sun
	if _options:graphic_options(_options,_quality)

# 木作、旗布、草石按种类各合一批。摆设用世界坐标，所有朝向绕 Y 轴。
func _place(kind:String, p:Vector2, size:Vector3, turn := .0, lift := .0) -> void:
	if not _batches.has(kind):
		_batches[kind] = []
	var axis := Basis(Vector3.UP, turn).scaled_local(size)
	var frame:=Transform3D(axis,Vector3(p.x,lift,p.y))
	_batches[kind].append(frame)
	if kind in ["Bridge","Culvert","Racks","Bolts","Firepit","Coping"]:
		var bounds:AABB=frame*_library[kind].get_aabb()
		var plot:=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
		_clearings.append(plot)
		# 配石数量远多于桥。按四米一格登记，草丛只需查询所在格。
		var lo:=Vector2i(((plot.position-Vector2.ONE*1.3)*.25).floor())
		var hi:=Vector2i(((plot.end+Vector2.ONE*1.3)*.25).floor())
		for j in range(lo.y,hi.y+1):
			for i in range(lo.x,hi.x+1):
				var key:=Vector2i(i,j)
				if not _solid_bins.has(key):_solid_bins[key]=[]
				_solid_bins[key].append(plot)

# 沿下横梁在地面、浅水和甲板共用的遮蔽图上留下接触暗部。
# 只在布景装配后写入，不让树草或玩法种子受水桥的影响。
func _footings()->void:
	for kind:String in ["Racks","Bolts","Bridge","Culvert"]:
		for pose:Transform3D in _batches.get(kind,[]):
			var size:=pose.basis.get_scale()
			var bridge:=kind=="Bridge"
			var half_length:=.89 if bridge else 2.392
			var half_width:=1.046 if bridge else (.706 if kind=="Bolts" else .824)
			if kind=="Culvert":
				var extents:Vector3=_library[kind].get_aabb().size
				half_length=.42*extents.x
				half_width=.42*extents.z
			var lo:=Vector2(pose.origin.x,pose.origin.z)
			var dx:=Vector2(pose.basis.x.x,pose.basis.x.z)*half_length
			var dz:=Vector2(pose.basis.z.x,pose.basis.z.z)*half_width
			var box:=dx.abs()+dz.abs()
			var shade:=.423 if bridge else .79
			_stamp(lo-box,lo+box,.69*minf(size.x,size.z),false,shade)

func _clear_of_iron(p:Vector2,margin:float)->bool:
	var near:Array=_solid_bins.get(Vector2i((p*.25).floor()),[]) if margin<=1.3 else _clearings
	for area:Rect2 in near:
		if area.grow(margin).has_point(p):return false
	return true

func _finish_banks()->void:
	# 两米一块的水平网格只提交一次。交汇点读同一份距离图，既不叠水面也不切断支流。
	for cell:Vector2i in _shoals:
		_place("Shallow",Vector2(cell)*2.+Vector2.ONE,Vector3(2.,1.,2.),.0,SHALLOWS_Y)
	for kind:String in _batches.keys():
		if not (kind in TUFTS or kind in ["Stone","Grass","Sward","Fern"] or kind.begins_with("Scatter")):continue
		var clean:=[]
		for pose:Transform3D in _batches[kind]:
			var p:=Vector2(pose.origin.x,pose.origin.z)
			var margin:=.16 if kind.begins_with("Scatter") else .38
			if not _clear_of_iron(p,margin):continue
			var at:=Vector2i((p-MAP_ORIGIN)*DENSITY)
			if Rect2i(0,0,WIDTH,HEIGHT).has_point(at):
				var depth:=_field.get_pixelv(at).b
				if depth>(.86 if kind in TUFTS and kind!="GrassEdge" else .63):continue
			clean.append(pose)
		if clean:_batches[kind]=clean
		else:_batches.erase(kind)

func _sway_boats()->void:
	# 沿用大地图船只的起伏和横摇，缆绳系住的船只幅度较小。每次从锚点重算，以免漂移。
	var wind:=.45 if _theme==3 else .187
	for boat in _boats:
		var hull:Transform3D=boat[2]
		var phase:float=1.483*_time+boat[3]
		hull.origin.y+=(.019+wind*.058)*sin(phase)
		hull=hull.rotated_local(Vector3.RIGHT,.009*sin(phase*1.263))
		hull=hull.rotated_local(Vector3.BACK,(.012+.03*wind)*cos(phase))
		boat[0].set_instance_transform(boat[1],hull)

func _moorings()->void:
	_wakes=null
	if DisplayServer.get_name()=="headless":return
	var count:=0
	for kind in HULLS:count+=_batches.get(kind,[]).size()
	if not count:return
	# 和驻守船队一样，浮沫网格紧贴河面格点。所有泊船合用一批，不给静船添加航迹。
	var media=preload("res://effects/battle/media.gd")
	var sea:=_surface.mesh as PlaneMesh
	var cell:=sea.size.x/(sea.subdivide_width+1.)
	var origin:=Vector2(_surface.position.x,_surface.position.z)-sea.size*.5
	var tile:=PlaneMesh.new()
	tile.size=Vector2.ONE*cell*8.
	tile.subdivide_depth=7
	tile.subdivide_width=7
	var noise:ImageTexture3D=_smoke[0].texture if _smoke else preload("res://chronicle/terrain/signal_fire.gd").make_noise()
	_wakes=media.paint(preload("res://effects/battle/wake.gdshader"),{"eddies":noise,
		"wind":_lake.get_shader_parameter("wind"),"night":_lake.get_shader_parameter("night"),
		"basin_scale":_lake.get_shader_parameter("wave_scale"),"clock":_time,"air_time":_time})
	_wakes.render_priority=-5
	var layer:MultiMeshInstance3D=media.batch(tile,_wakes,count,true)
	layer.name="Moorings"
	layer.extra_cull_margin=.352
	var i:=0
	for kind in HULLS:
		for frame:Transform3D in _batches.get(kind,[]):
			var p:=Vector2(frame.origin.x,frame.origin.z)
			var anchor:=origin+((p-origin)/cell).round()*cell
			var delta:=p-anchor
			var axis:=Vector2(frame.basis.z.x,frame.basis.z.z)
			var size:float=axis.length()*HULLS[kind]
			axis=axis.normalized()
			layer.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(anchor.x,Shores.WATER,anchor.y)))
			layer.multimesh.set_instance_custom_data(i,Color(delta.x,delta.y,axis.x,axis.y))
			layer.multimesh.set_instance_color(i,Color(.0,.0,.0,size))
			i+=1
	layer.multimesh.visible_instance_count=count
	add_child(layer)

func _flush() -> void:
	for kind:String in _batches:
		var group:Array = _batches[kind]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _library[kind]
		instances.instance_count = group.size()
		for i in group.size():
			instances.set_instance_transform(i, group[i])
			if _wakes and kind in HULLS:
				var p:Vector3=group[i].origin
				_boats.append([instances,i,group[i],.87*p.x-.52*p.z])
		var cluster := MultiMeshInstance3D.new()
		cluster.name = kind
		cluster.multimesh = instances
		cluster.material_override = _shades[kind]
		if kind in ["Deck","Pontoon"]:
			# 顶板与地表同样接收人物和船具的投影，自身不向平面投出斜栅阴影。
			cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif kind.begins_with("Blaze") or kind in ["Light","Shallow"]:
			cluster.extra_cull_margin = 4.
			cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif kind.begins_with("Scatter") or kind in TUFTS or kind in ["Grass", "Sward", "Fern", "Lotus", "Reeds"]:
			cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cluster)
	_batches.clear()

func _earth() -> void:
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://chronicle/trials/scenery.gdshader")
	shader.set_shader_parameter("grain", GRAIN)
	preload("res://chronicle/terrain/ground126.gd").apply(shader)
	shader.set_shader_parameter("thatch", preload("res://materials/earth/thatch.png"))
	shader.set_shader_parameter("track_bed81",preload("res://materials/track81.png"))
	shader.set_shader_parameter("silt", preload("res://materials/earth/silt.png"))
	shader.set_shader_parameter("shale", preload("res://materials/earth/shale.png"))
	var contact:=ImageTexture.create_from_image(_field)
	shader.set_shader_parameter("field",contact)
	if not _shoals.is_empty():
		_shades.Bridge.set_shader_parameter("field",contact)
		_shades.Shallow.set_shader_parameter("field",contact)
		_shades.Shallow.set_shader_parameter("origin",Vector2(position.x,position.z))
	if _theme>=3:
		var floor_material:ShaderMaterial=_shades.Pontoon if _theme==3 else _shades.Deck
		floor_material.set_shader_parameter("field",contact)
		if _theme == 4:
			floor_material.set_shader_parameter("emblem_radius",4.16 if _floor_no == 15 else 3.43)
	shader.set_shader_parameter("season", _theme)
	shader.set_shader_parameter("shift", Vector2(_rng.randf(), _rng.randf()) * 70.)
	if _theme < 3:
		var ground := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(148., 116.)
		plane.subdivide_width = 147
		plane.subdivide_depth = 115
		ground.mesh = plane
		ground.material_override = shader
		ground.position = Vector3(12., 0., 7.)
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ground)
	var hills := MeshInstance3D.new()
	var slopes := PlaneMesh.new()
	slopes.size = Vector2.ONE * 334.
	slopes.subdivide_width = 147
	slopes.subdivide_depth = 147
	var shade := shader.duplicate() as ShaderMaterial
	shade.set_shader_parameter("hills", true)
	hills.mesh = slopes
	hills.material_override = shade
	hills.position = Vector3(12., 0., 7.)
	hills.extra_cull_margin = 14.
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)

# 只更新各段周边的小矩形。路口取最近距离，重叠处不叠色。
func _stamp(a:Vector2, b:Vector2, radius:float, route := false, occlusion:=1.) -> void:
	var lo := ((a.min(b) - MAP_ORIGIN - Vector2.ONE * radius) * DENSITY).floor()
	var hi := ((a.max(b) - MAP_ORIGIN + Vector2.ONE * radius) * DENSITY).ceil()
	for y in range(maxi(0, int(lo.y)), mini(HEIGHT, int(hi.y))):
		for x in range(maxi(0, int(lo.x)), mini(WIDTH, int(hi.x))):
			var p := MAP_ORIGIN + Vector2(x + .5, y + .5) / DENSITY
			var nearest := Geometry2D.get_closest_point_to_segment(p, a, b) if route else p.clamp(a, b)
			var strength := 1. - p.distance_to(nearest) / radius
			if strength <= .0:
				continue
			var value := _field.get_pixel(x, y)
			if route:
				value.r = maxf(value.r, strength)
			else:
				value.g = maxf(value.g, strength * strength * occlusion)
			_field.set_pixel(x, y, value)

# 浅水与水草先画湿土，边缘即使相机倾斜也不露方形贴片。
func _damp(center:Vector2,length:float,width:float,vertical:bool) -> void:
	var reach:=(Vector2.DOWN if vertical else Vector2.RIGHT)*length*.5+Vector2.ONE*(width*.78+.48)
	if vertical and is_equal_approx(center.x,Shores.WEST):reach.x+=Shores.WEST_BOW
	if vertical and is_equal_approx(center.x,Shores.EAST):reach.x+=Shores.EAST_BOW
	var lo:=Vector2i(((center-reach-MAP_ORIGIN)*DENSITY).floor())
	var hi:=Vector2i(((center+reach-MAP_ORIGIN)*DENSITY).ceil())
	for y in range(maxi(0,lo.y),mini(HEIGHT,hi.y)):
		for x in range(maxi(0,lo.x),mini(WIDTH,hi.x)):
			var p:=MAP_ORIGIN+Vector2(x+.5,y+.5)/DENSITY-center
			var along:=-p.y if vertical else p.x
			var a:=clampf(along,-length*.5,length*.5)
			var r:=p.x if vertical else p.y
			var d:=Vector2(along-a,r-Shores.bend(a,center.x,vertical)).length()
			var addition:=1.-smoothstep(.066*width,.736*width,d)
			if addition<=.002:continue
			var c:=_field.get_pixel(x,y)
			c.a=lerpf(c.a,1. if vertical else .0,addition/(addition+c.b))
			# 与主河相接的丁字口也保留圆润的滩角。
			c.b=minf(1.,maxf(c.b,addition)+.105*minf(c.b,addition)*(1.-smoothstep(.0,.41,absf(c.b-addition))))
			_field.set_pixel(x,y,c)
			_shoals[Vector2i(((p+center)*.5).floor())]=true

func _open(p:Vector2, threshold := .31) -> bool:
	var at := Vector2i((p - MAP_ORIGIN) * DENSITY)
	var cover := _field.get_pixel(clampi(at.x, 0, WIDTH - 1), clampi(at.y, 0, HEIGHT - 1))
	return cover.r < threshold and cover.g < .15

func _obstacle(area:Rect2) -> void:
	if not area.has_area():
		return
	_stamp(area.position, area.end, .48)
	var perimeter := not Rect2(.0,.0,24.,15.).has_point(area.get_center())
	if perimeter:
		var p := area.get_center()
		if p.x<=-19. or p.x>43.:
			var turn := PI if p.x > 43. else .0
			var height := .52 if _theme != 2 else .4
			_place("Standard",p,Vector3.ONE*.574,turn,height)
			_place("Pennant",p,Vector3.ONE*.572,turn,height+1.783)
		elif p.x>=-15. and _theme != 1:
			_place("LampPair",p,Vector3.ONE*.71,.0,.741)
	if _floor_no == 15 and Rect2(0.,0.,24.,15.).has_point(area.get_center()):
		_place("Bollard",area.get_center(),Vector3(area.size.x/1.46,1.,area.size.y/1.36))
		return
	# 同一处真实货垛，从快活林的初生菌簇变成帅旗后的成菇。终战只剩断柄。
	var post:=area.get_center()
	if absf(post.x+16.)<.04 and post.y<6. and _floor_no in [1,8,13,15]:
		var style:String={1:"FirstRain",8:"HighCap",13:"HighCap",15:"Picked"}[_floor_no]
		_place("Hamper",post,Vector3(1.076,.96,1.13))
		var height:float={1:1.19,8:.692,13:1.,15:.938}[_floor_no]
		_place(style,post,Vector3.ONE*height,.39+_floor_no*.153,.291)
		if _floor_no==13:
			var flag:=post+Vector2(-1.12,-.94)
			_place("Standard",flag,Vector3.ONE*1.28)
			_place("Pennant",flag,Vector3.ONE*1.29,.0,3.99)
		return
	var vertical := area.size.y > area.size.x
	var along := Vector2.DOWN if vertical else Vector2.RIGHT
	var cross_axis := Vector2.RIGHT if vertical else Vector2.DOWN
	var span := area.size.dot(along)
	var depth := area.size.dot(cross_axis)
	var across := maxi(1, roundi(depth / 1.44))
	var count := maxi(1, roundi(span / (2.45 if _theme == 1 else 1.49)))
	var w := span / count
	var d := depth / across
	var yaw := PI / 2. if vertical else .0
	var idx:=absi(hash([area.position,area.size,_floor_no]))
	for i in count:
		for j in across:
			var p := area.position + along * w * (i + .5) + cross_axis * d * (j + .5)
			var draw := (idx+3*i+5*j)%11
			var theta := yaw+(.0 if draw%2==1 else PI)
			match _theme:
				0:
					var merchandise:String=["Wine","Bales","Stores","Wine","Crates","Wine","BeamCart","Wine","Bales","Stores","Wine"][draw]
					_place(merchandise,p,Vector3(w/1.97,.81+.051*(idx%4),d/1.24),theta)
				1:
					if draw in [0,3,8]:
						_place("BeamCart" if draw==8 else "Stores",p,Vector3(w/2.12,.91,d/1.3),theta)
					else:_place("Barrier",p,Vector3(w/3.74,.59+.05*(idx%3),d/1.58),theta)
				2:
					if draw%3==1:_place("Powder" if draw<7 else "Crates",p,Vector3(w/1.97,.89,d/1.25),theta)
					else:_place("Masonry",p,Vector3(w/2.,.36,d/1.94),theta)
				3,4:
					# 舷边障碍物必须覆盖碰撞范围。把同一批货分组装载，中间留一道捆绳的窄缝。
					var batch: Array = [
						["Stores","Bales","Stores","BeamCart"],["Crates","Powder","Powder","Bales"],
						["BeamCart","Bales","Crates","Stores"],["Powder","Crates","Bales","Crates"]
					][posmod(int(round(post.x*2.))+(_floor_no*3)+int(post.y>7.5),4)]
					var supplies:String=batch[(i+2*j+idx%4)%4] if count>1 else ["Crates","Powder","Bales","Crates","Stores","Powder","Crates","BeamCart","Stores","Crates","Powder"][draw]
					var lean:=.036*sin(2.74*i+idx%29)
					var lift:=.78+.08*((i+idx)%4)
					_place(supplies,p+cross_axis*.038*sin(idx%13+i),Vector3(w/2.043,lift,d/1.29),theta+lean)

# 炉篦、弩槽与排枪孔都压在脚圈下方。预警和发作时间由关卡单独绘制。
func _lantern() -> ArrayMesh:
	var kit := Atelier.new()
	kit.turn(Vector3.ZERO, [[-.09,.21],[.21,.21],[.27,.11]], Color("807665"), kit.STONE, 8)
	kit.turn(Vector3.ZERO, [[.18,.068],[1.87,.047],[1.94,.01]], kit.RED, kit.WOOD)
	kit.block(Vector3(.15, 1.812, 0.), Vector3(.74,.078,.078), kit.ELM)
	kit.beam(Vector3(0., 1.478, 0.), Vector3(.266, 1.82, 0.), .059, .059, kit.GILT)
	kit._lantern(Vector3(.394,1.389,0.))
	return kit.finish()

func _glow(p:Vector2, height:float, fire := false) -> void:
	if _lamps >= 8:
		return
	_lamps += 1
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ff651d") if fire else Color("ff9b4d")
	lamp.light_energy = 3.35
	lamp.omni_range = 6.84 if fire else 4.47
	lamp.omni_attenuation = 1.42
	lamp.position = Vector3(p.x, height, p.y)
	add_child(lamp)
	if fire:_fire_lights.append(lamp)

func _prop(kind:String, p:Vector2, k:float, yaw:float) -> void:
	var size := Vector3.ONE * k
	match kind:
		"gate":
			if _theme >= 3:return
			if _floor_no == 1 or (_floor_no in [2,8] and _route == 1):
				var exit := Vector2(22.55 if _floor_no == 8 else 22.6,7.5)
				_place("Passage",exit,Vector3.ONE)
				for side:float in [-1.,1.]:
					var center := exit+Vector2(.0,side*2.14)
					_place("Pennant",center,Vector3.ONE*.865,.0,2.19)
					_glow(center,1.25)
					_stamp(center,center,.42)
				return
			_place("Gate", p, size * .276, yaw + .17)
			_glow(p, .89 * k)
		"flag":
			_place("Standard", p, size * .57, yaw)
			_place("Pennant", p, size * .612, yaw, 1.781 * k)
		"tree":
			var species:String = ["Maple", "Pine", "Bamboo", "Willow", "Pine"][_theme]
			_place(species, p, size * .53, yaw, -.02)
		"rock":
			_place("Crag", p, size * .59, yaw)
		"lamp":
			_place("Lantern", p, size, yaw)
			_glow(p + Vector2.RIGHT.rotated(-yaw) * .394 * k, 1.39 * k)
		"tent":
			_place("Tent", p, size * .49, yaw)
		"fire":
			_place("Firepit", p, size * Vector3(1.56,1.,1.56), yaw)
		"spears":
			_place("Racks", p, size, yaw)
		"crossbow":
			_place("Bolts", p, size, yaw + PI / 2.)
		_:
			return
	var radius:float = {"gate":1.55, "rock":1.14, "tent":1.68,"fire":3.41}.get(kind, .66)
	_stamp(p, p, radius * k)

func _litter() -> void:
	var leaves:Array = [
		["Ginkgo","Maple","Maple"], ["Needle","Twig","Pebble"], ["Tile","Pebble","Ginkgo"], ["Twig","Pebble","Needle"]
	][_theme]
	for i in (294 if _theme == 2 else 576):
		var hub := Vector2(_rng.randf_range(-24.5, 48.5), _rng.randf_range(-12., 27.))
		var edge := not Rect2(-22., -10., 68., 35.).has_point(hub)
		var density := _rng.randi_range(3, 7) if edge else _rng.randi_range(1, 4)
		for j in density:
			var p := hub + Vector2(_rng.randfn(.0, .36), _rng.randfn(.0, .24))
			var scale_factor := _rng.randf_range(.55, 1.16)
			var turn := _rng.randf() * TAU
			if _theme == 1 and _open(p) and _rng.randf() < .62:
				var grass := "Sward" if edge else "Grass"
				_place(grass, p, Vector3.ONE * scale_factor * (1. if edge else .61), turn, -.009)
			else:
				var kind:String = leaves[_rng.randi_range(0, leaves.size() - 1)]
				_place("Scatter" + kind, p, Vector3.ONE * scale_factor, turn)

# 与地面顶点函数用同一个浅滩剖面。关卡只变换东岸位置，深度图按幕缓存。
func _basin() -> void:
	var grid:=Vector2i(151,119)
	var first:=Vector2(-63.,-52.)
	var east:float=[51.,55.,50.,.0,.0][_theme]
	if not _basins.has(east):
		var bed:=Image.create(grid.x,grid.y,false,Image.FORMAT_R8)
		for j in grid.y:
			for i in grid.x:
				var m:=first+Vector2(i,j)
				var depth:float
				if _theme<3:
					var d:=maxf(-15.-m.y,m.x-east)
					var ripple:=.53*sin(m.x*.731+m.y*.318)+.422*cos(m.y*1.19-m.x*.385)
					var bottom:=.98*smoothstep(.12,2.83,d+.56*ripple)+.29*smoothstep(.11,1.66,d)
					depth=bottom/2.5+.34*smoothstep(1.92,8.,d)
				else:
					var d:=maxf(absf(m.x-12.)-37.,absf(m.y-7.5)-20.)
					depth=.206+.619*smoothstep(-.31,7.,d)
				bed.set_pixel(i,j,Color((depth+.3)/1.5,0.,0.))
		_basins[east]=ImageTexture.create_from_image(bed)
	_lake.set_shader_parameter("basin_depth",_basins[east])
	_lake.set_shader_parameter("basin_margin",1.)
	_lake.set_shader_parameter("region",Vector4(global_position.x-62.,global_position.z-51.,148.,116.))

func release_lake()->void:
	if is_instance_valid(_reflection):
		_reflection.release()
		_lake.set_shader_parameter("mirror",null)
		_lake.set_shader_parameter("mirrored",false)
		_reflection.queue_free()
	_reflection=null
	_surface=null

func _reaches_shore(view:Camera3D)->bool:
	var screen:=view.get_viewport().get_visible_rect().size
	var margin:=Rect2(-24.16,-11.82,72.27,38.73) if _theme>=3 else Rect2(-61.,-14.57,[111.,115.,110.][_theme],78.)
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var ray:=view.project_ray_normal(corner*screen)
		if ray.y>-.005:return true
		var m:=view.global_position-global_position
		var hit:=m+ray*((Shores.WATER-m.y)/ray.y)
		if not margin.has_point(Vector2(hit.x,hit.z)):return true
	return false

func reflect_lake(view:Camera3D)->void:
	if not _surface or not _options or not is_instance_valid(view):return
	var requested:bool=(_quality>0 if _options.water==0 else _options.water==1)
	var active:bool=requested and _reaches_shore(view)
	if active and not is_instance_valid(_reflection):
		_reflection=Reflection.new()
		_reflection.name="水岸倒影"
		add_child(_reflection)
		_reflection.setup(view,_surface,_lake)
		_reflection.use_horizon(_world)
		_reflection.configure(832 if _quality>=2 else 568)
	if not is_instance_valid(_reflection):return
	if _reflection.active!=active:
		_reflection.active=active
		_lake.set_shader_parameter("mirrored",active)
	if active or _reflection.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		_reflection.sync(true)

func _marsh() -> void:
	if _options:_basin()
	var water := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2.ONE * 350.
	surface.subdivide_width = 184
	surface.subdivide_depth = 184
	_lake.set_shader_parameter("night", [.65,.98,.73,.98,.22][_theme])
	_lake.set_shader_parameter("wind", .45 if _theme == 3 else .187)
	water.mesh = surface
	water.material_override = _lake
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(12., Shores.WATER, 7.)
	add_child(water)
	_surface=water
	var mobile := OS.has_feature("mobile")
	# 远岸山寨依山而立。按极角错开山头，旋转时没有背板。
	var center := Vector2(12., 7.)
	for i in 23:
		var angle := TAU * i / 23. - .08
		var normal := Vector2.from_angle(angle)
		var line := normal.orthogonal()
		var base := center + normal * _rng.randf_range(65., 78.)
		var h := 4.8 + 3.04 * sin(angle * 3.13) + _rng.randf_range(.1, 1.73)
		var span := Vector3(_rng.randf_range(6.,10.), h, _rng.randf_range(6.,9.))
		_place("Crag", base, span, _rng.randf() * TAU, -1.5)
		_place("Crag", base + line * 5. + normal * 2., span * .81, _rng.randf() * TAU, -1.31)
		var front := center + normal * _rng.randf_range(59.5, 61.25)
		_place("Stone", front - normal * 2.55, Vector3(2.6, 1.96, 2.38), -angle, -.49)
		_place("Crag", front + line * 4.7, Vector3(1.96, 1.16, 1.71), -angle, -.33)
		for j in (2 if mobile else 5):
			var p := front + line * _rng.randf_range(-5.1, -.52) + normal * _rng.randf_range(-.8, 2.87)
			var tree := "Maple" if _theme == 0 and j == 0 else "Pine"
			_place(tree, p, Vector3.ONE * _rng.randf_range(.61, 1.24), _rng.randf() * TAU, -.18)
		if i % 4 == 0:
			_place("Tower" if i % 8 else "House", front + line * 2.82, Vector3.ONE * .81, -.5 * PI - angle, .0)
