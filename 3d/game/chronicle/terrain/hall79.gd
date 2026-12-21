extends RefCounted
## 忠义堂近景细部与 NearHall 共用局部原点、剔除距离、战争迷雾和遮挡。
const ASSET = preload("res://models/hall79.glb")


static func mesh_for_hall()->Mesh:
	var source := ASSET.instantiate()
	var piece := source as MeshInstance3D
	if piece == null:
		piece = source.find_child("HallPatina",true,false) as MeshInstance3D
	assert(piece != null and piece.mesh != null, "HallPatina mesh missing")
	if piece == null or piece.mesh == null:
		source.free()
		return null
	var mesh:=piece.mesh
	source.free()
	return mesh

static func mount(detail:MeshInstance3D, joinery, carvings:Array[MeshInstance3D]) -> void:
	var item:=MeshInstance3D.new()
	item.mesh=mesh_for_hall()
	# 保持原建筑投影，动态调整画质时复用近景构件的登记与释放流程。
	joinery._mount(detail,item,"Hall")
	item.name = "HallPatina"
	item.set_instance_shader_parameter(&"hall_age79",1.)
	# 战损在每个网格上更换旧木材质并设置焦痕，新构件不能只靠父节点隐藏。
	carvings.append(item)
