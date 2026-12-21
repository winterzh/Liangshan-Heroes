extends RefCounted
## Decoration in the existing Hall coordinate system. The owner, including its
## build, occlusion and destruction states, remains the estate's house node.
const COURT=preload("res://models/courtyard79.glb")
const GARDEN=preload("res://chronicle/terrain/courtyard79.gdshader")
const Standards=preload("res://chronicle/terrain/festival.gd")
const MATERIAL:="Courtyard79"
const JAR:=Vector3(-3.23,0.,3.395)

# Flag masts can be cleared independently by the build overlay. Keep the
# grass under the hall as well, so neither transient state leaves a visible ring.
class Foot extends MeshInstance3D:
	var pole:MeshInstance3D

	func bind(post:MeshInstance3D)->void:
		pole=post
		pole.visibility_changed.connect(sync)
		pole.tree_exiting.connect(hide)
		sync()

	func sync()->void:
		visible=pole.is_visible_in_tree()

static func _garden(chart)->ShaderMaterial:
	if chart.geo.materials.has(MATERIAL):
		return chart.geo.materials[MATERIAL]
	var mat:=ShaderMaterial.new()
	mat.shader=GARDEN
	mat.set_shader_parameter("sight",chart.geo.sight)
	mat.set_shader_parameter("extent",chart.extent)
	mat.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
	# The battle bathymetry clamps every positive height to zero. Share one
	# unquantized height field so a curled leaf can sit within mm of the paving.
	var size:Vector2i=chart.field.size
	var map:=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,chart.field.heights.to_byte_array())
	mat.set_shader_parameter("grade",ImageTexture.create_from_image(map))
	chart.geo.materials[MATERIAL]=mat
	chart.sightlines.apply(mat)
	# A hall is placed after the region has registered its initial materials.
	if chart.clouds.field:chart.clouds._link(mat)
	return mat

static func _masts(root:Node3D,chart,mesh:Mesh,mat:ShaderMaterial)->void:
	if not chart.settlement.defense:return
	var flags:Standards=chart.settlement.defense.standards
	if not flags:return
	var here:=root.global_position
	var offset:Vector2=chart.field.center(flags.hall)-Vector2(here.x,here.z)
	if offset.length_squared()>2.01:return
	for i in range(1,Standards.IDS.size()):
		var key:String=Standards.IDS[i]
		if not flags.anchors.has(key):continue
		var loc:Vector3=flags.anchors[key].world
		for pole in flags.poles:
			if not pole.global_position.is_equal_approx(loc):continue
			var foot:=Foot.new()
			foot.name=key
			foot.mesh=mesh
			foot.material_override=mat
			root.add_child(foot)
			foot.global_transform=pole.global_transform
			foot.rotate_y(.72 if i==1 else -1.35)
			foot.bind(pole)
			break

static func mount(house:MeshInstance3D,chart)->void:
	var root:=COURT.instantiate() as Node3D
	root.name="Courtyard79"
	house.add_child(root)
	var mat:=_garden(chart)
	var p:=root.to_global(JAR)
	var lift:float=(chart.ground(Vector2(p.x,p.z))-p.y)/house.scale.y
	for child:MeshInstance3D in root.get_children():
		match child.name:
			&"BannerFoot":
				_masts(root,chart,child.mesh,mat)
				child.free()
			&"VesselStand",&"StillWater":
				child.position.y=lift
				child.material_override=chart.wood if child.name==&"VesselStand" else mat
			&"Shale":
				child.material_override=chart.wood
			&"Eaves":
				child.material_override=mat
				child.extra_cull_margin=.182
