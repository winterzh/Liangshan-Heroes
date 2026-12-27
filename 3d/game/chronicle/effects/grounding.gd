extends MultiMeshInstance3D
## A single terrain-conforming batch. The wide contact term is independent of
## sunlight. At low angles the two ankles add a shorter, height-sensitive term.
## All data come from the actual visible interpolated figures, never fog data.
const Figure=preload("res://chronicle/figure.gd")
const MATERIAL=preload("res://chronicle/effects/grounding.gdshader")
const GROUND=preload("res://chronicle/effects/board_ground.gd")
var count:=0
var feet:=0
var eye_position:=Vector3.ZERO

func setup(host)->void:
	name="贴地暗部"
	layers=4
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint:=ShaderMaterial.new()
	paint.shader=MATERIAL
	paint.render_priority=-8
	GROUND.bind_surface(paint,host)
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(2.,2.)
	sheet.subdivide_depth=3
	sheet.subdivide_width=3
	sheet.material=paint
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=sheet
	multimesh.custom_aabb=AABB(Vector3(-20,-30,-20),Vector3(host.battle.map.w*2+40,100,host.battle.map.h*2+40))
	multimesh.instance_count=128
	multimesh.visible_instance_count=0

func begin(camera:Vector3,capacity:int)->void:
	count=0
	feet=0
	eye_position=camera
	# Resizing clears existing transforms. Reserve the whole set before drawing.
	if multimesh.instance_count<capacity*3:
		multimesh.instance_count=nearest_po2(capacity*3)

func finish()->void:
	multimesh.visible_instance_count=count

func _paint(p:Vector3,frame:Basis,width:float,length:float,density:float)->void:
	var size:=Basis(frame.x*width,Vector3.UP,frame.z*length)
	multimesh.set_instance_transform(count,Transform3D(size,p))
	multimesh.set_instance_custom_data(count,Color(density,0,0,1))
	count+=1

func place(model:Figure)->void:
	if not model.visible or model.aboard or not model.body or model.u.is_captive:return
	var p:=model.position
	var frame:=Basis(Vector3.UP,model.heading)
	if model.mounted:
		_paint(p,frame,.85,1.47,.43)
		return
	var close:float=1.-smoothstep(8.,15.,eye_position.distance_to(p))
	var width:=(.7 if model.u.is_hero else .59)*model.scale.x
	_paint(p,frame,width,width*.93,.46-.12*close)
	if close<=.0 or not model.body.rig:return
	var rig:=model.body.rig
	var rest:=rig.global_transform
	for key in [&"Foot.L",&"Foot.R"]:
		var joint:=rig.find_bone(key)
		if joint<0:continue
		var ankle:Vector3=rest*rig.get_bone_global_pose(joint).origin
		var contact:float=1.-smoothstep(.105,.31,ankle.y-p.y)
		if contact<=.001:continue
		_paint(ankle+frame.z*.067,frame,.178,.279,.65*close*contact)
		feet+=1
