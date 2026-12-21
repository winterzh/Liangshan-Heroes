extends RefCounted
## 变身、幻象、潜行与蜃术的余效。每帧从当前可见的角色及真实剩余时间取样，
## 不在角色上挂材质、计时或节点。读档、提前破隐和中途转入镜头都走同一路径。
const UP := Vector3.UP
const SIDES := [-1., 1.]
const IMAGES := ["phantom", "image", "rider", "copy", "clone", "double"]
const AMBER := Color("ffb534")
const BONE := Color("ffefc2")
const COAL := Color("ae4c1b")
const JADE := Color("59c7a4")
const GOLD := Color("f4cc75")
const MIST := Color("8adfff")
const AZURE := Color("4a8dd8")
const FROTH := Color("d7ffff")
const LAKE := Color("4398be")
const SHALLOWS := Color("4fb4ba")
const LILAC := Color("d0adff")
const IRIS := Color("8355bd")
const INK := Color("444165")


func tick(company, ahead: float) -> void:
	var people: Dictionary = company.stage.people
	var v = company.v
	var now: float = company.battle.effect_clock + ahead
	v.new_stroke(false)
	if is_instance_valid(company.stage.beasts):
		for form in company.stage.beasts.changed:
			_beast(company, form, now, ahead)
	for id in people:
		var figure = people[id]
		if not is_instance_valid(figure) or not figure.visible or not is_instance_valid(figure.u):
			continue
		var unit: SagaUnit = figure.u
		if not unit.is_summon and unit._hex_t <= .0 and unit._invis_t <= .0:
			continue
		var mirror := unit.is_summon and unit.summon_kind in IMAGES
		var veil := unit.faction == SagaUnit.FACTION_LIANG and unit._invis_t > .0
		if not (mirror or veil or unit._hex_t > .0):
			continue
		if unit.hp <= .0 or unit._dying or unit.is_queued_for_deletion() or unit.is_captive \
				or not unit.story_outcome.is_empty() or not company.host.in_sight(unit):
			continue
		# 施法者可能在别处。只核对承载状态的角色，敌人的逻辑点和插值点都须在视野内。
		var base: Vector3 = figure.global_position
		if unit.faction == SagaUnit.FACTION_GUAN:
			if unit._invis_t > .0 or unit.hidden_in_reeds or not company.host.seen(unit.position) \
					or not company.host.seen(Vector2(base.x, base.z) * 16.):
				continue
		if not company.stage.eye.contains(unit.position, 54.):
			continue
		var yaw: float = figure.heading
		var d := Vector3(sin(yaw), .0, cos(yaw))
		var s := Vector3(-d.z, .0, d.x)
		var chest: Vector3 = figure.joint("Chest")
		var t := now + float(unit.entity_id % 79) * .397
		var fine: bool = figure.lod <= 1
		if mirror:
			var opacity := smoothstep(.0, .47, unit._summon_ttl - ahead) if unit._summon_ttl > .0 else 1.
			_reflection(v, unit, base, chest, d, s, t, opacity, fine)
		if veil:
			_hidden(v, unit.key, chest, d, s, t, smoothstep(.0, .27, unit._invis_t - ahead), fine)
		if unit._hex_t > .0:
			_clam(v, chest, d, s, t, smoothstep(.0, .24, unit._hex_t - ahead), fine)


func _plate(v, center: Vector3, tip: Vector3, normal: Vector3, size: Vector3, dye: Color, a: float) -> void:
	var z := tip.normalized()
	var x := normal.cross(z).normalized()
	v.prop("scale", center, Basis(x * size.x, z.cross(x) * size.y, z * size.z), dye, a)


