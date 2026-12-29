extends RefCounted
## 模型、着装和劳作姿势。坐标、阵营逻辑和动画时钟由调用方管理。

const Catalogue = preload("res://chronicle/ensemble/index.gd")
const Pigments = preload("res://scripts/pigments.gd")
const Field = preload("res://chronicle/ensemble/field.gdshader")
const Burnished = preload("res://chronicle/ensemble/burnished.gdshader")
const MineAccess = preload("res://chronicle/defense/mine_access.gd")
const WEAVE := {
	"Flax": preload("res://models/guard_Flax.png"),
	"Brocade": preload("res://models/gongsun_Brocade.png"),
	"Clouds": preload("res://models/gongsun_Clouds.png"),
}
const ORIGINAL := {
	"gongsun_sheng": "gongsun", "lin_chong": "linchong", "liu_tang": "liutang",
	"gongsun": "gongsun", "linchong": "linchong", "liutang": "liutang",
	"guard": "guard", "imperial": "imperial",
}
const SUFFIXES := ["", "_field", "_far"]
const COLOURS := [Color("25bcb2"), Color("e64b29"), Color("dbbb82")]
# 快活林便装侧带为磨旧的染布。近景织物、战场两档均按同一队色取样。
const STREET_DYES := [Color("498f89"), Color("bb5236"), Color("b5915e")]
const STREET_COATS := ["wu_song_mengzhou","jiang_menshen_fists","shi_en_recovery"]
const PORTRAIT_STUDIES:=["res://materials/lines90_wu.png","res://materials/lines90_jiang.png","res://materials/lines90_shi.png"]
static var _materials := {}
# 人物志连续翻页时不把看过的全部肤质图留在显存。场景内共享同一份材质。
static var _studies91:Dictionary={}

static func identity(key: String, skin: String = "") -> String:
	return Catalogue.COSTUMES.get(key + "/" + skin, key)

static func has_role(key: String, skin: String = "") -> bool:
	var id := identity(key, skin)
	return id in ORIGINAL or id in Catalogue.MEMBERS

## 40 个身体与道具骨骼各档共有。仅独立指骨随模型精度有差异。
static func joint_count(model:String) -> int:
	var id:=model.get_file()
	if id.trim_suffix("_field").trim_suffix("_far") in ["gongsun","gongsun_sheng"]:return 70
	return 70 if id in ["wu_yong","song_jiang","gao_qiu"] else 40

static func model_id(key: String, skin: String, lod: int) -> String:
	var id := identity(key, skin)
	var suffix: String = SUFFIXES[clampi(lod, 0, 2)]
	if id in Catalogue.MEMBERS:
		return "ensemble/" + id + suffix
	return ORIGINAL.get(id, "guard") + suffix

## 只读本步已结算的状态。gold_busy 会写入等待队列，画面层不能调用。
static func work_clip(u, speed: float) -> String:
	if not u.is_worker or u._stun_t > 0.0 or u.garrisoned or u.hp <= 0.0:
		return ""
	# 角色图鉴和离线观察器预载本文件时，战场用到的本地化节点还没有进入场景树。
	var unit = u.get_script()
	if u._state == unit.ST_GATHER:
		var source = u._gather_node
		if MineAccess.can_gather(u, source):
			if source.res_kind == "gold" and source._gold_miner == u:
				return "MineGold"
			if source.res_kind == "wood":
				return "FellTree"
	# 与施工和维修共用建筑外沿、角位和遮挡判定，避免隔墙挥锤或在墙角空手维修。
	elif u._state == unit.ST_BUILD and u.in_build_reach():
		return "Build"
	elif u._state == unit.ST_REPAIR and u.in_repair_reach():
		return "Repair"
	if u._carry_amt > 0.0 and u._state in [unit.ST_RETURN, unit.ST_MOVE, unit.ST_IDLE]:
		if u._carry_kind == "gold":
			return "CarryOre" if speed > 7.5 else "HoldOre"
		if u._carry_kind == "wood":
			return "CarryTimber" if speed > 7.5 else "HoldTimber"
	return ""

static func work_rate(clip: String, speed: float) -> float:
	if clip == "CarryOre" or clip == "CarryTimber":
		# 22 帧负重步态。人物身高按喽啰模型的 0.95 比例折算。
		return clampf(speed * (22.0 / 30.0) / (16.0 * 0.95 * 3.04), 0.47, 1.62)
	return 1.0

