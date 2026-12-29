extends RefCounted
## 普通近战实击。在人物已经摆好命中姿势的显示帧取一次交点，火星离开后不跟着角色走。
## 只读已显示的骨架，不按动画增删伤害，也不改变碰撞、技能、弹道或存档。
const Brush = preload("res://chronicle/effects/strokes.gd")
const AxeFrame = preload("res://chronicle/ensemble/grip84.gd")
const BladeEdge = preload("res://chronicle/effects/blade_edge155.gd")
const Quenched = preload("res://chronicle/effects/quenched84.gd")
const March = preload("res://chronicle/ensemble/motion74.gd")
const Grip = preload("res://chronicle/ensemble/presence/grasp.gd")
const Boxing = preload("res://chronicle/ensemble/boxing79.gd")
const Rider = preload("res://chronicle/fauna/mounted_strike79.gd")

var low: Vector3
var high: Vector3
var point: Vector3
var best_score := INF
var soft := false
var mount: Skeleton3D
var camel := false
var broad_edge := false
var leg: Transform3D
var leg_radius := 0.
var side_rider
var near_side := ""

# 以 blender/fauna/courser.py 的马腹、胸、臀、颈、头和口鼻截面为初值，
# 用 horse.glb 近景外皮（UV 第 11 区）拟合。依次为骨骼、静置中心、半轴和绕 X 的弧度。
# 每个椭球随各自骨骼运动。只在命中帧反变换两点，不回读整张蒙皮。
const HORSE_SHELL := [
	[&"Root", Vector3(0., 1.146, .019), Vector3(.332, .348, .725), .015],
	[&"Chest", Vector3(0., 1.238, .458), Vector3(.347, .402, .374), .009],
	[&"Croup", Vector3(0., 1.233, -.562), Vector3(.361, .335, .365), .003],
	[&"Neck", Vector3(0., 1.573, .50), Vector3(.226, .314, .537), -.90],
	[&"Head", Vector3(0., 1.97, .953), Vector3(.167, .19, .202), .801],
	[&"Head", Vector3(0., 1.75, 1.166), Vector3(.106, .11, .317), .819]
]

# 骆驼与马共用坐骑骨架，体长、颈弧、双峰和鼻端来自 camel.glb 的 UV 第 1 区。
# 同名骨骼的相邻截面共用姿势，骆驼查六个关节，普通马查五个。
const CAMEL_SHELL := [
	[&"Root", Vector3(0., 1.31, .008), Vector3(.341, .412, .872), -.044],
	[&"Chest", Vector3(0., 1.415, .565), Vector3(.316, .367, .404), -.028],
	[&"Chest", Vector3(0., 1.684, .431), Vector3(.218, .42, .256), .201],
	[&"Croup", Vector3(0., 1.379, -.651), Vector3(.318, .36, .419), .101],
	[&"Croup", Vector3(0., 1.658, -.434), Vector3(.228, .422, .268), -.181],
	[&"Neck", Vector3(0., 1.467, .925), Vector3(.159, .212, .379), -.416],
	[&"Poll", Vector3(0., 1.846, 1.198), Vector3(.123, .144, .387), -1.363],
	[&"Head", Vector3(0., 2.17, 1.31), Vector3(.134, .157, .186), .124],
	[&"Head", Vector3(0., 2.091, 1.529), Vector3(.094, .11, .166), .318]
]


func _rider_leg(calf := false) -> void:
	# 正横交手时，骑手坐好后的膝盖会挡在马腹前。鞍上的武器够到膝上，步战拳头多落在靴筒。
	var rig: Skeleton3D = side_rider.body.rig
	var top: Vector3 = side_rider.joint(("Calf" if calf else "Thigh") + near_side)
	var end: Vector3 = side_rider.joint(("Foot" if calf else "Calf") + near_side)
	var axis := end - top
	if axis.length_squared() < .01: return
	leg_radius = (.084 if side_rider.u.is_hero else .075) * rig.global_basis.x.length()
	if leg_radius < .001: return
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	var scale := Vector3(leg_radius, axis.length() * (.68 if calf else .61), leg_radius)
	leg = Transform3D(frame * Basis.from_scale(scale), top.lerp(end, .44 if calf else .64)).affine_inverse()