# 兽形的实体、步态和动作由 Mounted 接管。这里只画随骨骼变化的余效。
func _beast(company, entry, now: float, ahead: float) -> void:
	var unit: SagaUnit = entry.u
	var animal = entry.model
	if not is_instance_valid(unit) or not entry.sight or not is_instance_valid(animal) or not animal.visible:
		return
	if unit.hp <= .0 or unit._dying or unit.is_queued_for_deletion() or unit._form_t <= .0 or unit.is_captive \
			or not unit.story_outcome.is_empty() or not company.host.in_sight(unit):
		return
	var base: Vector3 = animal.global_position
	if unit.faction == SagaUnit.FACTION_GUAN and (unit._invis_t > .0 or unit.hidden_in_reeds or \
			not company.host.seen(unit.position) or not company.host.seen(Vector2(base.x,base.z)*16.)):
		return
	if not company.stage.eye.contains(unit.position, 96.):
		return
	var d: Vector3 = animal.global_basis.z.normalized()
	var s: Vector3 = animal.global_basis.x.normalized()
	var a := smoothstep(.0, .44, unit._form_t - ahead)
	var t := now + float(unit.entity_id % 79) * .397
	var fine: bool = animal.lod <= 1
	var v = company.v
	if animal.kind == "tiger":
		_tiger(v, animal, d, s, t, a, fine)
	else:
		_dragon(v, animal, d, s, t, a, fine)
	if unit._hex_t > .0:
		_clam(v, animal.joint("Head").origin, d, s, t, smoothstep(.0, .24, unit._hex_t - ahead), fine)


# 由绑定姿势还原眼球的解剖位置。抬头、扑咬和俯冲时光点随颅骨转动。
func _skull(animal) -> Transform3D:
	var index: int = animal.rig.find_bone("Head")
	return animal.joint("Head") * animal.rig.get_bone_global_rest(index).affine_inverse()


func _tiger(v, animal, d: Vector3, s: Vector3, t: float, a: float, fine: bool) -> void:
	var skull := _skull(animal)
	var pace := .6 if animal.last_action == "Idle" else 1.
	for k: float in SIDES:
		var eye := skull * Vector3(.123*k, .889, 1.015)
		v.glow(eye,.063,AMBER,a,1.62)
		var paw: Vector3 = animal.joint("Fore3.L" if k > .0 else "Fore3.R").origin
		var pad := paw + d * .13 + s * k * .083
		var x := t * 2.53 + k * 1.72
		var ember := pad - d * (.25 + .09 * sin(x)) + UP * (.16 + .074 * cos(x))
		v.puff(pad, .208, COAL, .43 * a, 3, t * .7)
		v.ribbon(pad, ember, .127, AMBER, pace * .86 * a, 3, t * .47 + k)
		if fine:
			var plume := pad - d*.08 + s*k*.055
			v.puff(plume, .25, AMBER, a * .39, 3, t*.62+k)
			v.glow(ember,.034,AMBER,a*.86,1.18)
	var tail: Vector3 = animal.joint("Tail5").origin
	var bend: Vector3 = animal.joint("Tail3").origin
	v.ribbon(bend, tail, .175, COAL, .66*a, 3, t)
	v.glow(tail, .117, AMBER, .74*a, 1.26)


func _dragon(v, animal, d: Vector3, s: Vector3, t: float, a: float, fine: bool) -> void:
	var skull := _skull(animal)
	for k: float in SIDES:
		var eye := skull * Vector3(k*.196, 1.85, 1.283)
		v.glow(eye,.088,GOLD,a,1.58)
		var root: Vector3 = animal.joint("Wisp.L" if k > .0 else "Wisp.R").origin
		var bend := root + s * (.34*k) + d * .16 + UP * (.09*sin(t*4.8+k))
		var tip := bend - d * .64 + s * (.25*k) + UP * (.17*sin(t*4.8+k-1.3)-.14)
		v.ribbon(root,bend,.051,GOLD,.83*a,6,.5+.35*sin(2.16*t))
		v.ribbon(bend,tip,.039,BONE,.61*a,6,.5+.35*sin(2.16*t))
		if fine:
			v.puff(tip,.25,JADE,.22*a,1,t*.51+k)
	# A moving wave follows all bends of the dragon's skinned spine.
	var prev: Vector3 = animal.joint("Scale03").origin
	for i in ([5,7,9,11,13,15,17,19,20] if fine else [7,11,15,19,20]):
		var p: Vector3 = animal.joint("Scale%02d" % i).origin
		var pulse := .5+.5*sin(float(i)*.63-t*5.6)
		var edge := UP*(.36-.011*float(i))
		v.ribbon(prev+edge,p+edge,.21,JADE,(.36+.42*pulse)*a,2,pulse+t*.31)
		prev=p
	v.puff(prev,.43,MIST,.52*a,2,t*.64)


