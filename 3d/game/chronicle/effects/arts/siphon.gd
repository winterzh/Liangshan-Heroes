extends RefCounted
## 普攻结算之后的回流。只沿攻击者本人正在挥动的武器和手臂走，不从
## 目标位置拉线。只收实际治疗量，不推算伤害、倍率、在途箭或剩余血量。
const Motion = preload("res://chronicle/ensemble/motion74.gd")
const Grasp = preload("res://chronicle/ensemble/presence/grasp.gd")
const BOOK := {
	"guan_fury": [.29, "普攻吸血时栾廷玉的断扣反咬双棒，童贯的朱印缩回令牌"],
	"li_fury": [.32, "普攻吸血时双斧灼亮两枚断环，链扣错拍倒滑入掌"],
	"hu_yanzhuo_r": [.30, "普攻吸血时双鞭的金节逐段逆亮，赤火沿鞭脊退回护手"],
	"lu_zhishen_w": [.34, "原招不吸血，仅配置吸血且普攻实际回复时金珠循禅杖回落"],
	"ruan_brother_e": [.33, "普攻吸血时刀背泛起碧水，绯色水滴起落两次后溅入腕间"],
	"yang_xiong_q": [.29, "普攻吸血时刃脊熔金退至护手，碎炭卷入暗红胸火"],
	"tong_wei_e": [.31, "普攻吸血时两弯紫牙衔住魂珠，沿刀背收至掌中化烟"],
	"mu_chun_e": [.27, "普攻吸血时刀背赤线收至虎口，两股青红绷带交错束紧前臂"],
	"song_wan_w": [.34, "普攻吸血时枪身挑起三片冰蓝魂甲，向肩头依次合拢"],
	"xue_yong_q": [.27, "普攻吸血时棍端三棱折出异色光束，错位重合于握棍处"],
	"zou_yuan_r": [.34, "普攻吸血时血流绕刀逆绞，三片翻转的暗鳞贴回手背"],
	"cai_qing_r": [.35, "箭矢命中并吸血时两端弓梢卷回绯瓣，花丝沿持弓臂收拢"],
	"wu_kick": [.28, "普攻吸血时双刃一高一低挑回酒色月牙，依次扣入双腕"],
	"li_rage": [.26, "普攻吸血时两片斧口各甩出一串血珠，先散开再收回虎口"],
	"lu_junyi_r": [.30, "普攻吸血时长兵上三道短促金刃逆行，前后握点接力亮起"],
	"huang_xin_w": [.27, "普攻吸血时两片绛色弯钩沿刀锋收窄，扣住腕上一点金光"],
	"peng_qi_r": [.29, "普攻吸血时交叉赤筋在锋前绷直，断梢弹回刀柄"],
	"gong_wang_e": [.34, "普攻吸血时紫色魂索自枪脊垂下，魂珠滑向掌心拉直细索"],
	"shi_yong_q": [.31, "普攻吸血时锤端卷起一弧晨光，三点金砂沿柄错落回弹"],
}
# 先收齐同帧真实命中，再按现身位置分配回流。不因兵器编号或结算顺序挤掉主控。
const LIMIT := 32
const JOIN := .13
# 各招实例上界为丝带和点团、细线、柔光、刀弧。附件单独占用本类批次。
const COST := {
	"guan_fury":Vector4i(1, 4, 2, 0), "li_fury":Vector4i(2, 2, 4, 0), "hu_yanzhuo_r":Vector4i(2, 8, 2, 0),
	"lu_zhishen_w":Vector4i(0, 1, 5, 0), "ruan_brother_e":Vector4i(2, 3, 3, 0), "yang_xiong_q":Vector4i(3, 1, 3, 0),
	"tong_wei_e":Vector4i(2, 2, 1, 2), "mu_chun_e":Vector4i(10, 0, 3, 0), "song_wan_w":Vector4i(3, 1, 3, 0),
	"xue_yong_q":Vector4i(0, 6, 1, 0), "zou_yuan_r":Vector4i(8, 0, 1, 0), "cai_qing_r":Vector4i(4, 2, 3, 0),
	"wu_kick":Vector4i(6, 2, 2, 0), "li_rage":Vector4i(0, 6, 6, 0), "lu_junyi_r":Vector4i(1, 6, 3, 0),
	"huang_xin_w":Vector4i(2, 2, 1, 0), "peng_qi_r":Vector4i(2, 4, 3, 0), "gong_wang_e":Vector4i(3, 4, 1, 0),
	"shi_yong_q":Vector4i(4, 3, 3, 1),
}
const TRAYS := {
	"guan_fury":["link", 4], "li_fury":["link", 2], "lu_zhishen_w":["lotus", 1],
	"yang_xiong_q":["chunk", 3], "song_wan_w":["scale", 3], "xue_yong_q":["crystal", 3],
	"zou_yuan_r":["scale", 3], "cai_qing_r":["petal", 2], "huang_xin_w":["hook", 2],
}
const UP := Vector3.UP
const HEAT := Color("ffcf8a")
const MILK := Color("ffefd2")
const RUBY := Color("ed3140")
const AMBER := Color("fa9e35")
const PINK := Color("ff6b81")
const AQUA := Color("64e9ce")
const SKY := Color("83d5ff")
const WINE := Color("8d163d")
const VIOLET := Color("bd88fc")
const BONES := [&"Hand.R", &"Hand.L", &"Chest", &"Forearm.R", &"Forearm.L", &"UpperArm.R", &"Ritual"]
var live := {}
var shown := 0
var submitted := 0
var reduced := 0
var _end := Vector3i.ZERO
var _visible_hits: Array[Trace] = []