func _shell(a: Vector3, b: Vector3, start: Vector3, travel: Vector3, radius: float, offset := 0., span := 1.) -> bool:
	# 在单位球空间解刃口与体表的交点，参数 u 同样适用于世界坐标里的原始刃口。
	var size := travel.length_squared()
	if size < .000001: return false
	var mid := -start.dot(travel) / size
	var depth := 1. - (start + travel * mid).length_squared()
	var u := clampf(mid, 0., 1.)
	var score := ((start + travel * u).length() - 1.) * radius
	if depth >= 0.:
		var half_span := sqrt(depth / size)
		if mid + half_span >= 0. and mid - half_span <= 1.:
			# 从握柄向外找第一处入射点，骑手和马身同样参与比较。
			if broad_edge and mid < half_span:
				# 贴身劈入时，长刃后端已在颈内，不能把这个截断点当成刚好碰到皮面。
				# 优先找沿刃切入别处的实交点。若同时穿在颈与胸内，越过最外一层才到皮面。
				if mid + half_span <= 1.:
					u = mid + half_span
					score = -u
				else:
					u = 0. if mid > .5 else 1.
					score = absf(1. - (start + travel * u).length()) * radius
			else:
				u = maxf(0., mid - half_span)
				score = offset + span * u - 2. # 实交优先于近似擦过。
	if score > .095: return false
	if score >= 0.: score *= score
	if score < best_score:
		best_score = score
		point = a.lerp(b, u)
	return true


func _mount_contact(a: Vector3, b: Vector3, wing: Vector3) -> bool:
	var local := mount.global_transform.affine_inverse()
	var edge := local * a
	var delta := local.basis * (b - a)
	var found := leg_radius > 0. and _shell(a, b, leg * a, leg.basis * (b - a), leg_radius)
	var sections: Array = CAMEL_SHELL if camel else HORSE_SHELL
	var previous := &""
	var bind := Transform3D.IDENTITY
	for part: Array in sections:
		if previous != part[0]:
			var bone := mount.find_bone(part[0])
			if bone < 0: continue
			previous = part[0]
			bind = mount.get_bone_global_rest(bone) * mount.get_bone_global_pose(bone).affine_inverse()
		var axis := Basis(Vector3.RIGHT, -float(part[3]))
		var start: Vector3 = (axis * (bind * edge - part[1])) / part[2]
		var travel: Vector3 = (axis * (bind.basis * delta)) / part[2]
		if _shell(a, b, start, travel, part[2].x): found = true
		# 只有禅杖再取两侧铲翼。共用本次骨骼变换，且已在杆身命中时跳过。
		# 横距 125mm 处的实刃范围是 1.107–1.198m，换算到 0.6–1.239m 的全段。
		if wing != Vector3.ZERO and best_score > .793 - 2.:
			var side: Vector3 = (axis * (bind.basis * (local.basis * wing))) / part[2]
			var left := a.lerp(b, .793)
			var right := a.lerp(b, .936)
			var first := start + travel * .793
			if _shell(left + wing, right + wing, first + side, travel * .143, part[2].x, .793, .143): found = true
			if _shell(left - wing, right - wing, first - side, travel * .143, part[2].x, .793, .143): found = true
	return found


func _spade_on_arm(grip: Vector3, axis: Vector3, wing: Vector3) -> bool:
	# shape77_arms.py 的杖头内弧。只对横向近侧袖甲检查三段，不逐骨、不逐三角形扫人。
	var elbow: Vector3 = side_rider.joint("Forearm" + near_side)
	var wrist: Vector3 = side_rider.joint("Hand" + near_side)
	var root := grip + axis * 1.029
	if (elbow - root).dot(wing) < 0.: wing = -wing
	var radius: float = .08 * side_rider.body.rig.global_basis.x.length()
	var best := (radius + .016) * (radius + .016)
	var prev := root
	var grazed := false
	for u: float in [.5, .75, 1.]:
		var edge := root + wing * (.166 * u) + axis * (.127 * pow(u, 1.69))
		var pair := Geometry3D.get_closest_points_between_segments(prev, edge, elbow, wrist)
		var distance := pair[0].distance_squared_to(pair[1])
		if distance < best:
			best = distance
			point = pair[0]
			if distance <= radius * radius:
				# 取沿内弧第一次贴袖的位置。最多四次二分，避免落到前臂内部。
				for i in 4:
					var mid := prev.lerp(point, .5)
					if mid.distance_squared_to(Geometry3D.get_closest_point_to_segment(mid, elbow, wrist)) <= radius * radius:
						point = mid
					else:
						prev = mid
				return true
			grazed = true
		prev = edge
	if grazed: return true
	# 收肘让开铲翼的骑手可能先碰到腰甲。只在前臂检测落空后取一次 Hips。
	var hip: Vector3 = side_rider.joint("Hips")
	var frame: Basis = side_rider.body.rig.global_basis
	var belt := hip + frame.y * .036
	var tip := grip + axis * 1.239
	var width := clampf((belt - tip).dot(wing) / maxf(.0001, .166 * wing.length_squared()), -1., 1.)
	var rim := tip + wing * (.166 * width) - axis * (.072 * width * width)
	var at := frame.inverse() * (rim - hip)
	var belt_radius := .245 if side_rider.u.is_hero else .218
	if at.y < -.03 or at.y > .225 or Vector2(at.x / belt_radius, at.z / .19).length_squared() > 1.14: return false
	point = rim
	return true


