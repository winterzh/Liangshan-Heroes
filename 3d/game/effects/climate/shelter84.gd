extends RefCounted
## World-space shelter for rain. Only observed roof footprints enter the height mask.
## A reveal, rebuild, or demolition invalidates the mask. Camera motion never does.
const STATIC := ["House","Tavern","Hall","Gate","GaolGate","Tower","Barracks","Warehouse",
	"Shrine","Depot","Tent","Bridge","Pavilion","DamingGate","Granary","Inn","Smithy","Mill"]
const TEXELS := 2.
var texture: ImageTexture
var static_roofs: Array[Array] = []
var atlas: Image
var extent := Vector2.ONE
var latest := -1
var updates := 0
var dynamic_count := 0

func setup(metres: Vector2, village: Node, receivers: Array) -> void:
	extent = metres
	var wh := Vector2i((metres * TEXELS).ceil())
	atlas = Image.create(wh.x, wh.y, false, Image.FORMAT_R8)
	# Index once by mesh asset. Automatically named sibling nodes may have no useful node name.
	var recorded := {}
	var meshes := village.find_children("*","MeshInstance3D",true,false)
	for node: MeshInstance3D in meshes:
		if node.mesh and (String(node.name) in STATIC or node.mesh.resource_name in STATIC):
			recorded[node.mesh] = true
	for node: MeshInstance3D in meshes:
		if node.mesh and recorded.has(node.mesh):
			static_roofs.append(_roof(node))
	_rebuild([])
	texture = ImageTexture.create_from_image(atlas)
	for mat: ShaderMaterial in receivers:
		if mat:
			mat.set_shader_parameter("rooftops", texture)

func _roof(node: MeshInstance3D) -> Array:
	var bound: AABB = node.global_transform * node.mesh.get_aabb()
	var mid := bound.get_center()
	# Shrink the box to the covered core, so decorative porches do not shelter the street.
	var breadth := maxf(.66, .99 - absf(sin(2.*node.global_rotation.y)) * .32)
	var half := Vector2(bound.size.x, bound.size.z) * breadth * .444
	return [Vector4(mid.x, mid.z, half.x, half.y), bound.position.y + .8 * bound.size.y]

func _rebuild(built: Array[Array]) -> void:
	atlas.fill(Color.BLACK)
	var bounds := Rect2i(0, 0, atlas.get_width(), atlas.get_height())
	var bodies := static_roofs + built
	bodies.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for row: Array in bodies:
		var patch: Vector4 = row[0]
		var centre := Vector2(patch.x,patch.y)
		var half := Vector2(patch.z,patch.w)
		var box := Rect2i(Vector2i(((centre-half)*TEXELS).round()),Vector2i((2.*half*TEXELS).round())).intersection(bounds)
		if box.has_area(): atlas.fill_rect(box, Color((float(row[1])+16.)/64., 0., 0.))
	dynamic_count = built.size()
	updates += 1

func buildings(foundations, sites: Dictionary) -> void:
	if latest == foundations.uploads: return
	latest = foundations.uploads
	var result: Array[Array] = []
	for serial: int in foundations.registered:
		var row: Dictionary = foundations.registered[serial]
		if row.grade != 2 or not sites.has(serial): continue
		var site = sites[serial]
		if not is_instance_valid(site) or site.natural or not site.house or not site.house.mesh: continue
		if site.key in ["wall","stone_wall","fence","palisade","wood_wall","wall_corner"]: continue
		result.append(_roof(site.house))
	_rebuild(result)
	texture.update(atlas)