static func dress(actor: Node3D, key: String, skin: String, side: int, lod: int) -> void:
	var id := identity(key, skin)
	var member := id in Catalogue.MEMBERS
	if not member and (lod==0 or ORIGINAL.get(id,"") not in ["gongsun","linchong","liutang"]):
		return
	var avatar := actor.get("avatar") as Node3D
	var info: Array = Catalogue.MEMBERS.get(id,[])
	if member:avatar.scale = Vector3.ONE * float(info[0])
	var team := clampi(side, 0, 2)
	var street := id in STREET_COATS
	var badge := team + (4 if street else 0)
	var ink: Color = STREET_DYES[team] if street else COLOURS[team]
	var field := lod > 0
	for part: MeshInstance3D in avatar.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i)
			if field:
				var mesh := part.mesh as ArrayMesh
				var lit := mesh!=null and (mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_TEX_UV2)!=0
				if not member and not lit:continue
				var handle := badge + (8 if lit else 0)
				if handle not in _materials:
					var simplified := ShaderMaterial.new()
					simplified.shader = Burnished if lit else Field
					simplified.set_shader_parameter("livery", ink)
					if lit:
						simplified.set_shader_parameter("linen_sheet",WEAVE.Flax)
						simplified.set_shader_parameter("cloud_sheet",WEAVE.Clouds)
						simplified.set_shader_parameter("piping_sheet",WEAVE.Brocade)
						simplified.set_shader_parameter("weft",Pigments.SPUN)
						simplified.set_shader_parameter("cloud_thread81",Pigments.CLOUD_THREAD)
						simplified.set_shader_parameter("braid_thread81",Pigments.BRAID_THREAD)
					_materials[handle] = simplified
				part.set_surface_override_material(i, _materials[handle])
				continue
			var tag := source.resource_name
			if tag == "Complexion":
				var held:ShaderMaterial=_studies91[id].get_ref() if id in _studies91 else null
				if not held:
					var face := ShaderMaterial.new()
					face.shader = Pigments.FACE
					if street:
						var study:=STREET_COATS.find(id)
						face.set_shader_parameter("study90",study+1)
						face.set_shader_parameter("anatomy90",load(PORTRAIT_STUDIES[study]))
					face.set_shader_parameter("relief", Pigments.SKIN)
					face.set_shader_parameter("pores", Pigments.BODY)
					face.set_shader_parameter("tones", Pigments.TONES)
					face.set_shader_parameter("persona", Pigments.FACES.keys().find(info[1]))
					face.set_shader_parameter("contour", Pigments.FACES[info[1]][1])
					face.set_shader_parameter("age", info[2])
					face.set_shader_parameter("wash", info[3])
					face.set_shader_parameter("shift", (float(info[4]) - 110.0) / 234.0)
					var anchor: Vector4 = Pigments.FACES[info[1]][0]
					anchor.w = float(info[4])
					face.set_shader_parameter("anchor", anchor)
					if not street:Pigments.portrait_detail(face,id)
					held=face
					_studies91[id]=weakref(face)
				part.set_surface_override_material(i,held)
			elif tag == "Incense glow":
				var tone := "glow_" + id
				if tone not in _materials:
					var inlay := source.duplicate() as StandardMaterial3D
					inlay.emission_enabled = true
					inlay.emission = Color("64e6bb") if id == "eidolon" else Color("fb7221")
					inlay.emission_energy_multiplier = 1.34
					_materials[tone] = inlay
				part.set_surface_override_material(i, _materials[tone])
			elif tag == "Livery":
				var mark := "sash_" + str(badge)
				if mark not in _materials:
					var sash := ShaderMaterial.new()
					sash.shader = Pigments.CLOTH
					sash.set_shader_parameter("fabric", 4)
					sash.set_shader_parameter("sash_colour", ink)
					sash.set_shader_parameter("detail", Pigments.TWILL)
					sash.set_shader_parameter("repeat_uv", Vector2(.39, 1.67))
					_materials[mark] = sash
				part.set_surface_override_material(i, _materials[mark])
			elif tag in Pigments.MODES:
				if tag not in _materials:
					var cloth := ShaderMaterial.new()
					cloth.shader = Pigments.LINEN if tag == "Flax" else Pigments.CLOTH
					var typ: int = Pigments.MODES[tag][0]
					cloth.set_shader_parameter("fabric", typ)
					cloth.set_shader_parameter("iron", tag=="Forged iron")
					Pigments.bind_detail(cloth,typ)
					cloth.set_shader_parameter("woven", 0. if tag == "Flax" else 1.)
					cloth.set_shader_parameter("repeat_uv", Pigments.MODES[tag][1])
					if tag in WEAVE:
						cloth.set_shader_parameter("diffuse_map", WEAVE[tag])
					_materials[tag] = cloth
				part.set_surface_override_material(i, _materials[tag])
			elif tag == "Dark eyes":
				var eye_id:=String(tag)+("_"+id if street else "")
				if eye_id not in _materials:
					var eye := ShaderMaterial.new()
					eye.shader = Pigments.EYE
					if street:eye.set_shader_parameter("study90",STREET_COATS.find(id)+1)
					_materials[eye_id] = eye
				part.set_surface_override_material(i, _materials[eye_id])
	if actor.get("eyelids"):actor.eyelids.refit91()