func _carried(pose: Transform3D, lantern: bool) -> void:
	# 葫芦与灯笼外壁随 Ritual 骨转动，不能用握拳点代替。求靠近迎击面的椭球表面。
	soft = true
	var center := pose * Vector3(-.367, .61 if lantern else .704, .145)
	var radii := Vector3(.123, .185, .123) if lantern else Vector3(.078, .086, .067)
	var inverse := pose.basis.inverse()
	if not mount:
		# 道具已贴身时，沿迎击面找外壁交点，不在壶腹或灯罩内部扬尘。
		var start := (inverse * (high - center)) / radii
		var travel := (inverse * (low - high)) / radii
		if _shell(high, low, start, travel, radii.x) and best_score < 0.: return
		best_score = INF
	var front := Geometry3D.get_closest_point_to_segment(center, low, high)
	var direction := inverse * (front - center)
	var surface := center + pose.basis * ((direction / radii).normalized() * radii)
	_test(center, surface, .102)


# 取刃口与受击人迎刃一侧的最近段。接近时直接用刃口，举刀过高、收势或穿过身体时
# 把接触点约束在体表附近，避免把火星带到人后、兵器末端或地表。
func _test(a: Vector3, b: Vector3, margin := .085, wing := Vector3.ZERO) -> void:
	if mount and _mount_contact(a, b, wing): return
	var pair := Geometry3D.get_closest_points_between_segments(a, b, low, high)
	var gap := pair[0].distance_squared_to(pair[1])
	if gap < best_score:
		best_score = gap
		point = pair[1].move_toward(pair[0], margin)


func _unarmed(rig: Skeleton3D, wrestler := false) -> void:
	soft = true
	if side_rider: _rider_leg(true)
	for name: StringName in [&"Hand.R", &"Hand.L", &"Foot.R", &"Foot.L"]:
		var bone := rig.find_bone(name)
		if bone < 0: continue
		var pose := rig.global_transform * rig.get_bone_global_pose(bone)
		if name == &"Hand.R" or name == &"Hand.L":
			var fist := pose * (Boxing.CLOSED_FIST if wrestler else Boxing.KNUCKLES)
			_test(pose.origin if mount else pose.origin.lerp(fist, .75), fist)
		elif pose.origin.y > rig.global_position.y + .46:
			# 只采样抬起的靴尖，排除支撑脚。
			var rest := rig.get_bone_global_rest(bone)
			var toe := rest.basis.inverse() * Vector3(0., .035 - rest.origin.y, .154)
			_test(pose.origin, pose * toe)
	# 拳轴擦过鞋面时，允许在拳侧厚度内沿接触方向落灰，保留真正的拳面交点。
	if leg_radius > 0. and best_score > 0.:
		var at := leg * point
		if at.length_squared() > 1.:
			var boot := leg.affine_inverse() * at.normalized()
			if point.distance_squared_to(boot) < .0144:
				point = point.move_toward(boot, minf(.032, point.distance_to(boot) * .5))