class Trace:
	var actor: SagaUnit
	var id: String
	var born: float
	var span: float
	var amount: float
	var rig: Skeleton3D
	var joints := PackedInt32Array()
	var shaft: Vector3
	var second: Vector3
	var bow := false
	var paired := false
	var pos: Vector3
	var forward: Vector3
	var side: Vector3
	var hand: Vector3
	var left: Vector3
	var elbow: Vector3
	var fore: Vector3
	var shoulder: Vector3
	var chest: Vector3
	var tip: Vector3
	var other: Vector3
	var u: float
	var gain: float
	var width := 1.
	var accent := 1.
	var alpha: float
	var light := false
	var priority: int
	var distance: float

func _visible(show, actor: SagaUnit) -> bool:
	return actor.hp > .0 and not actor._dying and not actor.is_queued_for_deletion() \
			and actor._trait_visible() and show.host.in_sight(actor) and show.host.seen(actor.position) \
			and show.stage.eye.contains(actor.position, 45.)

func contact(show, data: Dictionary) -> void:
	var id := str(data.get("id", ""))
	var amount := float(data.get("restored", .0))
	if id not in BOOK or not is_finite(amount) or amount <= .0: return
	if not is_instance_valid(data.get("caster")) or not is_instance_valid(data.get("target_unit")): return
	var actor: SagaUnit = data.caster
	var victim: SagaUnit = data.target_unit
	if actor._lifesteal_source != id or actor._temp_lifesteal_t <= .0 or actor.temp_lifesteal <= .0: return
	# 击杀同样可以有真实回复，故目标检验视野而不以其剩余血量作门槛。
	if not _visible(show, actor) or not victim._trait_visible() or not show.host.seen(victim.position): return
	var key := actor.entity_id
	var now: float = show.battle.effect_clock
	var old: Trace = live.get(key)
	if old and old.actor == actor and old.id == id and now >= old.born and now - old.born < JOIN:
		old.amount += amount
		return
	var f := Trace.new()
	f.actor = actor
	f.id = id
	f.amount = amount
	f.born = now
	f.span = BOOK[id][0]
	live[key] = f

# Human_02 模型静止空间的握柄、刃脊和弓梢。LOD 或装束换骨时重新绑定。
# 右手兵器蒙在 Ritual，双持的第二件与弓均在 Hand.L，不以人物朝向代替。
func _bind(f: Trace, rig: Skeleton3D, model: String) -> bool:
	f.rig = null
	f.joints.clear()
	for part in BONES:
		var idx := rig.find_bone(part)
		if idx < 0: return false
		f.joints.append(idx)
	var role := model.get_file().trim_suffix("_field").trim_suffix("_far")
	var kit: Array = Motion.GROUPS.get(Motion.leader(role), [])
	var style := str(kit[0]) if not kit.is_empty() else ""
	f.bow = style == "bow"
	f.paired = style in ["axes", "pair", "twin"]
	var grasp: Array = Grasp.HILT
	var length := .79
	match style:
		"lance", "hook", "oar", "lu_junyi", "lin_chong", "mounted":
			grasp = Grasp.POLE
			length = 1.12
		"ritual":
			grasp = Grasp.STAFF
			length = 1.05
		"axes", "pair", "twin":
			grasp = Grasp.HANDLE
			length = .431 if style == "axes" else .699
		"cudgel":
			grasp = [Vector3(-.37, .842, .147), Vector3(-.126, -.544, .83)]
			length = .87
		"scholar":
			grasp = Grasp.ROLL
			length = .23
		"fists", "none", "carried", "bound", "":
			length = .0
	var station: Vector3 = grasp[0] + grasp[1].normalized() * length
	var left_rest := rig.get_bone_global_rest(f.joints[1]).affine_inverse()
	if f.bow:
		var bow := Vector3(.378, .858, .144)
		var dressed := Basis(Vector3.RIGHT, deg_to_rad(67.))
		f.shaft = left_rest * (bow + dressed * Vector3(.031 * .579, .579, -.157))
		f.second = left_rest * (bow + dressed * Vector3(.031 * .579, -.579, -.157))
	else:
		f.shaft = rig.get_bone_global_rest(f.joints[6]).affine_inverse() * station
		f.second = left_rest * Vector3(-station.x, station.y, station.z)
	f.rig = rig
	return true

