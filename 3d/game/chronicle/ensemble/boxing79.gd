extends RefCounted
## 徒手普攻。只调整已采样的骨骼旋转，不改变根节点、脚步或伤害时刻。
enum { SPINE, CHEST, NECK, COLLAR, ARM, ELBOW, HAND }
const BONES := [&"Spine", &"Chest", &"Neck", &"Clavicle.R", &"UpperArm.R", &"Forearm.R", &"Hand.R"]
const PARENTS := [-1, SPINE, CHEST, CHEST, COLLAR, ARM, ELBOW]
# 取武松、蒋门神握拳时食指和中指的拳峰，坐标相对于 Hand.R。
const KNUCKLES := Vector3(.009, .105, .021)
const CLOSED_FIST := Vector3(.025, .11, -.036)
# 从近景胸口蒙皮估算的前胸、背部、肋侧接触半径。厚甲和束袖上臂会先于内衣接触。
const TUNIC := Vector3(.128, .107, .185)
const ARMOUR := Vector3(.138, .117, .191)
const FIGHTER := Vector3(.128, .107, .207)

var _rig: Skeleton3D
var _joints := PackedInt32Array()
var _native: Array[Quaternion] = []
var _posed := false
var _hook := false
var _wrestler := false
var _worker := false


static func bind(figure):
	if not is_instance_valid(figure.u): return null
	var wrestler: bool = figure.u.key == "jiao_ting"
	var worker: bool = figure.u.key == "lou_luo"
	if not wrestler and not worker and figure.u._weapon_kind() != SagaUnit.WK.FIST: return null
	if not is_instance_valid(figure.body) or not is_instance_valid(figure.body.rig): return null
	var result = new()
	var rig: Skeleton3D = figure.body.rig
	for slot in BONES.size():
		var bone := rig.find_bone(BONES[slot])
		if bone < 0: return null
		if slot > 0 and rig.get_bone_parent(bone) != result._joints[PARENTS[slot]]: return null
		result._joints.append(bone)
	result._native.resize(HAND + 1 if worker else HAND)
	result._rig = rig
	result._hook = figure.u.art_variant == "jiang_menshen_fists"
	result._wrestler = wrestler
	result._worker = worker
	return result


func restore() -> void:
	if not _posed: return
	_posed = false
	if not is_instance_valid(_rig): return
	for slot in _native.size():
		_rig.set_bone_pose_rotation(_joints[slot], _native[slot])


func apply(figure, progress: float, contact: float, target_local: Vector3) -> void:
	if _posed: restore()
	if not is_instance_valid(_rig) or not is_instance_valid(figure.body) or figure.body.rig != _rig: return
	if figure.body.clip not in ["Attack", "BasicStrike", "Attack2"] or not figure.special.is_empty(): return
	var beat := progress - contact
	if beat <= -.245 or beat >= (.44 if _wrestler else .302): return
	var drive := smoothstep(-.245, -.018, beat) * (1. - smoothstep(.04, .302, beat))
	var center := _rig.to_local(figure.body.to_global(target_local))
	if not center.is_finite() or center.z < .14: return
	var aim := _surface(figure, center)
	var close := 1. - smoothstep(.56, .81, aim.z)
	if drive <= .0 and close <= .0: return
	for slot in _native.size():
		_native[slot] = _rig.get_bone_pose_rotation(_joints[slot])
	_posed = true
	# 沿原动作从腰背向前送肩。近处收住，远处加力，脖颈逆转维持视线。
	var reach := smoothstep(.60, .965, aim.z)
	# 彼此紧贴时让右肩略后撤，为屈肘留出空间。
	var tuck := 1. - smoothstep(.397, .645, aim.z)
	# 够低处的对手时，末段距离由腰背承担，肘部仍保持弯曲余量。
	var downhill := smoothstep(.925, 1.018, aim.z) * smoothstep(.05, .22, 1.31 - aim.y)
	var bend := clampf((1.31 - aim.y) * .45 + .175 * reach + .084 * downhill, -.11, .44) - .15 * tuck
	var turn := .095 * reach + .55 * clampf(atan2(aim.x, aim.z), -.62, .62) - .34 * tuck
	if _worker:
		# 背篓小喽啰的原动作右肩略靠后，远端用腰背转体送肩，贴身则收住。
		bend = minf(.44, bend + .075 * reach)
		turn += .08 * reach
	var coil := Quaternion(Vector3.UP, turn * drive) * Quaternion(Vector3.RIGHT, bend * drive)
	var low := Quaternion.IDENTITY.slerp(coil, .63)
	_rotate(SPINE, low)
	_rotate(CHEST, coil * low.inverse())
	_rotate(NECK, Quaternion.IDENTITY.slerp(coil.inverse(), .72))
	_rotate(COLLAR, Quaternion(Vector3.UP, (.128 * reach - .12 * tuck) * drive))
	var press: float
	if _wrestler:
		# 焦挺原动画从右后方大幅甩臂，提前伸直后在身前停留。让拳锋从体侧绕过，
		# 根据对手距离决定蓄势深度，避免直拳抵到对方身上后继续前穿。
		press = smoothstep(-.239, -.072, beat) * (1. - smoothstep(.052 + .191 * close, .275 + .165 * close, beat))
		aim.x -= .35 * smoothstep(.025, .177, -beat) + .25 * close * smoothstep(.02, .16, beat)
		var draw := (aim.z - .13) * smoothstep(.0, .232, -beat)
		var recover := (maxf(.0, aim.z - .48) + .121 * close) * smoothstep(.012, .26, beat)
		aim.z += .009 - draw - recover
	else:
		# 蒋门神横摆，武松直出。贴身时更早收住原动画里的长拳，肘部向外卸力。
		var guard := close * smoothstep(-.21, -.109, beat) * (1. - smoothstep(.146, .284, beat))
		press = smoothstep(-.195, -.003, beat) * (1. - smoothstep(.023, .226, beat))
		press = lerpf(press, 1., guard)
		var pull := minf(.237, (aim.z - .28) * .61)
		aim.z -= pull * (smoothstep(.0, .15, -beat) + guard * smoothstep(.0, .093, beat))
		aim.x -= (.315 if _hook else .165) * smoothstep(.0, .16, -beat) + close * .16 * smoothstep(.012, .125, beat)
	if press > .0001: _strike(aim, press)


