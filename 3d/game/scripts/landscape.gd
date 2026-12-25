extends Node3D
## Shared, generated environment mesh libraries. Only transient templates are instantiated.
const LEAVES = preload("res://shaders/leaf.gdshader")
const WATER = preload("res://shaders/estuary.gdshader")
const SOFT := {"Reeds":.57,"Grass":.68,"Willow":.09,"Bamboo":.13,"Pine":.045,"PineInk":.045,"Maple":.07,"WillowInk":.09,"MapleInk":.07,"Lotus":.09}
var library := {}
var forest_cells:=false
var canopy:=preload("res://scripts/canopy.gd").new()
var joinery := preload("res://chronicle/terrain/joinery.gd").new()
var batches := {}
var materials := {}
var water_mat: ShaderMaterial
var wind := .0
var terrain_map: Texture2D
var sight: Texture2D
var map_rect := Vector4(0,0,120,120)
var rng := RandomNumberGenerator.new()
var chunk_size := 40.
var draw_stats := {}
var lake: MeshInstance3D
var architecture: ShaderMaterial
var rock_shader: Shader = LEAVES
var patches: Array[MultiMeshInstance3D]=[]

func _ready() -> void:
	rng.seed = 79054
	load_library("nature")

func load_library(key: String) -> void:
	if key=="village":joinery.setup()
	if key=="landmarks/daming":joinery.northern=true
	var source := (load("res://models/%s.glb" % key) as PackedScene).instantiate()
	for item in source.find_children("*","MeshInstance3D",true,false):
		library[String(item.name)] = item.mesh
	source.free()

func water(side: float, height: float, center: Vector2, cell: float = 1.0) -> void:
	lake = MeshInstance3D.new()
	lake.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*side
	plane.subdivide_width = clampi(int(side/cell),32,240)
	plane.subdivide_depth = plane.subdivide_width
	water_mat = ShaderMaterial.new()
	water_mat.shader = WATER
	water_mat.set_shader_parameter("ripples",preload("res://materials/swell.png"))
	water_mat.set_shader_parameter("wave_scale",clampf(cell*1.2,.51,1.))
	if terrain_map:
		water_mat.set_shader_parameter("use_maps",true)
		water_mat.set_shader_parameter("depth_field",terrain_map)
		water_mat.set_shader_parameter("region",map_rect)
	if sight:
		water_mat.set_shader_parameter("sight",sight)
		water_mat.set_shader_parameter("fog_map",true)
	plane.material = water_mat
	lake.mesh = plane
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.position = Vector3(center.x,height,center.y)
	add_child(lake)

func animate_surface(air_time:float,ripple_time:float) -> void:
	if water_mat:
		water_mat.set_shader_parameter("air_time",air_time)
		water_mat.set_shader_parameter("ripple_time",ripple_time)
		if materials.has("Lotus"):materials["Lotus"].set_shader_parameter("current90",ripple_time)
	for mat in materials.values():
		mat.set_shader_parameter("air_time",air_time)

func gust(amount: float, night := 0.,air_time:=0.,rain:=0.,ripple_time:=-1.) -> void:
	wind = amount
	if water_mat:
		water_mat.set_shader_parameter("wind", wind)
		water_mat.set_shader_parameter("night",night)
		water_mat.set_shader_parameter("air_time",air_time)
		water_mat.set_shader_parameter("rain",rain)
		water_mat.set_shader_parameter("ripple_time",ripple_time)
		if materials.has("Lotus"):materials["Lotus"].set_shader_parameter("current90",ripple_time)
	for mat in materials.values():
		mat.set_shader_parameter("wind",wind)
		mat.set_shader_parameter("air_time",air_time)
		mat.set_shader_parameter("rain",rain)

func place(kind: String, p: Vector3, scale_factor := 1.0, rotate_y := 0.0, stretch := Vector3.ONE) -> void:
	# Preserve the original radius around every stem. Small stands stop a
	# single near tree from pulling a whole distant hillside into the draw.
	# Each camera and each shadow split tests the resulting bounds itself.
	var span:=chunk_size
	if forest_cells:
		match kind:
			"Pine","PineInk","Willow","WillowInk","Maple","MapleInk","Bamboo":span=7.75
			"Orchard","Sedge","Bulrush","Reeds":span=13.
	var zone := Vector2i(floori(p.x/span),floori(p.z/span))
	var batch_key := "%s_%d_%d" % [kind,zone.x,zone.y]
	if not batches.has(batch_key):
		batches[batch_key] = [kind,[]]
	var orientation := Basis(Vector3.UP,rotate_y).scaled_local(stretch*scale_factor)
	batches[batch_key][1].append(Transform3D(orientation,p))

