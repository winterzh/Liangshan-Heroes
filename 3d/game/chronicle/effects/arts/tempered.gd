extends RefCounted
## 只在普通攻击实际出手时记录受益者的握点。箭头、飞行、受击均由原有表现负责。
## 不保留目标或施法者，遮蔽、驱散、切换动作时即刻撤下。存档重载从下一次出手开始。
const March = preload("res://chronicle/ensemble/motion74.gd")
const Grasp = preload("res://chronicle/ensemble/presence/grasp.gd")
const BladeEdge = preload("res://chronicle/effects/blade_edge155.gd")
const ROLES := {"liutang": "liu_tang", "linchong": "lin_chong", "gongsun": "gongsun_sheng"}
const UP := Vector3.UP
const CLUB := [Vector3(-.37,.842,.147), Vector3(-.126,-.544,.83)]
const LIMIT := 80
# 每个动作完整绘制所需的最大实例数，依次为丝带及点团、细线、亮点。
const COST := {
	"liu_tang_q": Vector3i(3, 1, 0), "zhang_shun_r": Vector3i(5, 0, 0), "ruan_xiaoqi_w": Vector3i(2, 1, 0),
	"shi_xiu_r": Vector3i(2, 1, 1), "xiao_rang_r": Vector3i(3, 1, 0), "wang_ying_e": Vector3i(1, 2, 1),
	"xiang_chong_r": Vector3i(4, 1, 0), "jin_dajian_r": Vector3i(2, 4, 0), "tao_zongwang_r": Vector3i(4, 0, 0),
	"ding_desun_e": Vector3i(2, 1, 1), "mu_chun_r": Vector3i(3, 1, 0), "shi_en_w": Vector3i(3, 0, 0),
	"zou_run_q": Vector3i(4, 1, 0), "wang_dingliu_w": Vector3i(2, 0, 2), "duan_jingzhu_w": Vector3i(5, 0, 0)
}
const HOT := Color("ff9f49")
const PALE := Color("fff2bf")
const BRASS := Color("edb23c")
const WINE := Color("a11733")
const RED := Color("ff4330")
const SILVER := Color("cdfaff")
const WATER := Color("36b7d9")
const INDIGO := Color("20325c")
const STORM := Color("85baff")
const INK := Color("24192e")
const BOOK := {
	"liu_tang_q": [.163, "抢攻时赤绦在握处反卷，暖金刃光沿朴刀划开的弧线追至刀尖"],
	"zhang_shun_r": [.176, "连击留下交剪的两道银鱼尾波，刃端甩落一颗水珠"],
	"ruan_xiaoqi_w": [.151, "每次进枪时缨尾逆摆，亮锋沿枪脊向前错开两次"],
	"shi_xiu_r": [.157, "受令者出手带起两角短绛旗，金色鼓点在握处一闪即收"],
	"xiao_rang_r": [.182, "友军出手拖出浓淡墨锋，笔尾旋成短钩，金线贴着飞白收笔"],
	"wang_ying_e": [.165, "受益者腕上红脉沿兵刃或弓口跳两拍，后一拍紧跟着前一拍收窄"],
	"xiang_chong_r": [.143, "两对镖锋般的冷光从握处错身掠过，合成一线亮刃"],
	"jin_dajian_r": [.149, "出手时铜齿依次咬合，发射口擦出一粒短促的白热火星"],
	"tao_zongwang_r": [.183, "击出时三道赤铜甲鳞沿棒身逐片翻亮，末端牵起热浪"],
	"ding_desun_e": [.175, "腕间赤线在出手时绷紧，火舌从刃口翻向手背，留下一点余烬"],
	"mu_chun_r": [.141, "抢拳一瞬金光沿手背压出，缠腕布尾向肘侧分成两股"],
	"shi_en_w": [.153, "趁势出手时两道青白短影快慢错开，握处绳结短促返光"],
	"zou_run_q": [.146, "出手风痕沿兵器收拢成羽脊，左右羽枝先后抖开消退"],
	"wang_dingliu_w": [.156, "受益者出手时两极电光短接，在刃侧或弦旁分出偏转的细电弧"],
	"duan_jingzhu_w": [.173, "刀势带动金隼羽尖下压，三片长短相错的羽锋逐次合向刀背"],
}
const SLOT_NOTES := {
	"yan_shun": {"liu_tang_q": "燕顺抢攻时三道黑金虎纹斜扣刀脊，虎纹随收刀向外剥离"},
	"zhang_shun": {"ruan_xiaoqi_w": "张顺短握抢攻时湿缨扫过握处，水珠沿两条分开的弧线甩出"},
}