# 绑定姿势下的刃口站位来自 shape77_arms.attachment、equipment.sidearm 与 props.paired。
# 使用实际服装的兵器类型。逻辑 WK 只规定挥击节拍，部分朴刀也使用长枪节拍。
func _blade(rig: Skeleton3D, style: String, role: String, left := false, reduced := false) -> void:
	var bone := rig.find_bone(&"Hand.L" if left else &"Ritual")
	if bone < 0: return
	var pose := rig.global_transform * rig.get_bone_global_pose(bone) * rig.get_bone_global_rest(bone).affine_inverse()
	if style in ["blade", "shield"] or (style == "twin" and role != "dong_ping"):
		# 只取护手外侧的钢刃。近身劈砍可在刃腹擦出火花，枪尖不走这条弧。
		var profile := BladeEdge.points(role, style == "twin", left, reduced)
		var from := pose * profile[1]
		for j in range(2, profile.size()):
			var toward := pose * profile[j]
			_test(from, toward)
			# 入射点已在马身表面时，不能让后一小段从体内开始的
			# 局部坐标 0 覆盖它。普通步卒仍比较全弧的最近点。
			if mount and best_score < .0: return
			from = toward
		# 刀尖最后一段只有约 3 cm，近乎平行于躯干时两段求距会偏向
		# 这一段的起点。单独复核真正的尖端，避免擦身时火花跳回刀腹。
		var torso := Geometry3D.get_closest_point_to_segment(from, low, high)
		var gap := from.distance_squared_to(torso)
		if gap < best_score:
			best_score = gap
			point = torso.move_toward(from, .085)
		if style == "twin" and not left: _blade(rig, style, role, true)
		return
	if style == "axes" and role in ["li_kui", "li_kui_jiangzhou", "suo_chao"]:
		# 实际双斧有弧面。手腕、钢刃、火星和嗜血红边均以同一个绕柄变换取样。
		var jiangzhou := role != "li_kui"
		var side := 1. if left else -1.
		var hand := 0 if left else 1
		var blade := pose * AxeFrame.roll(hand)
		var heel := blade * Quenched.edge_at(jiangzhou, 0, side, .0)
		for step in range(1, 7):
			var toe := pose * AxeFrame.strike(hand, true) if role == "suo_chao" and step == 3 else blade * Quenched.edge_at(jiangzhou, 0, side, step / 6.)
			_test(heel, toe, .085)
			heel = toe
		if not left: _blade(rig, style, role, true)
		return
	var frame: Array = Grip.HILT
	var start := .35
	var end := .92
	var bevel := Vector2(.04, .12)
	match style:
		"lance", "hook", "mounted", "lin_chong", "lu_junyi", "oar":
			frame = Grip.POLE
			start = 1.147
			end = 1.469
			bevel = Vector2.ZERO
		"ritual":
			frame = Grip.STAFF
			# 马颈比步兵前胸更近。贴身挥杖时可能先碰到铲翼后方的铁杆。
			start = .60 if mount else 1.049
			end = 1.239
			bevel = Vector2.ZERO
		"carried":
			if role in ["bai_sheng", "hn_bai_sheng", "shi_qian_lantern"]:
				_carried(pose, role == "shi_qian_lantern")
			else:
				_unarmed(rig)
			return
		"twin", "axes", "pair":
			frame = Grip.HANDLE
			start = .261
			end = .72 if left else .784
			bevel = Vector2(.024, .085)
			if style == "axes":
				start = .283
				end = .579
				bevel = Vector2(.2, .2)
			elif style == "pair":
				end = .773
				bevel = Vector2.ZERO
		"cudgel":
			soft = true
			frame = [Vector3(-.37, .842, .147), Vector3(-.126, -.544, .83)]
			end = .929
			bevel = Vector2.ZERO
		"scholar":
			# 宋江以令牌的镶边触敌。握拳点与端头相差三十余厘米。
			soft = true
			var root: Vector3 = Grip.ROLL[0]
			var direction: Vector3 = Grip.ROLL[1].normalized()
			var top := root + direction * .243
			if role in ["song_jiang", "gao_qiu", "tong_guan"]: top = root + direction * .326 + Vector3.UP * .023
			_test(pose * (root + direction * (.067 if mount else .148)), pose * top, .128)
			return
		_:
			_unarmed(rig)
			return
	var side := Vector3(-1., 1., 1.) if left else Vector3.ONE
	var grip: Vector3 = frame[0] * side
	var axis: Vector3 = (frame[1] * side).normalized()
	var edge := axis.cross(Vector3.RIGHT).normalized()
	if style == "ritual":
		var wing := pose.basis * edge
		var shaft := pose.basis * axis
		var root := pose * grip
		if side_rider and _spade_on_arm(root, shaft, wing): return
		var chest := point
		_test(root + shaft * start, root + shaft * end, .085, wing * .125)
		if not mount and shaft.length_squared() > .0001:
			# 内弧随横向坐标升高。反求当前纵向站位的两翼，取朝向胸口的那一翼。
			# 过近碰杆身、过远擦刃尖时不折回内弧。
			var station := (point - root).dot(shaft) / shaft.length_squared()
			if station > start + .001 and station < 1.156:
				var breadth := .166 * pow((station - 1.029) / .127, 1. / 1.69)
				var toward := signf((chest - point).dot(wing))
				var rim := root + shaft * station + wing * (breadth * toward)
				# high 从头骨上移了 14cm。铲翼接近颈侧时，护领比胸甲窄，外角才能先贴上。
				var taper := 1. - smoothstep(.03, .095, absf(high.y - .14 - rim.y))
				rim = rim.lerp(root + shaft * 1.156 + wing * (.166 * toward), taper)
				if rim.distance_squared_to(chest) < point.distance_squared_to(chest): point = rim
		return
	_test(pose * (grip + axis * start + edge * bevel.x), pose * (grip + axis * end + edge * bevel.y),
		.121 if style == "cudgel" else .085)
	if not left and style in ["twin", "axes", "pair"]: _blade(rig, style, role, true)