func _pose(f: Trace, person) -> bool:
	var rig: Skeleton3D = person.body.rig
	if not rig: return false
	if f.rig != rig and not _bind(f, rig, person.body.key): return false
	var world := rig.global_transform
	var ids := f.joints
	var left_bone := world * rig.get_bone_global_pose(ids[1])
	f.pos = person.global_position
	f.forward = Vector3(sin(person.heading), .0, cos(person.heading))
	f.side = UP.cross(f.forward)
	f.hand = world * rig.get_bone_global_pose(ids[0]).origin
	f.left = left_bone.origin
	f.elbow = world * rig.get_bone_global_pose(ids[3]).origin
	f.fore = world * rig.get_bone_global_pose(ids[4]).origin
	f.shoulder = world * rig.get_bone_global_pose(ids[5]).origin
	f.chest = world * rig.get_bone_global_pose(ids[2]).origin + f.forward * .18 + UP * .075
	f.other = left_bone * f.second if f.bow or f.paired else f.left
	if f.bow:
		f.tip = left_bone * f.shaft
	else:
		var weapon := world * rig.get_bone_global_pose(ids[6])
		f.tip = weapon * f.shaft if weapon.basis.z.length_squared() > .2 else f.hand
		if f.tip.distance_squared_to(f.hand) > 2.9: f.tip = f.hand
	return f.tip.is_finite() and f.other.is_finite() and f.chest.is_finite()

func _ordered(a: Trace, b: Trace) -> bool:
	if a.priority != b.priority: return a.priority > b.priority
	if a.distance != b.distance: return a.distance < b.distance
	return a.actor.entity_id < b.actor.entity_id

func _prioritize(show) -> void:
	var eye = show.stage.eye
	var screen: Rect2 = eye.get_viewport().get_visible_rect()
	if show.stage.layer.visible: screen.size.y -= RTSCamera.PANEL_H
	for f in _visible_hits:
		var who := f.actor
		var point: Vector2 = eye.unproject_position(f.chest)
		var control: bool = who == show.battle._active or who == eye._watch_hero
		f.priority = 8 * int(screen.has_point(point)) + 4 * int(control) + 2 * int(who.is_hero) + int(who.selected)
		f.distance = point.distance_squared_to(screen.get_center())
	_visible_hits.sort_custom(_ordered)

func _fits(cost: Vector4i, room: Vector4i) -> bool:
	return cost.x <= room.x and cost.y <= room.y and cost.z <= room.z and cost.w <= room.w

# 后续还有攻速笔触、真箭、法阵等。留出至少四分之一的主池，
# 以及一批齐射的空间。上帧主体占用更大时按实用量预留。
func _room(pool, last: int, volley: int) -> int:
	var reserve := maxi((pool.maximum >> 2) + volley, pool.shown - last + 32)
	return maxi(0, pool.maximum - pool.count - reserve)

func _tray_room(v, f: Trace) -> bool:
	if f.id not in TRAYS: return true
	var supply: Array = TRAYS[f.id]
	if f.id == "guan_fury" and f.actor.key == "tong_guan": supply = ["seal", 1]
	var tray = v.parts.get(supply[0])
	return not tray or tray.n + supply[1] <= tray.limit

# 共用池紧张时仍保留该招配色和回流速度，贴同一把兵器收回，不挪用主体余量。
func _thread(v, f: Trace) -> void:
	var hue := RUBY
	match f.id:
		"ruan_brother_e", "mu_chun_e": hue = AQUA
		"tong_wei_e", "gong_wang_e", "wu_kick": hue = VIOLET
		"song_wan_w", "xue_yong_q": hue = SKY
		"li_fury", "hu_yanzhuo_r", "shi_yong_q", "lu_junyi_r", "lu_zhishen_w", "yang_xiong_q": hue = AMBER
		"cai_qing_r", "huang_xin_w", "peng_qi_r": hue = PINK
	var t := smoothstep(.0, .91, f.u)
	var grip := f.left if f.bow else f.hand
	var a := _curve(f.tip, grip, UP * .088, t)
	var b := _curve(f.tip, grip, UP * .088, maxf(.0, t - .41))
	v.ribbon(b, a, .116 * f.width, hue, f.alpha, 6, f.u)
	v.puff(a, .136, hue, f.alpha, 3, f.u)

func _seen(show, p: Vector3) -> bool:
	return show.host.seen(Vector2(p.x, p.z) * 16.)