# 每个受益者至多留一笔。用实际握点、攻击前一帧的锋端和当前锋端定弧，
# 不逐帧追加历史，也不为重放、暂停或慢动作维护另一套时钟。
class Stroke:
	var unit: SagaUnit
	var id: String
	var at: float
	var span: float
	var ranged: bool
	var bow: bool
	var slide := Vector2.ZERO
	var reach: float
	var hand := -1
	var palm: Vector3
	var axis: Vector3
	var side: Vector3
	var old_tip: Vector3
	var old_grip: Vector3
	var grip: Vector3
	var tip: Vector3
	var bone := -1
	var socket: Vector3
	var blade: Vector3
	var rig_id: int
	var marks := 0
	var cost: Vector3i
	var phase: float
	var priority: int
	var distance: float

var live := {}
var shown := 0
var submitted := 0
var suppressed := 0
var _ready: Array[Stroke] = []
var _end := Vector2i.ZERO

func _visible(show, unit: SagaUnit, id: String) -> bool:
	if not is_instance_valid(unit) or unit.is_queued_for_deletion() or unit.hp <= .0 or unit._dying:
		return false
	if unit._atkspeed_source != id or unit._temp_atkspeed_t <= .0 or unit.temp_atkspeed <= 1.0 or unit.temp_atkspeed < unit._aura_atkspeed:
		return false
	if unit.is_captive or unit.garrisoned or unit.hidden_in_reeds or unit._invis_t > .0 or not unit.story_outcome.is_empty():
		return false
	return show.stage.eye.contains(unit.position, 34.) and show.host.in_sight(unit) and show.host.seen(unit.position)

func _figure(show, unit: SagaUnit):
	var fig = show.stage.people.get(unit.entity_id)
	if not is_instance_valid(fig) or fig.u != unit or not fig.is_visible_in_tree() or fig.covered_swing:
		return null
	if not is_instance_valid(fig.body) or not is_instance_valid(fig.body.rig) or fig.body.clip not in ["Attack","BasicStrike","Attack2"]:
		return null
	return fig

func _bind(s: Stroke, fig) -> void:
	var rig: Skeleton3D = fig.body.rig
	s.rig_id = rig.get_instance_id()
	s.ranged = s.unit.is_ranged
	s.bow = s.ranged and fig._bow_draw
	s.axis = Vector3(sin(fig.heading), .0, cos(fig.heading))
	s.side = Vector3(-s.axis.z, .0, s.axis.x)
	if s.ranged or s.id == "mu_chun_r":
		return
	var role: String = fig.body.key.get_file().trim_suffix("_field").trim_suffix("_far")
	role = ROLES.get(role, role)
	var group: Array = March.GROUPS.get(March.leader(role), [])
	if group.is_empty():
		return
	var reduced := BladeEdge.reduced_guard(role, fig.body.key)
	var frame: Array
	var reach: float
	match group[0]:
		"blade", "shield":
			frame = Grasp.POLE if reduced else Grasp.HILT
			reach = .684
		"twin", "pair", "axes":
			frame = Grasp.HANDLE
			reach = .57
		"cudgel":
			frame = CLUB
			reach = .69
			s.slide = Vector2(-.451, .929 - .4)
		"lance", "oar", "mounted", "hook", "lin_chong", "lu_junyi":
			frame = Grasp.POLE
			reach = 1.13
			if group[0] != "mounted": s.slide = Vector2(-.931, .996)
		"ritual":
			frame = Grasp.STAFF
			reach = 1.04
			s.slide = Vector2(-.849, 1.049 - .4)
		_:
			return
	s.bone = rig.find_bone(&"Ritual")
	if s.bone < 0:
		return
	# 握点与锋向沿用游戏装备绑定的静置坐标。每次出手仅做一次逆变换。
	var bind := rig.get_bone_global_rest(s.bone).affine_inverse()
	var line: Vector3 = frame[1]
	s.socket = bind * frame[0]
	if s.slide != Vector2.ZERO:
		s.reach = reach
		s.hand = rig.find_bone(&"Hand.R")
		if s.hand >= 0:
			# 与 river155_staff.pole_fit 的后手握心一致。棍身原点与掌心不是同一点。
			var grip: Vector3 = Grasp.POLE[0] if frame == Grasp.POLE else Grasp.STAFF[0]
			s.palm = rig.get_bone_global_rest(s.hand).affine_inverse() * grip
	if group[0] in ["blade", "shield", "twin"] and role != "dong_ping":
		s.blade = bind * BladeEdge.from_grip(role, group[0] == "twin", reach, reduced) - s.socket
	else:
		s.blade = bind.basis * (line.normalized() * reach)