func _sample(actor) -> void:
	if not actor.body or not actor.body.rig or actor.body.clip not in ["Attack", "BasicStrike", "Attack2"]: return
	var role: String = actor.body.key.get_file().trim_suffix("_field").trim_suffix("_far")
	if actor.mounted and Rider.TIPS.has(role):
		if role == "hu_sanniang" or Rider.TIPS[role] == Rider.SABRE:
			_blade(actor.body.rig, "twin" if role == "hu_sanniang" else "blade", role)
			return
		# 骑手已被坐骑模块移到鞍上。直接取解算后实际的偏锋或枪尖，避开长柄延长线。
		var rig: Skeleton3D = actor.body.rig
		var hand := rig.find_bone(&"Ritual")
		if hand >= 0:
			var held := rig.global_transform * rig.get_bone_global_pose(hand)
			var local_tip: Vector3 = Rider.TIPS[role]
			var tip := held * local_tip
			if mount and (role in Rider.DUAL or role == "guan_sheng"):
				# 双鞭、双枪和偃月刀的有效刃段比枪尖长。用实物局部截面向刃腹偏移，
				# 避免近身时从已穿过马头的后半刃中途开始求交。
				broad_edge = role == "guan_sheng"
				var twin := role == "dong_ping"
				var dir := local_tip.normalized()
				# 偃月刀后端收成细颈。董平双枪从护手前到尖端还有约 63cm。
				var reach := .395 if broad_edge else (.63 if twin else .6)
				var bend := .061 if broad_edge else (.04 if twin else .021)
				var heel := local_tip - dir * reach + dir.cross(Vector3.RIGHT).normalized() * bend
				_test(held * heel, tip)
				return
			# 近身俯刺时，枪尖已经越过盔边，实际撞上去的是后段刃口。
			# 骑手与步兵都采到刃根，短笏击步兵时仅取笏尖。
			var edge := .115 if role == "gao_qiu" and not mount else .322
			_test(tip.move_toward(held.origin, edge), tip)
			return
	if role == "linchong": role = "lin_chong"
	if role == "liutang": role = "liu_tang"
	var group: Array = March.GROUPS.get(March.leader(role), [])
	if group.is_empty(): return
	if group[0] == "fists": _unarmed(actor.body.rig, role == "jiao_ting")
	else: _blade(actor.body.rig, group[0], role, false, BladeEdge.reduced_guard(role, actor.body.key))