func tick(show, ahead: float) -> void:
	shown = 0
	submitted = 0
	reduced = 0
	if live.is_empty():
		_end = Vector3i(show.art.lines.count, show.art.orbs.count, show.art.ribbons.count)
		return
	var now: float = show.battle.effect_clock + ahead
	var silk = show.v.silk._pool
	var room := Vector4i(maxi(0, silk.maximum - silk.count - 144),
			_room(show.art.lines, _end.x, 64), _room(show.art.orbs, _end.y, 64), _room(show.art.ribbons, _end.z, 0))
	var need := Vector4i.ZERO
	for key in live.keys():
		var f: Trace = live[key]
		f.u = (now - f.born) / f.span
		if f.u < .0 or f.u >= 1. or not is_instance_valid(f.actor) or not _visible(show, f.actor):
			live.erase(key)
			continue
		var person = show.stage.people.get(key)
		if not is_instance_valid(person) or person.u != f.actor or not person.is_visible_in_tree() or not person.body \
				or not _pose(f, person) or not _seen(show, f.pos) or not _seen(show, f.hand) or not _seen(show, f.tip) \
				or ((f.bow or f.paired) and (not _seen(show, f.left) or not _seen(show, f.other))):
			live.erase(key)
			continue
		# 小额截断的吸血只留细微反光，绝不把满血空击画成回流。
		# 只给细线、握柄饰件和锋端补宽度，保持刃长、手腕位置和透明度不变。
		var eye: Camera3D = show.stage.eye
		var depth := eye.global_basis.z.dot(eye.global_position - f.chest)
		f.width = 1. + .54 * smoothstep(12., 41., depth)
		f.accent = sqrt(f.width)
		f.gain = sqrt(clampf(f.amount / maxf(1., f.actor.max_hp * .075), .0, 1.))
		f.alpha = (.34 + .66 * f.gain) * (1. - smoothstep(.71, 1., f.u))
		_visible_hits.append(f)
		need += COST[f.id]
	if _visible_hits.size() > LIMIT or not _fits(need, room):
		_prioritize(show)
	show.v.new_stroke(false)
	for f in _visible_hits:
		var cost: Vector4i = COST[f.id]
		if not _fits(cost, room) or not _tray_room(show.v, f): f.light = true
		if f.light: cost = Vector4i(2, 0, 0, 0)
		if shown >= LIMIT or not _fits(cost, room):
			live.erase(f.actor.entity_id)
			continue
		var initial: int = show.v.used
		if f.light:
			_thread(show.v, f)
			reduced += 1
		else:
			_draw(show.v, f)
		var used: int = show.v.used - initial
		if used > 0:
			room -= cost
			submitted += used
			shown += 1
	_visible_hits.clear()
	_end = Vector3i(show.art.lines.count, show.art.orbs.count, show.art.ribbons.count)