func _sample(s: Stroke, fig) -> void:
	s.grip = fig.joint("Hand.L" if s.bow else "Hand.R")
	if s.ranged:
		# 只在弓手的托弓手或投手的掷出手附近留痕，不顺着弹道追踪目标。
		s.tip = s.grip + s.axis * (.38 if s.bow else .31)
		return
	if s.bone >= 0:
		var rig: Skeleton3D = fig.body.rig
		var held := rig.global_transform * rig.get_bone_global_pose(s.bone)
		var base := held * s.socket
		var length := held.basis * s.blade
		if s.hand >= 0 and length.length_squared() > .047:
			# 送杆与扫棍会让后手沿杆滑动四十多厘米。只取杆上实际握点，
			# 留出最少四十厘米的亮段，避免把仍在手中的兵器误当成空拳。
			var step := length / s.reach
			var palm := rig.global_transform * rig.get_bone_global_pose(s.hand) * s.palm
			var anchor := Geometry3D.get_closest_point_to_segment(palm, base + step * s.slide.x, base + step * s.slide.y)
			if anchor.distance_squared_to(palm) < .0144:
				s.grip = anchor
				s.tip = base + length
				if s.grip.distance_squared_to(s.tip) < .16 * step.length_squared():
					s.tip = s.grip + step * .4
				return
		if base.distance_squared_to(s.grip) < .17 and length.length_squared() > .047 and length.length_squared() < 2.46:
			s.grip = base
			s.tip = base + length
			return
	# 空手、临时换装或收起的器械只取拳面，不在空中假定一截刀尖。
	var arm: Vector3 = s.grip - fig.joint("Forearm.R")
	s.tip = s.grip + arm.normalized() * .124

func _exposed(show, spot: Vector3) -> bool:
	return show.host.seen(Vector2(spot.x, spot.z) * 16.)

func strike(show, data: Dictionary) -> void:
	var unit: SagaUnit = data.get("unit")
	var id: String = data.get("id", "")
	if not BOOK.has(id) or not _visible(show, unit, id) or not show.handles(id):
		return
	var fig = _figure(show, unit)
	if not fig:
		return
	var s := Stroke.new()
	s.unit = unit
	s.id = id
	s.cost = COST[id]
	if id == "liu_tang_q" and unit.key == "yan_shun":
		s.cost = Vector3i(4, 0, 0)
	elif id == "ruan_xiaoqi_w" and unit.key == "zhang_shun":
		s.cost = Vector3i(3, 0, 0)
	s.at = show.battle.effect_clock
	s.span = minf(float(BOOK[id][0]), maxf(.068, unit._lunge / maxf(.1, unit._swing_speed) + .012))
	_bind(s, fig)
	_sample(s, fig)
	if not _exposed(show, s.grip) or not _exposed(show, s.tip):
		return
	s.old_tip = s.tip
	s.old_grip = s.grip
	live[unit.entity_id] = s

func _nearer(a: Stroke, b: Stroke) -> bool:
	if a.priority != b.priority:
		return a.priority > b.priority
	if a.distance != b.distance:
		return a.distance < b.distance
	return a.unit.entity_id < b.unit.entity_id