static func seat_height(actor: Node3D) -> float:
	return .851 * (actor.get("avatar") as Node3D).scale.y

## Apply after Actor.advance or Actor.seek. The horse owns travel and saddle height.
static func ride(actor: Node3D, phase: float, pace: float, gallop:=.0, saddle:=Vector3.ZERO, fitted:=false) -> void:
	var rig := actor.get("rig") as Skeleton3D
	if rig == null or actor.get("clip") == "Fall":
		return
	var t := TAU * phase
	var force := clampf(pace, 0., 1.)
	# In a gallop the back lifts once per stride. Absorb part of that
	# travel through the pelvis while the upper body rolls the other way.
	var drive := gallop*(.54+.46*force)
	var lift := .003*sin(t)+.014*force*sin(2.*t-.4)
	lift=lerpf(lift,.006+.008*sin(t-.92)-.32*saddle.y,drive)
	var roll := lerpf(.026*sin(t+.28)*force,saddle.z*.77,drive)
	var hips := rig.find_bone("Hips")
	rig.set_bone_pose_position(hips, rig.get_bone_rest(hips).origin + Vector3(0., lift, 0.))
	_turn(rig, "Hips", Quaternion(Vector3.BACK, roll))
	if not fitted:_preview_legs(rig,t,force)
	if actor.get("clip") in ["Idle", "Walk", "Run"]:
		var pace_tilt:=.049+.072*force+(.009+.029*force)*sin(2.*t-.14)
		var compression:=.043*sin(t-.49)-.64*saddle.x-.36*saddle.y
		var lean:=lerpf(pace_tilt,.375+compression,drive)
		_turn(rig,"Spine",Quaternion(Vector3.RIGHT,lean*.71))
		_turn(rig,"Chest",Quaternion(Vector3.BACK,-roll*1.24)*Quaternion(Vector3.RIGHT,lean*.29))
		# Hold the eyeline steady while the chest closes over the withers.
		_turn(rig,"Neck",Quaternion(Vector3.RIGHT,-lean*.48))
		_turn(rig,"Head",Quaternion(Vector3.RIGHT,-lean*.33+.012*drive*sin(t-.63)))
		if fitted:return
		_turn(rig, "UpperArm.L", Quaternion(Vector3.RIGHT, -.31) * Quaternion(Vector3.BACK, -.25))
		_turn(rig, "Forearm.L", Quaternion(Vector3.RIGHT, -.83 + .04 * sin(2. * t - .87)) * Quaternion(Vector3.UP, -.28))

# A pose preview without a real mount still needs a seated silhouette.
static func _preview_legs(rig:Skeleton3D,t:float,force:float)->void:
	for sign in [-1, 1]:
		var side := ".R" if sign < 0 else ".L"
		var spread := float(sign) * (.50 + .02 * force * sin(2. * t))
		var reach := -.94 + .043 * force * sin(2. * t - .23)
		var thigh := Quaternion(Vector3.RIGHT, reach) * Quaternion(Vector3.BACK, spread)
		var calf := Quaternion(Vector3.RIGHT, .18 - .04 * force * sin(2. * t)) * Quaternion(Vector3.BACK, .07 * sign)
		var foot := Quaternion(Vector3.UP, .17 * sign) * Quaternion(Vector3.RIGHT, -.09)
		_turn(rig, "Thigh" + side, thigh)
		_turn(rig, "Calf" + side, thigh.inverse() * calf)
		_turn(rig, "Foot" + side, calf.inverse() * foot)
		_turn(rig, "Skirt" + side, Quaternion(Vector3.RIGHT, reach * .44) * Quaternion(Vector3.BACK, spread * .71))
		_turn(rig, "Hem" + side, Quaternion(Vector3.RIGHT, .32))
	_turn(rig, "RobeFront", Quaternion(Vector3.RIGHT, -.99))
	_turn(rig, "RobeFrontEnd", Quaternion(Vector3.RIGHT, .57))
	_turn(rig, "RobeBack", Quaternion(Vector3.RIGHT, .52))
	_turn(rig, "RobeBackEnd", Quaternion(Vector3.RIGHT, -.31))

## All offsets are in the model's axes. Convert back into each imported rest basis.
static func _turn(rig: Skeleton3D, name: String, rotation: Quaternion) -> void:
	var bone := rig.find_bone(name)
	var rest := rig.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	var local := rig.get_bone_rest(bone).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(bone, (local * rest.inverse() * rotation * rest).normalized())