func finish(portrait_stage := false) -> void:
	canopy.setup(portrait_stage)
	library.merge(canopy.base_meshes,true)
	# Portraits can swap foliage meshes directly. Fading crowns, sight maps and
	# campaign landmark masks all require the ordinary cutout shader.
	var opaque_stage := portrait_stage and not sight and not canopy.soften and not canopy.blend_active
	for kind:String in canopy.meadow.edges:
		if library.has(kind):library[kind]=canopy.meadow.edges[kind]
	for batch_name in batches:
		var batch: Array = batches[batch_name]
		var kind: String = batch[0]
		var xforms: Array = batch[1]
		assert(library.has(kind),"Missing environment mesh "+kind)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = library[kind]
		multi.instance_count = xforms.size()
		for i in xforms.size():
			multi.set_instance_transform(i,xforms[i])
		var part := MultiMeshInstance3D.new()
		part.name = batch_name
		if Engine.get_main_loop().has_meta(&"bake_valley80"):
			part.set_meta(&"bake_poses80",xforms)
			part.set_meta(&"bake_kind80",kind)
		part.multimesh = multi
		if canopy.meadow.edges.has(kind):
			if not materials.has(kind):
				materials[kind]=canopy.meadow.material(kind,sight,map_rect)
			part.material_override=materials[kind]
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif kind in SOFT or kind in ["Stone","Crag"]:
			if not materials.has(kind):
				var shade := ShaderMaterial.new()
				var source := LEAVES if kind in SOFT else rock_shader
				shade.shader = preload("res://shaders/gallery_leaf.gdshader") if opaque_stage and source == LEAVES else source
				shade.set_shader_parameter("rock",preload("res://materials/granite.png"))
				if source == LEAVES:
					shade.set_shader_parameter("bark",preload("res://materials/heartwood.png"))
					if kind in ["Pine","PineInk"]:
						shade.set_shader_parameter("periderm",preload("res://materials/bark77.png"))
					shade.set_shader_parameter("softness",SOFT.get(kind,0.))
					shade.set_shader_parameter("lilypad",kind=="Lotus")
				shade.set_shader_parameter("region",map_rect)
				if sight:
					shade.set_shader_parameter("sight",sight)
					shade.set_shader_parameter("fog_map",true)
				materials[kind] = shade
			part.material_override = materials[kind]
		elif architecture:
			part.material_override = architecture
		if kind in ["Grass","Reeds","Lotus"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.visibility_range_end = 71.
		if sight:
			part.lod_bias=.54 if kind in SOFT else .72
			if kind in ["Grass","Lotus"]:
				part.visibility_range_end=42.
			elif kind=="Reeds":
				part.visibility_range_end=65.
			patches.append(part)
		part.extra_cull_margin = 1.4
		add_child(part)
		canopy.register(part,kind,xforms)
		joinery.batch(part,kind,xforms)
		draw_stats[kind] = draw_stats.get(kind,0)+xforms.size()
	batches.clear()

func gallery() -> void:
	const GalleryRange = preload("res://scripts/gallery_range77.gd")
	GalleryRange.prepare(self)
	water(150.,-.41,Vector2.ZERO,.53)
	GalleryRange.islands(self)
	for i in 117:
		var a := rng.randf_range(0.,TAU)
		var d := rng.randf_range(1.5,2.03)
		var p := Vector3(cos(a)*d,-.477,sin(a)*d)
		place("Stone",p,rng.randf_range(.32,.72),a)
		if i%2==0:
			place("Grass",p+Vector3.UP*.22,rng.randf_range(.45,1.1),a)
		if i%5==0:
			place("Lotus",p*Vector3(1.68,0.,1.68)+Vector3.DOWN*.419,rng.randf_range(.5,1.),a)
	for p in [Vector3(2.35,-.74,-4.56),Vector3(-5.5,-.65,-3.24),Vector3(-2.66,-.65,4.22)]:
		for i in 12:
			var q: Vector3 = p+Vector3(rng.randf_range(-1.14,1.14),-.19,rng.randf_range(-.9,.9))
			place("Stone",q,rng.randf_range(.61,1.67),rng.randf()*TAU)
			place("Reeds",q+Vector3.UP*.32,rng.randf_range(.54,1.03),rng.randf()*TAU)
	for island in [[Vector3(1.45,-.16,-12.4),"PineInk",1.64,1.45],
			[Vector3(-10.2,-.16,-5.55),"WillowInk",1.07,.36],
			[Vector3(-5.55,-.1,10.41),"MapleInk",.95,-.25]]:
		var origin: Vector3 = island[0]
		if island[1]=="PineInk":
			preload("res://scripts/gallery_pine77.gd").new().plant(self,origin)
		else:
			place(island[1],origin,island[2],island[3])
			place("Stone",origin+Vector3.DOWN*.456,1.82,island[3],Vector3(1.12,.78,1.03))
		for i in 12:
			var offset := Vector3(rng.randf_range(-1.67,1.65),-.72,rng.randf_range(-1.,1.))
			var shore := offset
			if island[1]=="PineInk":
				shore *= Vector3(1.12,1.14,1.17)
			place("Stone",origin+shore,rng.randf_range(1.35,2.38),rng.randf()*TAU)
			place("Reeds",origin+offset*1.72+Vector3.UP*.92,rng.randf_range(.51,1.23),rng.randf()*TAU)
	finish(true)