func _order(show) -> void:
	var eye = show.stage.eye
	var center: Vector2 = eye.get_viewport().get_visible_rect().get_center()
	if show.stage.layer.visible:
		center.y -= RTSCamera.PANEL_H * .5
	for s in _ready:
		# active_unit() 可能改变选中者，画面层只读当前主控和跟拍者。
		var focus: bool = s.unit == show.battle._active or s.unit == eye._watch_hero
		s.priority = 4 * int(focus) + 2 * int(s.unit.is_hero) + int(s.unit.selected)
		s.distance = center.distance_squared_to(eye.unproject_position(s.grip))
	_ready.sort_custom(_nearer)

func _fits(need: Vector3i, space: Vector3i) -> bool:
	return need.x <= space.x and need.y <= space.y and need.z <= space.z

# 后续还有仪式、箭阵及手部发光。为它们保留至少四分之一的共享池，
# 若上一帧的实际用量更大则按用量再留 32 个。丝带已是最后一批。
func _free(pool, previous_end: int) -> int:
	var later: int = pool.shown - previous_end
	var reserve := maxi(pool.maximum >> 2, later + 32)
	return maxi(0, pool.maximum - pool.count - reserve)

func tick(show, ahead: float) -> void:
	shown = 0
	submitted = 0
	if live.is_empty():
		_end = Vector2i(show.art.lines.count, show.art.orbs.count)
		return
	var now: float = show.battle.effect_clock + ahead
	var pool = show.v.silk._pool
	var space := Vector3i(pool.maximum - pool.count, _free(show.art.lines, _end.x), _free(show.art.orbs, _end.y))
	var need := Vector3i.ZERO
	for key in live.keys():
		var s: Stroke = live[key]
		s.marks = 0
		var t := maxf(.0, (now - s.at) / s.span)
		if t >= 1. or not is_instance_valid(s.unit) or not _visible(show, s.unit, s.id) or not s.unit._pending_done:
			live.erase(key)
			continue
		var fig = _figure(show, s.unit)
		if not fig or fig.body.rig.get_instance_id() != s.rig_id:
			live.erase(key)
			continue
		if not s.bow:
			_sample(s, fig)
			if s.ranged:
				# 萧让、金大坚等投掷后会迅速收手。根部紧贴手背，只有末梢
				# 带少量出手时的惯性。弓手保留箭离弦时的位置。
				s.tip += (s.old_grip - s.grip).limit_length(.26) * (.65 * (1. - t))
		if not _exposed(show, s.old_tip) or not _exposed(show, s.old_grip) or not _exposed(show, s.grip) or not _exposed(show, s.tip):
			live.erase(key)
			continue
		need += s.cost
		s.phase = t
		_ready.append(s)
	# 集齐同一帧后再比较，避免先出手的士兵占走主控者的名额。正常同屏无需排序。
	if _ready.size() > LIMIT or not _fits(need, space):
		_order(show)
	show.v.new_stroke(false)
	for s in _ready:
		if shown >= LIMIT or not _fits(s.cost, space):
			suppressed += 1
			live.erase(s.unit.entity_id)
			continue
		var before: int = show.v.used
		_paint(show.v, s, s.phase)
		s.marks = show.v.used - before
		if s.marks > 0:
			space -= s.cost
			submitted += s.marks
			shown += 1
	_end = Vector2i(show.art.lines.count, show.art.orbs.count)
	_ready.clear()

