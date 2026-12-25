extends MeshInstance3D
## The importer simplifies tiny disconnected parts by dropping entire blades.
## Keep the 4,842 petioles. Only the small teeth and bark rings change at range.
const Crown=preload("res://scripts/crown77.gd")
const PATH:="res://models/command_maple87.glb"
var full:Mesh
var distant:Mesh
var far_view:=false
var seen:=false
var initial_bounds:AABB
var initial_margin:float
var initial_bias:float

func observe(eye:Vector3,low:bool)->void:
	if not low:
		# A preset change may arrive mid-fade, including during a wheel
		# reversal. Return the exact full-grade bounds to both passes.
		if seen:
			seen=false
			far_view=false
			Crown.swap(self,full,initial_bias,true,false)
			custom_aabb=initial_bounds
			extra_cull_margin=initial_margin
			if has_meta(Crown.CASTER):get_meta(Crown.CASTER).refresh()
		return
	if not distant:
		if not ResourceLoader.exists(PATH):return
		var scene:=load(PATH) as PackedScene
		if not scene:return
		var model:=scene.instantiate()
		var tree:=model as MeshInstance3D
		if not tree:tree=model.find_child("CommandMaple",true,false) as MeshInstance3D
		if tree:distant=tree.mesh
		model.free()
		if not distant:return
		full=mesh
	if not seen:
		initial_bounds=custom_aabb
		initial_margin=extra_cull_margin
		initial_bias=lod_bias
	var reach:=21. if far_view else 25.
	var next:=eye.distance_squared_to(global_position+Vector3.UP*3.6)>reach*reach
	if next!=far_view:
		far_view=next
		Crown.swap(self,distant if next else full,initial_bias,not next,seen)
	seen=true
