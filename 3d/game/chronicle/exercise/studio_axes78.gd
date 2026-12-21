extends RefCounted
## 人物志只移动李逵本人手里的两柄板斧。两件武器都是原皮肤的刚性三角面。
## 左斧与掌肉共用 Hand.L，把左斧单独交给原先闲置的 Hilt。右斧已独占 Ritual。
## 只给当前展示实例使用私有 Skin，不改原模型、动画库和攻击中的持械状态。

const ASH := Color("472b2c")
const HOT := Color("ffa044")
const EDGE := Color("fff0b5")
const UP := Vector3.UP
var model: MeshInstance3D
var original: Mesh
var source: Skin
var skin: Skin
var active := false
var shown := 0
var poses: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var travel := PackedFloat32Array([.0, .0])
var _rig: Skeleton3D
var _slots := PackedInt32Array()
var _bones := PackedInt32Array()
var _jiang := false
var _actor: Node3D
var _prep_failed := false

func grip(i: int) -> Vector3:
	return Vector3(.37 if i == 0 else -.37, .85, .142)

func _shaft(i: int) -> Vector3:
	return Vector3(.11 if i == 0 else -.11, -.48, .87).normalized()

func edge(i: int) -> Vector3:
	var shaft := _shaft(i)
	return grip(i) + shaft * .431 + shaft.cross(Vector3.RIGHT).normalized() * (.220201 if _jiang else .220)

# 旋转中心来自对应斧身的三角面积积分。左右两手的刃口都朝前。
func _balance(i: int) -> Vector3:
	var sign_x := 1. if i == 0 else -1.
	if _jiang: return Vector3(.403 * sign_x, .73737, .40616)
	return Vector3(.40484 * sign_x, .72569, .43282)

func held(i: int) -> Transform3D:
	return _rig.global_transform * _rig.get_bone_global_pose(_bones[i]) * source.get_bind_pose(_slots[i])

func reset() -> void:
	if active and is_instance_valid(model) and model.mesh == original and model.skin == skin:
		model.skin = source
	active = false
	shown = 0
	travel.fill(.0)

func clear() -> void:
	reset()
	_actor = null
	model = null
	_rig = null
	original = null
	skin = null
	source = null
	_prep_failed = false

# 导入时已把原来与掌肉共用的左斧独立成皮肤槽。这里不改网格或材质。
func _fit(actor) -> bool:
	if _actor == actor and is_instance_valid(model) and _rig == actor.rig:
		return not _prep_failed
	clear()
	_actor = actor
	_prep_failed = true
	var outfit: String = actor.key.get_file()
	if outfit not in ["li_kui", "li_kui_jiangzhou"]:return false
	_jiang = outfit == "li_kui_jiangzhou"
	_rig = actor.rig
	for item: MeshInstance3D in actor.avatar.find_children("*", "MeshInstance3D", true, false):
		if item.skin and item.mesh and item.skin.has_meta(&"left_axe78"):
			model = item
			break
	if not model:return false
	source = model.skin
	var left := int(source.get_meta(&"left_axe78"))
	if left < 0 or left >= source.get_bind_count() or source.get_bind_name(left) != &"Hand.L":return false
	var right := -1
	for i in source.get_bind_count():
		if source.get_bind_name(i) == &"Ritual":right = i
	if right < 0:return false
	_slots = PackedInt32Array([left, right])
	_bones = PackedInt32Array([_rig.find_bone("Hand.L"), _rig.find_bone("Ritual")])
	if _bones.has(-1):return false
	original = model.mesh
	skin = source.duplicate() as Skin
	_prep_failed = false
	return true

