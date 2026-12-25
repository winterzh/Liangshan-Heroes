extends RefCounted
## Partition large, immutable groves so the renderer can reject batches per
## direct view, reflected view and shadow cascade. Never hide by main frustum.
## This is deliberately not used on editable or harvestable plots.
const Crown=preload("res://scripts/crown77.gd")
const Canopy=preload("res://scripts/canopy.gd")
var lots:Array[Lot]=[]
var last:=Vector3.INF
var last_view:=Vector3.INF
var pending:=false

class Cell:
	var instance:MultiMeshInstance3D
	var bounds:AABB

class Lot:
	var whole:MultiMeshInstance3D
	var bounds:AABB
	var base:Mesh
	var cells:Array[Cell]=[]
	var parts:Node3D
	var near_range:=0.
	var trees:Canopy.Cluster
	var grass:=false
	var divided:=false

	func make(parent:MultiMeshInstance3D,kind:String,span:float,portrait:bool)->bool:
		var old:=parent.multimesh
		var groups:={}
		for i in old.instance_count:
			var tf:=old.get_instance_transform(i)
			var key:=Vector2i(floori(tf.origin.x/span),floori(tf.origin.z/span))
			if not groups.has(key):groups[key]=[]
			groups[key].append(tf)
		if groups.size()<2:return false
		whole=parent
		grass=kind=="Grass"
		# Rejoin before the detailed mesh, shadow or crown fade can start.
		if not portrait:near_range=11. if kind in ["Grass","Reeds"] else 20.
		base=old.mesh
		bounds=parent.global_transform*parent.get_aabb().grow(parent.extra_cull_margin)
		parts=Node3D.new()
		parts.name=String(parent.name)+"_Cells"
		parts.hide()
		parent.get_parent().add_child(parts)
		for transforms:Array in groups.values():
			var part:=MultiMesh.new()
			part.transform_format=MultiMesh.TRANSFORM_3D
			part.mesh=base
			part.instance_count=transforms.size()
			for i in transforms.size():part.set_instance_transform(i,transforms[i])
			var branch:=MultiMeshInstance3D.new()
			branch.multimesh=part
			branch.material_override=parent.material_override
			branch.cast_shadow=parent.cast_shadow
			branch.layers=parent.layers
			branch.extra_cull_margin=parent.extra_cull_margin
			branch.transform=parent.transform
			parts.add_child(branch)
			var cell:=Cell.new()
			cell.instance=branch
			cell.bounds=branch.global_transform*branch.get_aabb().grow(branch.extra_cull_margin)
			cells.append(cell)
		return true

	func use_cells(on:bool)->void:
		if divided==on:return
		divided=on
		whole.visible=not on
		parts.visible=on

	static func distance_to(box:AABB,eye:Vector3)->float:
		return eye.distance_to(eye.clamp(box.position,box.end))

	func update(eye:Vector3,reflection:Vector3,portrait:bool,factor:float,anchor:Vector3)->bool:
		var main_d:=distance_to(bounds,eye)
		var mirror_d:=distance_to(bounds,reflection)
		if not portrait:
			# Let the original batch handle its actual visibility boundary,
			# any close-up LOD and the complete transition between meshes.
			var limit:=whole.visibility_range_end
			# The parent AABB can touch the close-up zone while every tree
			# is still far away. Check the exact stem positions before
			# rejoining. Do it before Canopy.observe can initiate a fade.
			var join:=main_d<near_range
			if trees and factor>0. and main_d>=14.:
				join=trees.eligible(anchor,factor)
			if join or (limit>0. and maxf(eye.distance_to(bounds.get_center()),reflection.distance_to(bounds.get_center()))>=limit-2.):
				use_cells(false)
				return false
			if whole.has_meta(Crown.LINK) or whole.multimesh.mesh!=base:
				use_cells(false)
				return true
		use_cells(true)
		if grass:return false # Paired meadow meshes have no imported LODs.
		# Forward+ measures imported LODs from the closest point of the
		# transformed AABB. Keep at least the old projected detail for BOTH
		# cameras. On the portrait screen only the mirror uses imported LODs.
		for cell in cells:
			var ratio:=maxf(1.,distance_to(cell.bounds,reflection)/maxf(mirror_d,.0001))
			if not portrait:ratio=maxf(ratio,distance_to(cell.bounds,eye)/maxf(main_d,.0001))
			var bias:=whole.lod_bias*ratio
			# Never round a required increase down. At long distances the
			# symmetric epsilon can otherwise put one cell across an LOD cut.
			var current:=cell.instance.lod_bias
			if current<bias or not is_equal_approx(current,bias):
				cell.instance.lod_bias=bias*1.0000002
				if cell.instance.has_meta(Crown.CASTER):
					var caster=cell.instance.get_meta(Crown.CASTER)
					if caster.active:RenderingServer.instance_geometry_set_lod_bias(caster.shadow,cell.instance.lod_bias)
		return false

func partition(land:Node3D,portrait:=true)->void:
	var kinds:=["Pine","Crag"] if portrait else ["Pine","Maple","Willow","Bamboo","Grass","Reeds"]
	var stands:={}
	var canopy:Canopy=land.get("canopy") if not portrait else null
	if canopy:
		for row in canopy.buckets.values():
			for cluster:Canopy.Cluster in row:
				if not cluster.herb:stands[cluster.node]=cluster
	for node in land.get_children():
		if not node is MultiMeshInstance3D or not node.visible:continue
		var kind:=String(node.name).get_slice("_",0)
		if kind not in kinds:continue
		var mesh:MultiMesh=node.multimesh
		if not mesh or mesh.use_colors or mesh.use_custom_data or mesh.visible_instance_count!=-1:continue
		if mesh.instance_count<(10 if portrait else (36 if kind=="Grass" else 6)):continue
		var lot:=Lot.new()
		if lot.make(node,kind,9. if portrait else (7. if kind in ["Grass","Reeds"] else 4.),portrait):
			lot.trees=stands.get(node)
			lots.append(lot)

func reset()->void:
	for lot in lots:lot.use_cells(false)
	last=Vector3.INF
	last_view=Vector3.INF

func observe(cam:Camera3D,water_level:float,portrait:=true,factor:=.0)->void:
	# The exercise mirror uses the unshifted camera. The main view
	# also has a transient lens offset when a strike shakes the camera.
	var anchor:=cam.global_position
	var eye:=anchor if portrait else cam.get_camera_transform().origin
	if anchor==last and eye==last_view and not pending:return
	last=anchor
	last_view=eye
	var reflection:=anchor
	reflection.y=2.*water_level-anchor.y
	pending=false
	for lot in lots:
		if lot.update(eye,reflection,portrait,factor,anchor):pending=true
