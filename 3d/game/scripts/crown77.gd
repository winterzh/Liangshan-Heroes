extends Node3D
## During a zoom, let the two opaque crowns take complementary samples.
## The parent remains the real MultiMesh, including any live foundation edits.
## No additional instances or processing once the brief hand-off is over.
const PARAM:=&"crown_mix"
const CUTOUT:=&"_cutout81"
static var transition_stamp:=0
var settled_material:Material
const LINK:=&"_crown_pass"
const CASTER:=&"_cast87"
const PLACEMENT:=&"_crown_layout"
const SPAN:=.202
var surface:GeometryInstance3D
var other:GeometryInstance3D
var toward_near:=false
var share:=.0
var first_near:=false
var temporal:=false
var warmup:=false
var complete_frame:=false

class Layout:
	var poses:Array
	var parallel:MultiMesh

	func apply(index:int,t:Transform3D)->void:
		poses[index]=t
		if parallel:parallel.set_instance_transform(index,t)

static func register(batch:MultiMesh,transforms:Array)->void:
	var map:=Layout.new()
	map.poses=transforms.duplicate()
	batch.set_meta(PLACEMENT,map)

static func enclose(node:GeometryInstance3D,basic:Mesh,detailed:Mesh,poses:Array=[])->void:
	if not basic or not detailed:return
	# Use local poses already recorded by the map. No MultiMesh readback,
	# no second high-detail instance and no change to the harvest footprint.
	var shape:=basic.get_aabb().merge(detailed.get_aabb())
	var bounds:=shape
	for i in poses.size():
		var pose:Transform3D=poses[i]
		var tree_box:=pose*shape
		bounds=tree_box if i==0 else bounds.merge(tree_box)
	if node.custom_aabb.has_volume():bounds=bounds.merge(node.custom_aabb)
	node.custom_aabb=bounds
	# Match the existing forest wind margin on single harvest trees too.
	node.extra_cull_margin=maxf(node.extra_cull_margin,1.4)

static func cover(batch:MultiMesh,index:int,t:Transform3D)->void:
	if batch.has_meta(PLACEMENT):batch.get_meta(PLACEMENT).apply(index,t)

static func display(layer:GeometryInstance3D,mesh:Mesh,bias:float)->void:
	if layer is MultiMeshInstance3D:layer.multimesh.mesh=mesh
	else:layer.mesh=mesh
	layer.lod_bias=bias
	if layer.has_meta(CASTER):layer.get_meta(CASTER).refresh()

static func swap(parent:GeometryInstance3D,mesh:Mesh,bias:float,enter:bool,enabled:bool)->void:
	if parent is MeshInstance3D and not parent.custom_aabb.has_volume():
		enclose(parent,parent.mesh,mesh)
	var fade=parent.get_meta(LINK) if parent.has_meta(LINK) else null
	if not enabled or not parent.is_visible_in_tree():
		if fade:fade.finish()
		display(parent,mesh,bias)
		return
	if not fade:
		fade=new()
		# Restore the cutout shader before the first paired submission.
		if parent.has_meta(CUTOUT):
			transition_stamp+=1
			fade.settled_material=parent.material_override
			parent.material_override=parent.get_meta(CUTOUT)
		fade.initialize(parent,enter,mesh,bias)
	# A wheel reversal puts the old surface back in charge without replacing
	# either transform buffer or resetting the fraction that was on screen.
	if fade.toward_near!=enter:fade.complete_frame=false
	fade.toward_near=enter
	fade._send()

func initialize(parent:GeometryInstance3D,enter:bool,mesh:Mesh,bias:float)->void:
	# Camera zoom may continue while the simulation is paused.
	process_mode=Node.PROCESS_MODE_ALWAYS
	surface=parent
	first_near=not enter
	var view:=parent.get_viewport()
	temporal=view.use_taa or view.scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2
	warmup=temporal or parent.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	share=.0001 if enter else .9999
	if parent is MultiMeshInstance3D:
		var batch:MultiMesh=parent.multimesh
		var map:Layout=batch.get_meta(PLACEMENT)
		var layer:=MultiMeshInstance3D.new()
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.instance_count=map.poses.size()
		multi.visible_instance_count=batch.visible_instance_count
		for i in map.poses.size():multi.set_instance_transform(i,map.poses[i])
		layer.multimesh=multi
		map.parallel=multi
		other=layer
	else:
		other=MeshInstance3D.new()
	# Enter the render world with a complete mesh and identical culling
	# bounds. Otherwise a shadow pass can see a zero-sized incoming batch.
	display(other,mesh,bias)
	other.layers=surface.layers
	other.cast_shadow=surface.cast_shadow
	other.material_override=surface.material_override
	other.custom_aabb=surface.custom_aabb
	other.extra_cull_margin=surface.extra_cull_margin
	# Both submissions must have the same visibility boundaries and shadow
	# settings even when a scenario tree has its own distance limits.
	other.visibility_range_begin=surface.visibility_range_begin
	other.visibility_range_end=surface.visibility_range_end
	other.visibility_range_begin_margin=surface.visibility_range_begin_margin
	other.visibility_range_end_margin=surface.visibility_range_end_margin
	other.visibility_range_fade_mode=surface.visibility_range_fade_mode
	other.ignore_occlusion_culling=surface.ignore_occlusion_culling
	add_child(other)
	parent.set_meta(LINK,self)
	if parent.has_meta(CASTER):parent.get_meta(CASTER).restore()
	parent.add_child(self)

func _send()->void:
	# Ease both ends even without temporal reconstruction. Never send 0
	# during a hand-off: that is the material's single-mesh sentinel.
	var weight:=clampf(smoothstep(.0,1.,share),.0001,.9999)
	var fraction:=weight if first_near else -weight
	surface.set_instance_shader_parameter(PARAM,fraction)
	other.set_instance_shader_parameter(PARAM,-fraction)

func _process(delta:float)->void:
	# The new pass needs one completed frame of motion history before its
	# fragments contribute to temporal reconstruction. Keep the original
	# instance and its motion vectors intact until the hand-off is over.
	if warmup:
		warmup=false
		return
	share=move_toward(share,1. if toward_near else .0,minf(.25,delta/SPAN))
	if share<=.0 or share>=1.:
		if first_near!=toward_near:
			# Submit the final weight to all shadow views for a full frame
			# before transferring the mesh to the original instance.
			if not complete_frame:
				complete_frame=true
				_send()
				return
			if other is MultiMeshInstance3D:display(surface,other.multimesh.mesh,other.lod_bias)
			else:display(surface,other.mesh,other.lod_bias)
		finish()
	else:_send()

func _unlink()->void:
	if not is_instance_valid(surface) or not surface.has_meta(LINK) or surface.get_meta(LINK)!=self:return
	surface.set_instance_shader_parameter(PARAM,null)
	surface.remove_meta(LINK)
	if surface.has_meta(CASTER):surface.get_meta(CASTER).refresh()
	if surface.has_meta(CUTOUT):
		# The hand-off can finish on a paused frame, without a new stage
		# tick. Reapply the last safe single-pass choice immediately.
		if settled_material:surface.material_override=settled_material
		transition_stamp+=1
	if surface is MultiMeshInstance3D and surface.multimesh and surface.multimesh.has_meta(PLACEMENT):
		surface.multimesh.get_meta(PLACEMENT).parallel=null

func finish()->void:
	hide()
	set_process(false)
	_unlink()
	queue_free()

func _exit_tree()->void:
	_unlink()