static func _curve(a: Vector3, b: Vector3, lift: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + lift * (4. * t * (1. - t))

# 只画正在掠过的一小段，开放的尾端和窄高光随本次实际回复量衰减。
static func _jet(v, f: Trace, a: Vector3, b: Vector3, lift: Vector3, t: float,
		tint: Color, width: float, mode: int, core := MILK) -> void:
	if t < .0 or t > 1.: return
	var head := _curve(a, b, lift, t)
	var tail := _curve(a, b, lift, maxf(.0, t - .38))
	var mid := _curve(a, b, lift, maxf(.0, t - .16))
	var size := width * f.width * (.76 + .24 * f.gain)
	v.ribbon(tail, mid, size * .77, tint, f.alpha * .65, mode, f.u)
	v.ribbon(mid, head, size, tint, f.alpha, mode, f.u)
	v.glow(head, width * f.accent * 1.11, core, f.alpha, 1.5)

func _draw(v, f: Trace) -> void:
	match f.id:
		"guan_fury": _desperate(v, f)
		"li_fury": _chain(v, f)
		"hu_yanzhuo_r": _whips(v, f)
		"lu_zhishen_w": _beads(v, f)
		"ruan_brother_e": _water(v, f)
		"yang_xiong_q": _furnace(v, f)
		"tong_wei_e": _fangs(v, f)
		"mu_chun_e": _bindings(v, f)
		"song_wan_w": _armor(v, f)
		"xue_yong_q": _prism(v, f)
		"zou_yuan_r": _scales(v, f)
		"cai_qing_r": _petals(v, f)
		"wu_kick": _crescent(v, f)
		"li_rage": _spray(v, f)
		"lu_junyi_r": _lance(v, f)
		"huang_xin_w": _clasp(v, f)
		"peng_qi_r": _sinew(v, f)
		"gong_wang_e": _cord(v, f)
		"shi_yong_q": _dawn(v, f)

func _desperate(v, f: Trace) -> void:
	# 共用官军技能。童贯收朱令，栾廷玉的双兵在锁扣咬合处各震一下。
	var t := smoothstep(.0, .91, f.u)
	if f.actor.key == "tong_guan":
		var p := _curve(f.tip, f.hand, UP * .17, t)
		var r := (.15 - .094 * t) * f.accent * (.78 + .22 * f.gain)
		var a := f.side.rotated(f.forward, 1.3 * (1. - t)) * r
		var b := a.cross(f.forward)
		for signum: float in [-1., 1.]:
			v.line(p + signum * (a + b), p + signum * (a - b), .029 * f.width, RUBY, f.alpha, 1.2)
			v.line(p + signum * (a - b), p - signum * (a + b), .026 * f.width, HEAT, f.alpha)
		v.item("seal", p, -f.forward, (.20 - .078 * t) * f.accent, AMBER, f.alpha, t * 1.3)
		v.ribbon(f.tip, p, .112 * f.width, RUBY, f.alpha * .79, 4, t)
		return
	for j in 2:
		var tip := f.tip if j == 0 else f.other
		var hand := f.hand if j == 0 else f.left
		var side := f.side * (1. if j else -1.)
		var center := tip.lerp(hand, t)
		var jaw := side * (.135 * (1. - t) + .026)
		v.item("link", center + jaw, UP + side * (1. - t), .18 * f.accent, Color("875d50"), f.alpha, 1.6 * t)
		v.item("link", center - jaw, UP - side * (1. - t), .16 * f.accent, Color("b67338"), f.alpha, -1.7 * t)
		v.line(center + jaw, center - jaw, .032 * f.width, RUBY, f.alpha, 1.5)
		v.glow(center, .095 + .115 * t, HEAT, f.alpha * (.4 + .54 * t), 1.46)

func _chain(v, f: Trace) -> void:
	for j in 2:
		var a := f.tip if j == 0 else f.other
		var b := f.hand if j == 0 else f.left
		var t := clampf((f.u - j * .12) * 1.21, .0, 1.)
		var p := _curve(a, b, -UP * .125, t * t)
		var q := _curve(a, b, -UP * .125, maxf(.0, t * t - .20))
		var side := f.side if j == 0 else -f.side
		v.item("link", p, a - b + side * .06, .20 * f.accent, AMBER, f.alpha, j + t * 2.5)
		v.ribbon(q, p, .125 * f.width, RUBY, f.alpha, 3, t)
		v.line(p, p + side * .087 - UP * (.07 * t), .024 * f.width, HEAT, f.alpha)
		v.glow(p, .11 + .09 * t, Color("ff6623"), f.alpha, 1.45)
		v.glow(q - side * .07 + UP * (.105 * t), .055, HEAT, f.alpha)

func _whips(v, f: Trace) -> void:
	for j in 2:
		var a := f.tip if j == 0 else f.other
		var b := f.hand if j == 0 else f.left
		var t := clampf((f.u - .06 * j) * 1.13, .0, 1.)
		var across := ((a - b).normalized().cross(UP) + f.side * .29).normalized()
		for k in 4:
			var x := k * .234 + .075
			var lit := maxf(.0, 1. - absf(t - x) * 3.68)
			var p := a.lerp(b, x)
			var half := across * (.058 + .042 * lit) * f.accent
			v.line(p - half, p + half, .034 * f.width, HEAT, f.alpha * lit, 1.64)
		var lead := a.lerp(b, t)
		v.ribbon(a.lerp(b, maxf(.0, t - .58)), lead, .118 * f.width, RUBY, f.alpha, 3, t)
		v.glow(lead, .145, AMBER, f.alpha, 1.55)

func _beads(v, f: Trace) -> void:
	var lead := f.tip.lerp(f.hand, smoothstep(.0, .82, f.u))
	v.line(f.tip, lead, .023 * f.width, AMBER, f.alpha * .75)
	for k in 5:
		var t := clampf(1.21 * f.u - .064 * k, .0, 1.)
		var p := _curve(f.tip, f.hand, (f.side * .065 - UP * .09) * (1. + k * .1), t)
		v.glow(p, (.099 - .006 * k) * f.accent, MILK if k % 2 else HEAT, f.alpha, 1.34)
	v.item("lotus", lead, f.forward, .196 * f.accent, HEAT, f.alpha * smoothstep(.23, .56, f.u), .91 * f.u)

func _water(v, f: Trace) -> void:
	var t := smoothstep(.0, .92, f.u)
	var river := f.tip.lerp(f.hand, t)
	v.ribbon(f.tip.lerp(f.hand, maxf(.0, t - .6)), river, .18 * f.width, AQUA, f.alpha, 2, t)
	for j in 3:
		var step := clampf(f.u * 1.22 - j * .103, .0, 1.)
		var rise := absf(sin(TAU * step)) * (.18 - .085 * step)
		var drop := f.tip.lerp(f.hand, step) + UP * rise + f.side * ((j - 1.) * .085 * (1. - step))
		v.glow(drop, (.10 - j * .012) * f.accent, PINK, f.alpha, 1.36)
		v.line(drop, drop - UP * (.031 + .24 * rise), .022 * f.width, MILK, f.alpha)
	if t > .62:
		v.puff(f.hand + UP * .048, .25, AQUA, f.alpha * .76, 2, (t - .62) / .38)

func _furnace(v, f: Trace) -> void:
	var t := smoothstep(.0, .69, f.u)
	var edge := f.tip.lerp(f.hand, t)
	var tail := f.tip.lerp(f.hand, maxf(.0, t - .46))
	v.ribbon(tail, edge, .119 * f.width, Color("ba3126"), f.alpha * .9, 3, f.u)
	v.line(tail, edge, .043 * f.width, AMBER, f.alpha, 1.5)
	v.puff(edge, .192, Color("ed601a"), f.alpha, 3, t * .85)
	for j in 3:
		var s := clampf((f.u - .27 - .062 * j) * 1.7, .0, 1.)
		var p := _curve(edge, f.chest, f.side * ((j - 1.) * .17) + UP * (.19 - .061 * j), s)
		v.item("chunk", p, f.forward, .101 * f.accent, Color("873624"), f.alpha, s * 5. + j)
		v.glow(p + UP * .028, .088 * f.accent, HEAT, f.alpha, 1.5)
	v.puff(f.chest, .224, RUBY, f.alpha * smoothstep(.54, .8, f.u), 3, f.u)

func _fangs(v, f: Trace) -> void:
	var t := smoothstep(.06, .9, f.u)
	var p := _curve(f.tip, f.hand, UP * .085, t)
	var angle := atan2(f.forward.z, f.forward.x)
	for j in 2:
		var signum := 1. if j else -1.
		var jaw := p + f.side * signum * (.154 - .095 * t) * f.accent
		v.arc(jaw, angle + signum * (1.69 - .9 * t), .192 * f.accent, VIOLET, .58 * signum, f.alpha * .84, 1.1)
		v.line(jaw + UP * .05, p - f.forward * .032, .031 * f.width, Color("e4b8ed"), f.alpha)
	v.puff(p, .237 * f.accent, Color("663f8a"), f.alpha * .91, 4, f.u)
	v.glow(p, .151 * f.accent, PINK, f.alpha, 1.66)
	v.puff(f.hand + UP * ((t - .43) * .159), .29, VIOLET, f.alpha * smoothstep(.46, .83, t), 1, f.u)

func _bindings(v, f: Trace) -> void:
	var along := (f.elbow - f.hand).normalized()
	var x := along.cross(UP)
	if x.length_squared() < .001: x = along.cross(f.forward)
	x = x.normalized()
	var y := along.cross(x)
	if f.u <= .46:
		_jet(v, f, f.tip, f.hand, UP * .053, f.u / .46, RUBY, .106, 6, AQUA)
	if f.u < .27: return
	var t := smoothstep(.27, .89, f.u)
	for signum: float in [-1., 1.]:
		var prev := f.hand
		for j in 4:
			var s := (j + 1.) * .25 * t
			var angle := s * 5.77 * signum + 1.8
			var point := f.hand.lerp(f.elbow, s) + (x * cos(angle) + y * sin(angle)) * (.143 - .046 * t)
			v.ribbon(prev, point, .072 * f.width, RUBY if signum > .0 else AQUA, f.alpha * .92, 6, f.u)
			prev = point
		v.glow(prev, .111, AQUA, f.alpha, 1.4)

func _armor(v, f: Trace) -> void:
	var center := f.shoulder - f.side * .085 + UP * .083
	for k in 3:
		var t := clampf(f.u * 1.37 - k * .153, .0, 1.)
		var from := f.tip.lerp(f.hand, .235 * k)
		var dock := center - UP * (.062 * k)
		var p := _curve(from, dock, UP * (.32 + .12 * k) - f.side * .083, t)
		v.item("scale", p, f.forward + UP * (1. - t), (.237 - .017 * k) * f.accent, SKY, f.alpha, 1.04 * (1. - t))
		v.ribbon(p, p + UP * (.121 - t * .063) + f.forward * .091, .148 * f.width, SKY, f.alpha * .8, 7, f.u)
		v.glow(p + f.forward * .051, .101 * f.accent, MILK, f.alpha, 1.43)
	v.line(center, center - UP * .187, .035 * f.width, SKY, f.alpha * smoothstep(.48, .77, f.u), 1.5)

func _prism(v, f: Trace) -> void:
	var t := smoothstep(.0, .96, f.u)
	var p := _curve(f.tip, f.hand, UP * .091, t)
	for k in 3:
		var color: Color = [Color("f49bb0"), Color("9eedcf"), Color("93caff")][k]
		var bend := (f.side + UP * .34) * ((k - 1.) * .17 * sin(PI * t))
		var q := p + bend
		v.line(f.tip.lerp(p, .54), q, .026 * f.width, color, f.alpha, 1.3)
		v.line(q, f.hand, .019 * f.width, color, .77 * f.alpha, 1.24)
		v.item("crystal", q, UP + f.side * (k - 1.), .155 * f.accent, color, f.alpha, t * 2.66)
	v.glow(p, .166, SKY, f.alpha, 1.32)

func _scales(v, f: Trace) -> void:
	var t := smoothstep(.0, .93, f.u)
	for j in 2:
		var start := f.tip
		for k in 4:
			var along := (k + 1.) * .25 * t
			var angle := along * (TAU + .65) - t * 4. + PI * j
			var rise := (UP * sin(angle) + f.side * cos(angle)) * (.128 * sin(PI * along))
			var at := f.tip.lerp(f.hand, along) + rise
			v.ribbon(start, at, .083 * f.width, PINK if j else WINE, f.alpha * .94, 6, f.u)
			start = at
	for k in 3:
		var s := clampf(f.u * 1.16 - .089 * k, .0, 1.)
		var station := f.tip.lerp(f.hand, s) + UP * (.088 * sin(s * PI) + .043)
		v.item("scale", station, f.forward, .179 * f.accent, RUBY, f.alpha, .98 * k - 5.3 * s)
	v.glow(f.tip.lerp(f.hand, t), .144, RUBY, f.alpha, 1.52)

func _petals(v, f: Trace) -> void:
	# 中箭时射手可能早已收弓。沿当帧两弓梢收束，绝不拉出第二支箭。
	for j in 2:
		var t := clampf(f.u * 1.39 - .105 * j, .0, 1.)
		var a := f.tip if j == 0 else f.other
		var lift := f.forward * .136 + f.side * (.183 if j else -.183) + UP * (.071 if j else -.071)
		var p := _curve(a, f.left, lift, t)
		var origin := a.lerp(f.left, .35 * t)
		v.ribbon(origin, p, .117 * f.width, PINK if j else RUBY, f.alpha, 6, f.u)
		v.line(origin, p, .021 * f.width, Color("ffd0b9"), f.alpha, 1.25)
		v.item("petal", p, lift, .216 * f.accent, PINK, f.alpha, t * 4.35 + j)
		v.glow(p + UP * .026, .111 * f.accent, HEAT, f.alpha, 1.43)
	if f.u > .49:
		_jet(v, f, f.left, f.fore, UP * .081, (f.u - .49) / .51, PINK, .099, 6)

func _crescent(v, f: Trace) -> void:
	for j in 2:
		var t := clampf(1.32 * f.u - j * .255, .0, 1.)
		var tip := f.tip if j == 0 else f.other
		var wrist := f.hand if j == 0 else f.left
		# 成对的弧从刃尖向护手滑，两端都咬在兵器上。沿刀脊取法线，
		# 让向上挑起的第二刀仍有侧弧，不把整轮刀光悬在握点上方。
		var axis := (tip - wrist).normalized()
		var bend := axis.cross(f.side) + (UP - axis * axis.y) * .22
		var a := tip.lerp(wrist, maxf(.05, t - .236))
		var b := tip.lerp(wrist, minf(.98, t + .246))
		var rise := bend * a.distance_to(b) * (.201 if not j else -.197)
		var p := a.lerp(b, .30) + rise
		var q := a.lerp(b, .66) + rise * .79
		var tint := HEAT if j else Color("bdaaff")
		v.ribbon(a, p, .064 * f.width, tint, f.alpha, 0, f.u)
		v.ribbon(p, q, .127 * f.width, tint, f.alpha, 0, f.u)
		v.ribbon(q, b, .073 * f.width, tint, f.alpha, 0, f.u)
		v.line(p, q, .021 * f.width, MILK, f.alpha * .89)
		v.glow(a.lerp(b, .61), .114 * f.accent, tint, f.alpha, 1.47)

func _spray(v, f: Trace) -> void:
	for j in 2:
		var a := f.tip if j == 0 else f.other
		var b := f.hand if j == 0 else f.left
		for k in 3:
			var t := clampf(f.u * 1.21 - .08 * k, .0, 1.)
			var rise := UP * (.19 - .073 * k) + f.side * ((.16 - .04 * k) * (-1. if j else 1.))
			var p := _curve(a, b, rise, t)
			var tail := _curve(a, b, rise, maxf(.0, t - .207))
			v.line(tail, p, (.034 - .006 * k) * f.width, RUBY, f.alpha, 1.2)
			v.glow(p, (.104 - .013 * k) * f.accent, PINK if k else RUBY, f.alpha, 1.36)

func _lance(v, f: Trace) -> void:
	var t := smoothstep(.0, .95, f.u)
	for k in 3:
		var s := clampf(t * 1.19 - .098 * k, .0, 1.)
		var p := f.tip.lerp(f.hand, s)
		var crosspiece := (UP * .104 + f.side * (.13 - .061 * k)) * f.accent
		var back := (f.tip - f.hand).normalized() * .106
		v.line(p, p + back + crosspiece, .043 * f.width, HEAT, f.alpha, 1.56)
		v.line(p, p + back - crosspiece, .033 * f.width, AMBER, f.alpha, 1.4)
	v.ribbon(f.tip.lerp(f.hand, maxf(.0, t - .5)), f.tip.lerp(f.hand, t), .127 * f.width, RUBY, f.alpha * .88, 0, t)
	v.glow(f.tip.lerp(f.hand, t), .108 * f.accent, HEAT, f.alpha, 1.46)
	v.glow(f.left, .161, HEAT, f.alpha * maxf(.0, 1. - absf(t - .61) * 3.6), 1.55)
	v.glow(f.hand, .154, HEAT, f.alpha * smoothstep(.64, .89, t), 1.56)

func _clasp(v, f: Trace) -> void:
	var t := smoothstep(.0, .88, f.u)
	var center := f.tip.lerp(f.hand, t)
	for signum: float in [-1., 1.]:
		var across := f.side * signum
		var jaw := center + across * (.171 * (1. - t) + .051) + UP * (.071 * (1. - t))
		var edge := (UP * (1. - t) - across * (.29 + .39 * t)).normalized()
		v.item("hook", jaw, edge, .293 * f.accent, Color("da617f"), f.alpha, signum * (.66 - t))
		v.ribbon(jaw + UP * .127, center, .126 * f.width, Color("db498a"), f.alpha, 0, t)
		v.line(jaw, jaw - edge * .171, .024 * f.width, PINK, f.alpha)
	v.glow(center, .161 * f.accent, HEAT, f.alpha * (.61 + .39 * t), 1.38)

func _sinew(v, f: Trace) -> void:
	var t := smoothstep(.06, .86, f.u)
	var tension := 1. - smoothstep(.24, .43, f.u)
	var flick := sin(PI * smoothstep(.27, .74, f.u))
	for signum: float in [-1., 1.]:
		var arm := f.side * signum
		var front := f.tip.lerp(f.hand, t) + arm * (.103 * (1. - t)) + UP * (.166 * flick)
		var joint := f.hand.lerp(front, .46) - arm * (.094 * tension) + UP * (signum * .067 * flick)
		v.line(front, joint, .027 * f.width, PINK, f.alpha, 1.3)
		v.line(joint, f.hand, .021 * f.width, RUBY, f.alpha, 1.5)
		v.ribbon(front, joint, .098 * f.width, WINE, .86 * f.alpha, 6, f.u)
		v.glow(front, .107, HEAT if f.u < .39 else PINK, f.alpha, 1.37)
	v.glow(f.hand, .167, RUBY, f.alpha * smoothstep(.48, .81, t), 1.48)

func _cord(v, f: Trace) -> void:
	var t := smoothstep(.02, .92, f.u)
	# 收枪近直立时重力沿枪杆投影，索靠转腕的侧向余势弯出，再收紧。
	var axis := (f.tip - f.hand).normalized()
	var upright := smoothstep(.42, .94, absf(axis.y))
	var normal := f.side.cross(axis)
	var sag := (-UP * .187 + f.side * .063 + normal * (.273 * upright)) * (1. - t)
	var prev := f.tip
	for j in 4:
		var p := _curve(f.tip, f.hand, sag, (j + 1.) * .25)
		v.line(prev, p, .022 * f.width, VIOLET, f.alpha * .91, 1.19)
		prev = p
	_jet(v, f, f.tip, f.hand, sag, t, Color("9448e2"), .12, 4, AQUA)
	v.puff(f.hand, .204, VIOLET, f.alpha * smoothstep(.51, .89, t), 4, f.u)

func _dawn(v, f: Trace) -> void:
	var t := smoothstep(.0, .92, f.u)
	var angle := atan2(f.forward.z, f.forward.x) + .42 + f.u * 2.34
	v.arc(f.tip, angle, .201 * f.accent, AMBER, -.51, f.alpha * (1. - t), 1.32)
	for k in 3:
		var s := clampf(f.u * 1.33 - .148 * k, .0, 1.)
		var jump := UP * (.187 * absf(sin(s * TAU)) * (1. - s))
		var p := f.tip.lerp(f.hand, s) + jump + f.side * ((k - 1.) * .094 * (1. - s))
		var tail := p + UP * (.075 + .39 * jump.y) + (f.tip - f.hand).normalized() * (.061 + .016 * k)
		v.ribbon(tail, p, .093 * f.width, AMBER, f.alpha * .89, 0, f.u)
		v.line(p, tail, .029 * f.width, HEAT, f.alpha, 1.44)
		v.glow(p, .117 * f.accent, MILK if k == 0 else HEAT, f.alpha, 1.36)
	v.puff(f.hand, .218, Color("ffc669"), f.alpha * smoothstep(.43, .86, t), 1, f.u)