# 使用现有笔触池，不另外生成灯光、包围角色的几何体或飞行物。
func _paint(v, s: Stroke, t: float) -> void:
	var a := (1. - smoothstep(.17, 1., t)) * (1. if s.unit.is_hero else .81)
	var spread := 1. - (1. - t) * (1. - t)
	var grip := s.grip
	var d := (s.tip - grip).normalized()
	var side := d.cross(UP)
	side = side.normalized() if side.length_squared() > .04 else s.side
	var high := side.cross(d).normalized()
	var tip := s.tip
	# 只追随真实挥动。直刺或低帧率时两个骨点近乎重合，亮锋就收在兵器上。
	var delta := (s.old_tip - tip).limit_length(.98)
	var tail := tip + delta * (1. - .74 * spread)
	if s.ranged:
		tail = grip - d * .097 if s.bow else grip
		tip += d * (.14 * spread)
	elif delta.length_squared() < .019:
		tail = grip.lerp(tip, .17)
	var outside := ((s.old_tip - s.old_grip).normalized() + d).normalized()
	var mid := tail.lerp(tip, .5) + outside * minf(.156, .29 * delta.length_squared())
	var shaft := grip.lerp(tip, .57)
	match s.id:
		"liu_tang_q":
			if s.unit.key == "yan_shun":
				v.ribbon(tail, tip, .17, INK, .91 * a, 4, t)
				for i in 3:
					var hook := grip.lerp(tip, .41 + .24 * i)
					var lift := high * (.11 + .057 * i + .13 * spread)
					v.ribbon(hook - lift - d * .09, hook + lift * .44, .107, BRASS, a, 0, t)
			else:
				v.ribbon(grip + side * .094, grip - d * .19 + high * (.13 + .18 * t), .133, RED, a, 6, t)
				v.ribbon(tail, mid, .143, HOT, .78 * a, 0, t)
				v.ribbon(mid, tip, .205, PALE, a, 0, t)
				v.line(grip.lerp(tip, spread), tip, .034, BRASS, a, 1.28)
		"zhang_shun_r":
			for sign_x: float in [-1., 1.]:
				var fin := side * sign_x * (.117 + .19 * spread)
				v.ribbon(tail + fin, mid - fin * .19, .124, WATER, .84 * a, 2, t)
				v.ribbon(mid - fin * .19, tip + fin * .38, .094, SILVER, a, 2, t)
			v.puff(tip + side * (.083 + t * .31) + UP * (.11 - .29 * t * t), .194, SILVER, a, 2, t)
		"ruan_xiaoqi_w":
			if s.unit.key == "zhang_shun":
				v.ribbon(grip - side * .15, shaft + high * .11, .142, WATER, a, 6, t)
				for sign_x: float in [-1., 1.]:
					var droplet := tip + side * sign_x * (.121 + .29 * t) + UP * (.32 * t * (1. - t) - .24 * t * t)
					v.ribbon(tip.lerp(droplet, .54), droplet, .108, SILVER, a, 2, t)
			else:
				v.ribbon(tip - d * .22, shaft - high * (.13 + .09 * t) - side * .17, .149, RED, a, 6, t)
				v.line(grip.lerp(tip, .31 + .46 * spread), tip, .045, PALE, a, 1.34)
				v.ribbon(grip + high * .071, grip.lerp(tip, .46 + .49 * spread) + high * .05, .113, SILVER, a, 0, t)
		"shi_xiu_r":
			var cloth := side * (.23 + .16 * spread)
			v.ribbon(shaft, tail - cloth - high * .078, .183, WINE, a, 6, t)
			v.ribbon(shaft + high * .043, tail + cloth * .64 + high * .19, .136, RED, a, 6, t)
			v.line(shaft, tip, .034, BRASS, a, 1.08)
			v.glow(grip, .257 - .105 * spread, PALE, a * (1. - t), 1.29)
		"xiao_rang_r":
			var hook := tip + side * (.09 + .13 * spread) + high * .15 - d * .082
			v.ribbon(tail, mid, .213, INK, a, 4, t)
			v.ribbon(mid, tip, .146, INK, a, 4, t)
			v.ribbon(tip, hook, .108, BRASS, a, 4, t)
			v.line(tail + high * .048, tip + high * .048, .032, PALE, .92 * a, 1.3)
		"wang_ying_e":
			var beat := sin(PI * spread)
			v.ribbon(grip - d * .11, grip.lerp(tip, .68 + .32 * beat), .115 + .119 * beat, WINE, a, 3, t)
			var pulse := grip.lerp(tip, .29 + .67 * spread)
			v.line(pulse - high * .143, pulse + d * .061, .051, RED, a, 1.4)
			v.line(pulse + d * .061, pulse + high * .117, .037, PALE, a, 1.26)
			v.glow(grip, .134 + .152 * absf(cos(t * 6.84)), RED, a, 1.12)
		"xiang_chong_r":
			for i in 4:
				var phase := i * PI * .5 + 1.31 * spread
				var dart := (side * cos(phase) + high * sin(phase)) * (.164 + .102 * (1. - spread))
				v.ribbon(shaft + dart - d * .151, tip + dart * .31, .084, BRASS if i % 2 else SILVER, a, 0, t)
			v.line(shaft, tip, .04, PALE, a, 1.28)
		"jin_dajian_r":
			for i in 2:
				var stop := grip + d * (.044 + .19 * i)
				var tooth := side * (.185 - .132 * smoothstep(.16 * i, .43 + .23 * i, t))
				v.line(stop + tooth, stop + high * .093, .048, BRASS, a)
				v.line(stop + high * .093, stop - tooth, .048, HOT, a)
			v.ribbon(grip, tip, .114, INDIGO, a, 0, t)
			v.puff(tip + high * .08, .29, PALE, a, 0, t)
		"tao_zongwang_r":
			for i in 3:
				var depth := (.07 + .126 * sin(clampf(t * 1.7 - .18 * i, .0, 1.) * PI))
				var plate := grip.lerp(tip, .34 + .28 * i)
				v.ribbon(plate - side * .14 - d * .083, plate + high * depth + side * .058, .167, HOT, a, 0, t)
			v.ribbon(tail, tip, .249, RED, a * .62, 3, t)
		"ding_desun_e":
			v.line(grip - d * .207, shaft, .041, RED, a, 1.14)
			v.ribbon(tip, mid + high * .139, .23, HOT, a, 3, t)
			v.ribbon(mid + high * .139, tail + high * (.16 + spread * .18), .166, RED, a, 3, t)
			v.glow(tip + UP * (.057 + .138 * spread) + side * .113, .134, HOT, a, 1.19)
		"mu_chun_r":
			v.puff(tip, .326 - .103 * t, BRASS, a, 0, t)
			var elbow := grip - d * .32
			v.ribbon(grip + side * .055, elbow + side * (.087 + .16 * t), .123, RED, a, 6, t)
			v.ribbon(grip - side * .058, elbow - side * .113 + high * (.18 - .26 * t), .098, PALE, a, 6, t)
			v.line(grip - d * .169 + high * .077, tip, .031, PALE, a, 1.23)
		"shi_en_w":
			var offset := high * (.085 + .23 * spread)
			v.ribbon(tail - offset, tip - offset * .22, .134, WATER, a * .79, 0, t)
			v.ribbon(tail + offset * .41, tip, .103, SILVER, a, 0, t)
			v.puff(grip, .192, PALE, a * .73, 0, t)
		"zou_run_q":
			v.line(tail, tip, .042, PALE, a, 1.07)
			for i in 4:
				var vane := side * (1. if i % 2 else -1.) * (.102 + .18 * (1. - spread))
				var root := tail.lerp(tip, .24 + .185 * i)
				v.ribbon(root - d * .149 + vane, root, .094, SILVER if i % 2 else BRASS, a, 4, t)
		"wang_dingliu_w":
			var pole := high * (.149 - .065 * spread)
			v.glow(grip - pole, .152, STORM, a, 1.09)
			v.glow(tip + pole, .171, SILVER, a, 1.18)
			v.ribbon(grip - pole, tip + pole, .202, STORM, a, 5, t)
			v.ribbon(shaft, tip - side * (.129 + .147 * t), .091, WATER, .83 * a, 5, t)
		"duan_jingzhu_w":
			v.ribbon(tail, mid, .104, HOT, a, 0, t)
			v.ribbon(mid, tip, .147, PALE, a, 0, t)
			for i in 3:
				var feather := high * (.251 - .046 * i) * (1. - .68 * spread) + side * (.13 - .054 * i)
				var spine := grip.lerp(tip, .39 + .27 * i)
				v.ribbon(spine + feather - d * (.246 - .038 * i), spine, .109, BRASS, a, 0, t)