# 张横的水镜贴住两边肩线，腰间外翻后回到衣摆，水珠顺弧滑落。
func _water_mirror(v, chest: Vector3, d: Vector3, s: Vector3, t: float, a: float) -> void:
	for k: float in SIDES:
		var side := s * k
		var wave := t * 3.23 + k * .94
		var phase := .5 + .5 * sin(wave)
		var shoulder := chest + side * .286 + UP * (.193 + .026 * sin(wave)) - d * .091
		var waist := chest + side * (.472 + .045 * cos(wave)) - UP * .258 - d * .157
		var skirt := chest + side * (.318 + .062 * sin(wave - 1.31)) - UP * (.846 + .057 * phase) - d * .064
		v.ribbon(shoulder, waist, .152, LAKE, .78 * a, 2, phase)
		v.ribbon(waist, skirt, .127, SHALLOWS, .69 * a, 2, phase)
		var slide := fposmod(t * .86 + .21 * k, 1.)
		var drop := shoulder.lerp(waist, slide * 2.) if slide < .5 else waist.lerp(skirt, slide * 2. - 1.)
		v.glow(drop + side * .018, .097, MIST, (.14 + .65 * sin(PI * slide)) * a, .89)
		v.glow(skirt - UP * (.021 + .112 * phase) + side * .046, .075, JADE, .66 * a, .84)


# 各人的兵器、旗影或水镜留在背侧，不伪造出手。
func _reflection(v, unit: SagaUnit, base: Vector3, chest: Vector3, d: Vector3, s: Vector3,
		t: float, a: float, fine: bool) -> void:
	if unit.key == "zhang_heng" and unit.summon_kind in ["copy", "double"]:
		_water_mirror(v, chest, d, s, t, a)
		return
	var ripple := .5 + .5 * sin(3.56 * t)
	var wake := chest - d * .257
	var low := wake - UP * .88
	for k: float in SIDES:
		var out := s * k
		var crest := wake + out * .36 + UP * .283
		var hem := low + out * (.52 + .058 * ripple) - d * .19
		v.ribbon(crest, hem, .316, AZURE, .6 * a, 7, ripple)
		v.line(crest, hem, .046, MIST, (.53 + .17 * ripple) * a, 1.09)
	match unit.summon_kind:
		"phantom": # 董平，蓝枪交背，短缨向外撇开。
			for k: float in SIDES:
				var axis := (UP + s * k * .79 - d * .29).normalized()
				var tip := wake + axis * 1.079
				v.line(wake - axis * .23, tip, .054, MIST, .88 * a)
				v.ribbon(tip, tip + axis * .318, .127, FROTH, .87 * a, 0, ripple)
				if fine:
					v.ribbon(tip, tip - d * .381 - UP * (.146 + .091 * ripple), .13, AZURE, .87 * a, 6, ripple)
		"rider": # 孙立，鞍后登州骑旗分成两条收尖的长旒。
			var peak := wake + UP * .914 - d * .409
			v.line(wake - UP * .397, peak, .052, MIST, .74 * a)
			for j in 2:
				var start := peak - UP * j * .197
				var bend := start - d * .534 + s * (.157 * sin(7.2 * t + j))
				var end := bend - d * .594 + s * (.251 * sin(7.2 * t + j - 1.17)) - UP * .219
				v.ribbon(start, bend, .197, MIST, .8 * a, 6, ripple)
				v.ribbon(bend, end, .125, AZURE, .77 * a, 6, ripple)
		"clone": # 王定六，空弦反光沿弓弯流动。
			var waist := wake - d * .32
			var nock := waist + s * .391
			for k: float in SIDES:
				var elbow := waist + UP * k * .473 + s * .081
				var horn := elbow + UP * k * .264 + s * .238
				v.line(waist, elbow, .064, MIST, .84 * a)
				v.line(elbow, horn, .05, MIST, .76 * a)
				v.line(horn, nock, .029, FROTH, .79 * a)
				if fine:
					v.glow(horn.lerp(nock, ripple), .112, FROTH, .78 * a)
		"image": # 邹渊，镜缝中翻出一双旋叶。
			for k: float in SIDES:
				var turn := 2.62 * t + k * .43
				var p := wake + s * k * (.53 + .172 * cos(turn)) + UP * (.36 * sin(turn) - .149)
				v.item("leaf", p, s * k * .62 + UP * cos(turn), .44, MIST, .77 * a, turn)
				v.ribbon(p - d * .13 - UP * .477, p, .138, JADE, .69 * a, 4, ripple)
		"copy", "double": # 阮氏，水刃拖起一股逆流。
			var foam := base + UP * .12 - d * .53
			var keel := wake - s * .58 - UP * .39
			var point := keel - d * .277 + UP * (.93 + .164 * ripple)
			v.ribbon(foam, keel, .264, AZURE, .7 * a, 2, ripple)
			v.ribbon(keel, point, .212, MIST, .84 * a, 2, ripple)
			v.line(keel, point, .047, FROTH, .83 * a)


