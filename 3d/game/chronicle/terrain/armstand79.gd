extends RefCounted
## Optional dressing on the east side of the hall. The parent house already
## governs fog, construction, occlusion and the life of the estate.
const RACK=preload("res://models/armstand79.glb")
const FRINGE=preload("res://chronicle/terrain/armstand79.gdshader")
const NAME:="Armstand79"
# Leave the exposed tip clear of the moving training pennant in the front
# view. The outside rails still end inside the blocked square at 4.88 m.
const ANCHOR:=Vector3(4.74,.0,4.88)
const YAW:=-.543

static func _fibre(chart)->ShaderMaterial:
	if chart.geo.materials.has(NAME):return chart.geo.materials[NAME]
	var mat:=ShaderMaterial.new()
	mat.shader=FRINGE
	mat.set_shader_parameter("extent",chart.extent)
	mat.set_shader_parameter("sight",chart.geo.sight)
	chart.geo.materials[NAME]=mat
	chart.sightlines.apply(mat)
	if chart.clouds.field:chart.clouds._link(mat)
	return mat

static func mount(house:MeshInstance3D,chart,enabled:=true)->Node3D:
	var root:=house.get_node_or_null(NAME) as Node3D
	if not root:
		root=RACK.instantiate() as Node3D
		root.name=NAME
		house.add_child(root)
		var p:=house.to_global(ANCHOR)
		var height:float=(chart.ground(Vector2(p.x,p.z))-p.y)/house.scale.y
		root.position=ANCHOR+Vector3.UP*height
		root.rotation.y=YAW
		for piece:MeshInstance3D in root.get_children():
			if piece.name==&"Horsehair":
				piece.material_override=_fibre(chart)
				piece.extra_cull_margin=.083
			else:
				piece.material_override=chart.wood
	root.visible=enabled
	return root