func show(host, fx) -> void:
	var at: Vector2 = fx.position + Vector2(0., 6.)
	if not host.seen(at) or not host.stage.eye.contains(at, 56.): return
	var info: Dictionary = fx.get_meta("_art_melee")
	var base: Vector3 = host.region.world(at, info.water)
	var actor = host.stage.people.get(info.actor)
	if not is_instance_valid(actor) or not actor.is_visible_in_tree() or not is_instance_valid(actor.u) or not host.in_sight(actor.u):
		actor = null
	var other = host.stage.people.get(info.victim)
	if not is_instance_valid(other):
		# 本步致命时，角色刚从存活表移到倒地队尾。从队尾查找，避免逐个扫描旧尸体。
		for j in range(host.stage.retired.size() - 1, -1, -1):
			var fallen = host.stage.retired[j]
			if is_instance_valid(fallen) and is_instance_valid(fallen.u) and fallen.u.entity_id == info.victim:
				other = fallen
				break
	var radius := .155
	if info.building: radius = maxf(.22, info.radius / 16. - .08)
	elif info.mounted: radius = .27
	var center := base + Vector3.UP * (1.67 if info.mounted else 1.16)
	low = center - Vector3.UP * .25
	high = center + Vector3.UP * .48
	if is_instance_valid(other) and other.is_visible_in_tree() and other.body and other.body.rig:
		if not is_instance_valid(other.u) or (other.fallen < 0. and not host.in_sight(other.u)): return
		var chest: Vector3 = other.joint("Chest")
		if chest.distance_squared_to(center) < 2.25:
			center = chest
			low = other.joint("Spine") - Vector3.UP * .055
			high = other.joint("Head") + Vector3.UP * .14
			radius = .174 if other.u.is_hero else .146
	var normal: Vector3 = host.stage.eye.global_position - center if not actor else actor.global_position - center
	normal.y = 0.
	normal = normal.normalized() if normal.length_squared() > .00001 else Vector3.FORWARD
	low += normal * radius
	high += normal * radius
	point = center + normal * radius
	# 骑兵作为受击方时，主动作瞄准马颈、侧腹或后胯。不能把交点抬到骑手胸口。
	if info.mounted and is_instance_valid(host.stage.beasts):
		var entry = host.stage.beasts.herd.get(info.victim)
		if not entry:
			for j in range(host.stage.beasts.fallen.size() - 1, -1, -1):
				var fallen = host.stage.beasts.fallen[j]
				if is_instance_valid(fallen.u) and fallen.u.entity_id == info.victim:
					entry = fallen
					break
		if entry and entry.sight and is_instance_valid(entry.rider) and is_instance_valid(entry.model) and entry.model.is_visible_in_tree():
			camel = entry.model.kind == "camel"
			if camel or entry.model.kind == "horse": mount = entry.model.rig
			if mount and actor and absf(entry.model.global_basis.z.dot(normal)) < .58 \
					and other == entry.rider and other.is_visible_in_tree() and other.body and other.body.rig:
				side_rider = other
				near_side = ".L" if other.body.rig.global_basis.x.dot(normal) > 0. else ".R"
				if actor.mounted: _rider_leg()
			var body: Vector3 = entry.model.joint("Chest").origin
			var neck: Vector3 = entry.model.joint("Neck").origin
			var facing := (neck - body).slide(Vector3.UP).normalized().dot(normal)
			var flank := body.lerp(entry.model.joint("Tail0").origin, .58)
			var crest := neck.lerp(entry.model.joint("Poll").origin, .38)
			var station := body.lerp(crest if facing > 0. else flank, absf(facing))
			point = station + normal * (.32 * entry.model.global_basis.y.length())
			low = point - Vector3.UP * .245
			high = point + Vector3.UP * .23
	if actor: _sample(actor)
	if not point.is_finite() or not host.seen(Vector2(point.x, point.z) * 16.): return
	# 木棍与拳脚带出短促的灰屑。钢刃受力的火星沿接触法向散出，不另开点光源。
	var life := .128 if soft else (.178 if fx.heavy else .153)
	var size := .21 if soft else (.49 if fx.heavy else .365)
	var focus := bool(info.get("focused",false))
	if focus:
		size *= 1.52 if soft else 1.39
		life += .023
	size *= 1. + .62 * smoothstep(9., 37., host.stage.eye.global_position.distance_to(point))
	var tint := Color("d3b58f") if soft else Color("ffc375")
	var ink := Brush.new()
	ink.set_meta("_art_melee", info)
	host.add_child(ink)
	ink.t = clampf(fx.dur - fx.t, 0., life * .64)
	ink.start(host, Brush.CONTACT, point, tint, life, size, null, normal,
		(.18 if soft else (1.28 if fx.heavy else 1.))*(1.29 if focus else 1.),
		(8 if soft else 11) if focus else (5 if soft else (10 if fx.heavy else 8)))