# 按持柄位置放开，绕整斧中心翻转，回程再次对准本帧手掌。旋转起止
# 都先匹配握姿再加整圈自转，倒播和拖动游标无需上一帧的角度。
func _flight(e, i: int, hand: Transform3D, u: float, orbit: bool) -> Transform3D:
	var shaft := _shaft(i)
	var blade := shaft.cross(Vector3.RIGHT).normalized()
	var rest := Basis(blade, shaft, blade.cross(shaft))
	var basis := hand.basis.orthonormalized()
	var pivot := _balance(i)
	var center := hand * pivot
	var sign_x := 1. if i == 0 else -1.
	var mix: float
	var spin: float
	var destination: Vector3
	var want: Basis
	if orbit:
		mix = smoothstep(.0, .238, u) * (1. - smoothstep(.81, 1., u))
		spin = TAU * (u - sin(TAU * u) * .102)
		var angle := .145 + PI * i + spin
		var out := Vector3(cos(angle), 0., sin(angle))
		var high := 1.235 + .24 * sin(2. * angle + .34 * sign_x)
		high -= .27 * pow(maxf(.0, out.dot(Vector3(.6, .0, .8))), 6.)
		destination = e.pos + out * e.r + UP * high
		# 取切线为刃向。重心绕身一周，斧柄在带有倾角的飞行平面内翻两周。
		var radial := Vector3(cos(.145), .0, sin(.145)) * sign_x
		var tangent := radial.cross(UP)
		var axis := (radial * .832 + UP * .554).normalized()
		var base := basis * rest
		var align := base.slerp(Basis(tangent, axis, tangent.cross(axis)), mix)
		want = Basis(UP, -spin) * align * Basis(Vector3.BACK, spin * 2.) * rest.transposed()
	else:
		var beat := clampf((u - .105 * i) / .86, .0, 1.)
		mix = smoothstep(.0, .64, beat) * (1. - smoothstep(.69, 1., beat))
		var side: Vector3 = e.side * sign_x
		destination = e.target - side * .46 + UP * (.96 - .21 * i)
		var aim: Vector3 = e.dir
		var normal := aim.cross(UP).normalized()
		var base := basis * rest
		# 第二斧低手斜抛，刃向同为前方。错开两个旋转面，并避免起手越过
		# 180 度使球面插值突然反向。朝向只依赖当前手腕和进度，可任意倒放。
		var plane := Basis(aim, normal.cross(aim), normal)
		if i == 1:plane = plane * Basis(Vector3.RIGHT, TAU / 3.)
		var align := base.slerp(plane, mix)
		want = align * Basis(Vector3.BACK, -TAU * smoothstep(.012, .969, beat)) * rest.transposed()
	var turn := want.scaled_local(hand.basis.get_scale())
	var at := center.lerp(destination, mix) + UP * ((.24 if orbit else .18) * sin(PI * mix))
	return Transform3D(turn, at - turn * pivot)

func drive(actor, frame: Node3D, v, e, u: float) -> bool:
	var orbit: bool = e.id == "li_axes"
	if not _fit(actor):return false
	var inverse := frame.global_transform.affine_inverse()
	var rig_inverse := _rig.global_transform.affine_inverse()
	for i in 2:
		var hand := inverse * held(i)
		var pose := _flight(e, i, hand, u, orbit)
		poses[i] = frame.global_transform * pose
		var beat := clampf((u - .105 * i) / .86, .0, 1.)
		travel[i] = smoothstep(.0, .238, u) * (1. - smoothstep(.81, 1., u)) if orbit else smoothstep(.0, .64, beat) * (1. - smoothstep(.69, 1., beat))
		var bone := _rig.get_bone_global_pose(_bones[i])
		skin.set_bind_pose(_slots[i], bone.affine_inverse() * rig_inverse * poses[i])
		_trail(v, e, i, hand, pose, u, orbit)
	if not active:model.skin = skin
	active = true
	shown = 2
	return true

func _trail(v, e, i: int, hand: Transform3D, pose: Transform3D, u: float, orbit: bool) -> void:
	var weight := travel[i]
	if weight < .00001:return
	var rim := edge(i)
	var hub := _balance(i)
	var previous := pose * rim
	var last := pose * hub
	# 在真实钢刃的两角接上高光，淡色锋线和炭末走不同轨迹。
	var shoulder := grip(i) + _shaft(i) * .431
	var tip := shoulder.lerp(rim, .445 if _jiang else .818)
	for side: float in [-1.,1.]:
		v.line(previous, pose * (tip + _shaft(i) * (.1484 * side)), .013, EDGE, weight * .85, 1.18)
	for n in range(1, 11):
		var sample := maxf(.0, u - n * (.0086 if orbit else .013))
		if sample <= .0:break
		var before := _flight(e, i, hand, sample, orbit)
		var end := before * rim
		var center := before * hub
		var fade := weight * (1. - n / 11.)
		if end.distance_squared_to(previous) > .000001:
			v.ribbon(previous, end, .034 + .03 * fade, HOT, .82 * fade, 0, u)
		if center.distance_squared_to(last) > .000001:
			v.ribbon(last, center, .067 + .112 * fade, ASH, .76 * fade, 4, u)
		if n % 4 == 0:
			v.puff(center, .165, ASH, .27 * fade, 1, u)
			v.glow(end, .036, HOT, .63 * fade, 1.22)
		previous = end
		last = center