# 目标是 Chest 骨心。按目标胸廓朝向求前胸、背部或肋侧的接触深度。
# 骨架暂不可用时仍以传入的真实目标点为准。
func _surface(figure, center: Vector3) -> Vector3:
	var axis := Vector3.UP
	var front := Vector3.FORWARD
	var radii := TUNIC
	var far_tunic := false
	var size := 1. / maxf(.01, _rig.global_basis.y.length())
	var foe: SagaUnit = figure.u._pending_target
	if is_instance_valid(foe) and is_instance_valid(figure.stage) and "people" in figure.stage:
		match foe.key:
			"guan_dao", "guan_qi", "guan_jingqi", "liang_qiang": radii = ARMOUR
			"wu_song", "jiang_menshen": radii = FIGHTER
		var other = figure.stage.people.get(foe.entity_id)
		if is_instance_valid(other) and is_instance_valid(other.body) and is_instance_valid(other.body.rig):
			far_tunic = other.lod == 2
			var skeleton: Skeleton3D = other.body.rig
			var chest := skeleton.find_bone(&"Chest")
			if chest >= 0:
				var frame := _rig.global_basis.inverse() * skeleton.global_basis * skeleton.get_bone_global_pose(chest).basis
				axis = frame.y.normalized()
				front = frame.z.normalized()
				size = frame.y.length()
	var lift := clampf(.073 + (1.23 - center.y) * .29, -.045, .156)
	var spot := center + axis * lift * size
	var line := Vector3(spot.x, 0., spot.z).normalized()
	var facing := line.dot(front)
	var square := clampf(facing * facing, .0, 1.)
	var depth := lerpf(radii.z, radii.y if facing > 0. else radii.x, square)
	if radii == TUNIC:
		# 布衣领口向上收窄，转体时锁骨到肩侧是斜面，不能用整段袖宽估算。
		var taper := smoothstep(.08, .15, lift) * smoothstep(.2, .6, absf(facing))
		depth -= taper * (.008 + .052 * square * (1. - square))
		# 远景布衣删去了面料褶皱，拳锋按内收后的衣面落点收肘。
		if far_tunic: depth -= .007
	spot -= line * depth * size
	# 目标突然换侧时限制手臂跨过胸口的角度，不让肘腕翻折。
	spot.z = maxf(.38, spot.z)
	spot.x = clampf(spot.x, -.73 * spot.z, .59 * spot.z)
	return spot


func _rotate(slot: int, delta: Quaternion) -> void:
	var joint := _joints[slot]
	var frame := _rig.get_bone_global_pose(joint).basis.orthonormalized().get_rotation_quaternion()
	_rig.set_bone_pose_rotation(joint, (_native[slot] * frame.inverse() * delta * frame).normalized())


func _strike(aim: Vector3, weight: float) -> void:
	var shoulder := _rig.get_bone_global_pose(_joints[ARM])
	var elbow := _rig.get_bone_global_pose(_joints[ELBOW])
	var hand := _rig.get_bone_global_pose(_joints[HAND])
	if _worker:
		# BasicStrike 中小喽啰的掌轴偏离前臂约 50°。出拳时把拳面转正，
		# 保留原来的旋前角和少量腕弯，回到采集动作时完整还原。
		var fore := hand.origin - elbow.origin
		if fore.length_squared() < .0004: return
		var align := Quaternion(hand.basis.y.normalized(), fore.normalized())
		_rotate(HAND, Quaternion.IDENTITY.slerp(align, .84 * weight))
		hand = _rig.get_bone_global_pose(_joints[HAND])
	# 已定型的手腕随前臂转动，直接用肘到拳峰作为第二段，避免扭腕补距离。
	var fist := hand * (CLOSED_FIST if _wrestler else KNUCKLES)
	var first := elbow.origin - shoulder.origin
	var second := fist - elbow.origin
	var a := first.length()
	var b := second.length()
	if minf(a, b) < .02: return
	var ray := fist.lerp(aim, weight) - shoulder.origin
	var direction := ray.normalized()
	if direction.is_zero_approx(): return
	# 接近伸直时平滑限位，避免肘部在伸直点瞬间弹开。
	var distance := maxf(ray.length(), maxf(.215, absf(a - b) + .01))
	var limit := a + b - .029
	if distance > limit:
		distance = limit + .024 * (1. - exp((limit - distance) / .024))
	var along := (a * a - b * b + distance * distance) / (2. * distance)
	var height := sqrt(maxf(.0, a * a - along * along))
	var outside := Vector3(-.82, -.57, -.12) if _hook else Vector3(-.55, -.83, -.11)
	var pole := first.lerp(outside * .185, .71 * weight).slide(direction)
	if pole.length_squared() < .000001: pole = Vector3.LEFT.slide(direction)
	var hinge := direction * along + pole.normalized() * height
	var upper := Quaternion(first.normalized(), hinge.normalized())
	var lower := Quaternion(second.normalized(), (direction * distance - hinge).normalized())
	_rotate(ARM, upper)
	_rotate(ELBOW, lower * upper.inverse())
