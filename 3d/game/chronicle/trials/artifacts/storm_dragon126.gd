extends RefCounted
## 取自本作 blender/fauna/long.py 的完整灵兽骨架。电枝钉在上颚与下颚之间，
## 咬合、须摆和二十一节龙脊都由原 Attack 动作采样，退墨只作用于这条龙的材质。
const Forms=preload("res://chronicle/trials/artifacts/storm_forms126.gd")
const INK=preload("res://chronicle/trials/artifacts/storm_ink126.gdshader")
const UP:=Vector3.UP
const DETAIL:=["Near","Field","Far"]
const SPAN:=.656

var body:Node3D
var _arm:Skeleton3D
var _motion:AnimationPlayer
var _ink:ShaderMaterial
var _skins:Array[MeshInstance3D]=[]
var _spine:=PackedInt32Array()
var _head:int
var _jaw:int
var _head_socket:Vector3
var _jaw_socket:Vector3
var _duration:float
var _detail:=-1
var busy:=false

func _init(parent:Node3D)->void:
	var source:=load("res://models/fauna/dragon.glb") as PackedScene
	body=source.instantiate()
	body.hide()
	body.name="墨龙"
	parent.add_child(body)
	_motion=body.find_child("AnimationPlayer",true,false)
	_arm=body.find_child("Skeleton3D",true,false)
	_motion.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_duration=_motion.get_animation("Attack").length
	_head=_arm.find_bone("Head")
	_jaw=_arm.find_bone("Jaw")
	for i in 6:_spine.append(_arm.find_bone("Scale%02d"%(i*4)))
	var center:=_arm.get_bone_global_rest(_head).origin
	_head_socket=_arm.get_bone_global_rest(_head).affine_inverse()*(center+Vector3(0.,-.096,.454))
	_jaw_socket=_arm.get_bone_global_rest(_jaw).affine_inverse()*(center+Vector3(0.,-.156,.428))
	_ink=ShaderMaterial.new()
	_ink.shader=INK
	_ink.set_shader_parameter("grain",Forms.GRAIN)
	for label in DETAIL:
		var skin:MeshInstance3D=body.find_child(label,true,false)
		skin.layers=2
		skin.extra_cull_margin=1.46
		skin.material_override=_ink
		skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skin.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		skin.hide()
		_skins.append(skin)

func enter(detail:int)->void:
	busy=true
	if _detail!=detail:
		for i in _skins.size():_skins[i].visible=i==detail
		_detail=detail
	_motion.play("Attack")

func leave()->void:
	busy=false
	_motion.stop(true)
	body.hide()

func backbone(joint:int)->Vector3:
	return body.transform*_arm.get_bone_global_pose(_spine[joint]).origin

func bite(point:Vector3,along:Vector3,size:float,edge:float,t:float)->Vector3:
	var u:=clampf(t/SPAN,.0,1.)
	var snap:=smoothstep(.0,.24,u)*(1.-smoothstep(.34,.94,u))
	_motion.seek(_duration*(.177+.783*u),true)
	_ink.set_shader_parameter("crest",.16+.84*snap)
	_ink.set_shader_parameter("ebb",smoothstep(.48,1.,u))
	# 先从云脊斜俯，再合颚收势。俯角到达峰值时，离地最低处仍在兵卒肩头之上。
	var dive:=.29+.34*snap-.11*edge
	var forward:=along*cos(dive)-UP*sin(dive)
	var right:=UP.cross(forward).normalized()
	var frame:=Basis(right,forward.cross(right),forward).rotated(forward,.119*sin(u*TAU))
	var jaw:=_arm.get_bone_global_pose(_jaw).origin
	var height:=3.34-.92*snap-.43*edge+.48*smoothstep(.52,.9,u)
	var thrust:=along*(-1.47+1.09*snap)
	var turn:=right*(.36*sin(TAU*u-.25))
	var anchor:=point+thrust+turn+UP*height
	var pose:=frame*size
	body.transform=Transform3D(pose,anchor-pose*jaw)
	if not body.visible:body.show()
	var upper:=_arm.get_bone_global_pose(_head)*_head_socket
	var lower:=_arm.get_bone_global_pose(_jaw)*_jaw_socket
	return body.transform*upper.lerp(lower,.52)