# 仅己方可见。时迁黑羽压低掠过衣角，燕青薄烟从双袖绕肩收回。
func _hidden(v, key: String, chest: Vector3, d: Vector3, s: Vector3, t: float, a: float, fine: bool) -> void:
	var drift := .5 + .5 * sin(t * 3.73)
	if key == "shi_qian":
		var neck := chest + UP * .287 - d * .141
		var fold := chest - d * .329 - UP * .237 + s * (.12 * sin(t * 4.19))
		var edge := fold - d * .34 - UP * .491 + s * (.25 * sin(t * 4.19 - 1.61))
		v.ribbon(neck, fold, .592, INK, .71 * a, 4, drift)
		v.ribbon(fold, edge, .428, MIST, .53 * a, 4, drift)
		v.item("feather", edge, edge - fold, .473, MIST, a * .72, .39 + .8 * drift)
		v.line(neck + s * .174, fold + s * .189, .042, FROTH, .65 * a)
		if fine:
			v.puff(edge - UP * .12, .742, INK, .43 * a, 1, drift)
		return
	for k: float in SIDES:
		var side := s * k
		var sleeve := chest + side * .419 - UP * .195
		var curve := sleeve - d * (.32 + .082 * drift) + UP * (.418 + .112 * sin(3.3 * t + k))
		var back := chest - d * .285 + UP * .33
		v.ribbon(sleeve, curve, .31, INK, .69 * a, 1, drift)
		v.ribbon(curve, back, .184, LILAC, .59 * a, 4, drift)
		if fine:
			v.puff(curve, .492, LILAC, .36 * a, 1, drift)


# 童猛的蜃影缩成一对咬合的小蚌壳，扣在实际中术者身上，眼缝随壳开合。
func _clam(v, chest: Vector3, d: Vector3, s: Vector3, t: float, a: float, fine: bool) -> void:
	var open := .5 + .5 * sin(5.96 * t)
	var hinge := chest + UP * .278 - d * .131
	var core := hinge + d * .39
	v.puff(core, .897, IRIS, .81 * a, 4, open)
	for k: float in SIDES:
		var axis := (d + UP * k * (.218 + .211 * open)).normalized()
		_plate(v, hinge + axis * .398, axis, UP * k, Vector3(1.24, .792, .94), LILAC, a * .81)
		var eye := core + d * .241 + s * (.134 * k)
		var lid := UP * (.018 + .053 * open)
		v.line(eye - lid, eye + lid, .053, BONE, a, 1.19)
		if fine:
			var trail := core + s * k * .524 - d * .16 - UP * (.26 + .148 * open)
			v.ribbon(core + s * k * .139, trail, .18, LILAC, .69 * a, 4, open)
