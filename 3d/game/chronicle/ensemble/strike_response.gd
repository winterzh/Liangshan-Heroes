extends "mengzhou_pose79.gd"
## 只消费已结算的普通攻击。骨架在每次重采样之前还原，脚底、位移、冷却和指令不受影响。
const FLASH=preload("res://chronicle/effects/contact_light.gdshader")
var age:=1.
var strength:=.0
var guarded:=false
var normal:=Vector3.FORWARD
var focused:=false
var _light:ShaderMaterial
var _meshes:Array[MeshInstance3D]=[]
var _overlays:Array[Material]=[]
var _avatar:Node
var _binding:Node

func _detach()->void:
	for i in _meshes.size():
		var part:=_meshes[i]
		if is_instance_valid(part) and part.material_overlay==_light:part.material_overlay=_overlays[i]
	_meshes.clear()
	_overlays.clear()
	_avatar=null
	if _light:_light.next_pass=null

func extinguish()->void:
	restore()
	_detach()
	age=1.

func contact(from:Vector2,power:float,focus:bool,armor:bool,hero:=false)->void:
	# 一名受害者在同一步只显示一次反应。相邻的小兵不能让其持续白屏。
	if hero and not focus and age<.29:return
	if age<.105 and (focused or not focus) and power<=strength+.07:return
	age=.0
	strength=power
	focused=focus
	guarded=armor
	normal=Vector3(from.x,0.,from.y).normalized()

func _glint(f,fade:float)->void:
	if fade<=.001:
		if _avatar:_detach()
		return
	if _avatar!=f.body.avatar:
		_detach()
		_avatar=f.body.avatar
		if not _light:
			_light=ShaderMaterial.new()
			_light.shader=FLASH
			_light.render_priority=7
		for mesh:MeshInstance3D in _avatar.find_children("*","MeshInstance3D",true,false):
			if not mesh.visible or not mesh.mesh:continue
			var previous:=mesh.material_overlay
			if previous:
				if _light.next_pass and previous!=_light.next_pass:continue
				_light.next_pass=previous
			_overlays.append(previous)
			_meshes.append(mesh)
			mesh.material_overlay=_light
	var color:=Color("a3f0ff") if guarded else Color("fff4d6")
	color.a=fade*(.37+.47*strength)*(.95 if focused else .5)*Settings.decoration_density()
	# 群攻时保留受击方衣甲的明暗与识别色，主将挥刀时尤需看清手和兵器。
	if f.u.faction==SagaUnit.FACTION_LIANG and f.u.is_hero:color.a*=.25 if f.u.selected else .37
	elif not focused:color.a*=.64
	_light.set_shader_parameter(&"gleam",color)

func contraction()->float:
	if age>=.256 or guarded:return .0
	return strength*(.025*smoothstep(.0,.042,age)*(1.-smoothstep(.045,.13,age))
		-.01*sin(PI*smoothstep(.11,.256,age)))

func update(f,dt:float,dead:=false)->void:
	if age>=.35:
		if _avatar:_detach()
		return
	if not f.body or not f.is_visible_in_tree():
		extinguish()
		return
	var t:=age
	age+=minf(dt,.1)
	_glint(f,1.-smoothstep(.009,.064+.048*strength,t))
	if dead or guarded or f._slide or f._duel or f._fury or not f.special.is_empty():return
	if not is_instance_valid(f.body.rig) or f.u.in_attack_motion():return
	_use(f.body.rig)
	if _binding!=_rig:
		_binding=_rig
		for bone in ["Spine","Chest","Head","Neck","UpperArm.L","UpperArm.R","Forearm.L","Forearm.R"]:
			if _idx(bone)<0:
				_binding=null
				return
	var factor:=(.60+strength*.72)*(.64 if f.mounted or f.aboard else 1.)
	if f.u.has_meta(&"trial_giant"):factor*=.51
	# 复用快活林拳脚的肩颈、手腕错峰回弹，只按受力方向偏转上身。
	recoil(_rig,"heavy",normal,t*1.45,false,factor)

func load_shoulder(f,lead:float)->void:
	# 起手时送肩、转腰，在刀刃、枪尖对准目标前完全回到武器原曲线。
	if f.mounted or f.aboard or f._duel or f._slide or f._fury:return
	if lead<=.04 or lead>.89 or not f.body or not is_instance_valid(f.body.rig):return
	_use(f.body.rig)
	if _idx("Spine")<0 or _idx("Chest")<0:return
	var weight:=smoothstep(.04,.42,lead)*(1.-smoothstep(.44,.89,lead))
	var heavy:bool=f.u._swing_kind in [SagaUnit.WK.IRON_STAFF,SagaUnit.WK.AXE]
	var turn:=.088 if heavy else (.023 if f.u._swing_kind==SagaUnit.WK.SPEAR else .044)
	_mix=1.
	_roll("Spine",Basis(X,-.053*weight)*Basis(Y,-turn*weight))
	_roll("Chest",Basis(Y,-.54*turn*weight)*Basis(Z,.025*weight))
