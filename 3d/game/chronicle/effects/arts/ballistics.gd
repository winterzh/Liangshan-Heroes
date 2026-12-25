extends RefCounted
## Read the simulation's own flight, including tracking, collision, dragging,
## despawn and save/resume. Never spawn an impact when a shot simply vanishes.
const Moment = preload("res://chronicle/effects/arts/moment.gd")
var live := {}
var generation := 0

func _make(show, b: Dictionary) -> Moment:
	var actor = b.get("caster")
	var id := str(b.eff.get("_ability_id", ""))
	if not show.handles(id) or b.eff.get("kind") not in ["bolt", "hook"]:
		return null
	var pos: Vector2 = b.pos
	var start: Vector2 = actor.position if is_instance_valid(actor) else pos
	var forward: Vector2 = b.get("dir", Vector2.ZERO)
	var target = b.get("tgt")
	if b.mode == "bolt" and is_instance_valid(target):
		forward = start.direction_to(target.position)
	var aim: Vector2 = pos + forward * maxf(.0, float(b.get("len", .0)) - float(b.get("traveled", .0)))
	if is_instance_valid(target) and show.host.in_sight(target):
		aim = target.position
	var e: Moment = show.build(id, "flight", actor, start, aim, int(b.rank), {"effect":b.eff})
	e.travel_length = maxf(1., start.distance_to(aim))
	e.duration = maxf(.01, e.travel_length / maxf(.01, float(b.speed)))
	e.previous = pos
	e.link = b
	e.emitter = b.fx
	e.hidden_at_start = not is_instance_valid(actor) or not show.host.in_sight(actor)
	return e

# 钩头与握点可能各在一片视野内。逐格检查两端之间的线段，不能跨过暗格连索。
func clear_link(show, a: Vector2, b: Vector2) -> bool:
	return visible_fraction(show, a, b) >= 1.

func visible_fraction(show, a: Vector2, b: Vector2) -> float:
	if not show.battle.fog:
		return 1.
	if not show.host.seen(a):
		return .0
	var cell := float(GameMap.CELL)
	var p := a / cell
	var delta := (b - a) / cell
	var dx := 1. / absf(delta.x) if delta.x != .0 else INF
	var dy := 1. / absf(delta.y) if delta.y != .0 else INF
	var tx := (floorf(p.x) + 1. - p.x) * dx if delta.x > .0 else (p.x - ceilf(p.x) + 1.) * dx
	var ty := (floorf(p.y) + 1. - p.y) * dy if delta.y > .0 else (p.y - ceilf(p.y) + 1.) * dy
	var lo := .0
	while lo < 1.:
		var hi := minf(1., minf(tx, ty))
		if not show.host.seen(a.lerp(b, (lo + hi) * .5)):
			return lo
		lo = hi
		if tx <= hi: tx += dx
		if ty <= hi: ty += dy
	return 1. if show.host.seen(b) else .99999

# 人物已经在本帧按 previous/newest 插值落地。回拖时连同钩柄、扬尘、火星一并挂在该位置。
# 过期模型、出屏或插值跨过暗格时只认当前物理位置，不外推上一帧的身位。
func _drag_anchor(show, b: Dictionary, e: Moment, head: Vector2) -> Vector3:
	var caught = b.victim
	var model = show.stage.people.get(caught.entity_id)
	if caught.hp <= .0 or not is_instance_valid(model) or model.u != caught or model.is_queued_for_deletion() \
			or not model.is_visible_in_tree():
		return e.pos
	var body: Vector3 = model.global_position
	var point := e.planar(body)
	# 角色与战斗的物理回调可相差一步，显示再插值一步。超出两步的旧姿势不得拉长钩索。
	var stride := float(b.speed) * 1.15 * Engine.time_scale / Engine.physics_ticks_per_second
	if not body.is_finite() or point.distance_to(head) > 2. * maxf(24., stride) + .1 \
			or not show.stage.eye.contains(point) or not clear_link(show, point, head):
		return e.pos
	return body + Vector3.UP * 1.05

func _paint_hook(show, e: Moment, anchor: Vector3, connected: bool) -> void:
	# 保留判定坐标。被雾切断的短链随可见钩头一起移动，不能从人物伸回逻辑位置。
	var physical := e.pos
	var hand := e.hand
	var left := e.left
	e.pos = anchor
	e.hook_connected = connected
	if not connected:
		e.hand = anchor - e.dir * .22
		if not show.host.seen(e.planar(e.hand)):
			e.hand = anchor
		e.left = e.hand
	# 近镜可能同时裁掉两端，仍要保留横穿画面的链身以及下垂、摆动余量。
	if show.stage.eye.contains_effect(e.hand - Vector3.UP * .8, e.pos - Vector3.UP * .8, 1.25, 100., 2.):
		show.paint(e)
		e.hook_anchor = e.pos
	e.pos = physical
	if not connected:
		e.hand = hand
		e.left = left

func _draw(show, b: Dictionary, e: Moment, ahead: float) -> void:
	var head: Vector2 = b.pos
	var actor = b.get("caster")
	var v: Vector2 = b.get("dir", Vector2.ZERO)
	var target = b.get("tgt")
	var hook := e.kind == "hook"
	var linked_last_frame := e.hook_anchor.is_finite()
	if hook:
		e.hook_anchor = Vector3.INF
	var source_seen: bool = is_instance_valid(actor) and show.host.in_sight(actor)
	if hook and source_seen:
		source_seen = show.host.seen(actor.position)
	e.trigger = str(b.mode)
	e.age = maxf(.0, b.fx._t + ahead)
	if b.mode == "bolt" and is_instance_valid(target):
		v = head.direction_to(target.position + Vector2(0., -8.))
		if show.host.in_sight(target):
			e.target = show.art._at(target.position)
	var step := minf(float(b.speed) * ahead, float(b.speed) / 30.)
	if e.trigger == "hook_drag":
		var caught = b.get("victim")
		if not is_instance_valid(caught) or not show.host.in_sight(caught) or not show.host.seen(caught.position):
			return
		head = caught.position
		e.target = show.art._at(head)
		if e.hook_caught < .0:
			# 第一次就看到回拖，说明刚读档或从暗处现身。保持已咬合状态，不补播撞击。
			e.hook_caught = e.age if linked_last_frame else INF
		# The hook's point remains engaged while the chain reels in.
		if source_seen:
			v = actor.position.direction_to(head)
	else:
		if b.mode == "bolt" and is_instance_valid(target):
			step = minf(step, maxf(.0, head.distance_to(target.position + Vector2(0., -8.)) - target.radius))
		else:
			step = minf(step, maxf(.0, float(b.get("len", .0)) - float(b.get("traveled", .0))))
		head += v * step
	# The old 2D launch sprite lived ten pixels above the caster. Cancel that
	# purely pictorial offset in XZ and lift the actual shaft to hand height.
	var f := clampf(e.age / e.duration, .0, 1.)
	if b.mode == "bolt":
		head += Vector2(0., lerpf(10., 8., f))
	elif b.mode == "bolt_line":
		head.y += 10.
	if not show.host.seen(head) or (not hook and not show.stage.eye.contains(head, 158.)):
		return
	e.orient(v if not v.is_zero_approx() else head - e.previous)
	e.previous = head
	var fx_center: Vector3 = show.art._at(head, 1.05)
	# 镜头外模型不更新骨架。替代握点以施法者脚下为基准，绝不能跟着弹头走。
	var foot: Vector3 = show.art._at(actor.position) if source_seen else fx_center
	show.sample(e, foot, source_seen)
	e.pos = fx_center
	if hook and source_seen:
		# 施法者在发射后位移离开钩索射程时也不向远处延长链身。
		source_seen = actor.position.distance_to(head) <= float(b.len) + float(b.width) \
			and clear_link(show, e.planar(e.hand), head)
	if not source_seen:
		e.hand = fx_center - e.dir * .22
		if hook and not show.host.seen(e.planar(e.hand)):
			e.hand = fx_center
		e.left = e.hand
		e.origin = show.art._at(head)
	elif e.age < .058 and not e.hidden_at_start and e.trigger != "hook_drag":
		var offset := e.hand - (e.origin + Vector3.UP * 1.05)
		e.pos += offset.limit_length(1.62) * (1. - smoothstep(.0, .058, e.age))
	if not show.host.seen(e.planar(e.pos)):
		return
	if hook:
		# 重新现身的第一帧不能带出迷雾内的旧插值点。
		var anchor := _drag_anchor(show, b, e, head) if linked_last_frame and e.trigger == "hook_drag" else e.pos
		if source_seen and anchor != e.pos:
			source_seen = clear_link(show, e.planar(e.hand), e.planar(anchor))
		_paint_hook(show, e, anchor, source_seen)
	else:
		show.paint(e)

func contact(show, b: Dictionary, p: Vector2, victim) -> void:
	if not show.visible_mark(victim, p) or not show.stage.eye.contains(p, 178.):
		return
	var fx = b.get("fx")
	var flight: Moment = live.get(fx.get_instance_id()) if is_instance_valid(fx) else null
	if flight == null:
		flight = _make(show, b)
	if flight == null:
		return
	# A close-range shot can resolve inside one physics step before the first
	# render, so this path also works without any prior draw call.
	var e: Moment = show.build(flight.id, "impact", b.caster, flight.planar(flight.origin), p, int(b.rank), {
		"effect":b.eff, "trigger":b.mode, "target_unit":victim})
	e.duration = .44
	e.orient(Vector2(flight.dir.x, flight.dir.z))
	e.fixed_pos = show.art._at(p, 1.05 if e.kind == "hook" else e.aim_height)
	if flight.hidden_at_start:
		e.origin = e.target
	show.pending.append(e)

# 只有看完去程、确实飞满距离的空钩才卸力回收。断索、死亡、入雾和命中均不走这条路径。
# 回收没有模拟弹体，不查目标也不会产生 impact。
func _release_empty(show, e: Moment, ahead: float) -> void:
	if e.kind != "hook" or not e.hook_connected or not e.hook_anchor.is_finite():
		return
	var b := e.link
	if b.mode != "hook_out" or float(b.traveled) < float(b.len):
		return
	var stop: Vector2 = b.pos - b.dir * maxf(.0, float(b.traveled) - float(b.len))
	if not clear_link(show, e.planar(e.hand), stop):
		return
	e.target = show.art._at(stop, 1.05)
	e.phase = "recover"
	e.trigger = "hook_miss"
	e.elapsed_from = show.battle.effect_clock
	e.age = ahead
	e.duration = clampf(.58 * float(b.len) / maxf(1., float(b.speed)), .11, .44)
	e.link = {}
	e.emitter = null
	if recover(show, e):
		show.pending.append(e)

func recover(show, e: Moment) -> bool:
	var actor := e.actor
	if not is_instance_valid(actor) or actor.hp <= .0 or not show.host.in_sight(actor):
		return false
	show.sample(e, show.art._at(actor.position), true)
	if e.hand.distance_to(e.target) > e.len + 1.8:
		return false
	var u := clampf(e.age / e.duration, .0, 1.)
	var retreat := smoothstep(.0, 1., u)
	var nose := e.target.lerp(e.hand + e.dir * .86, retreat)
	nose.y = maxf(nose.y + .31 * sin(PI * u), show.art._at(e.planar(nose), .62).y)
	if not clear_link(show, e.planar(e.hand), e.planar(nose)):
		return false
	e.orient(e.planar(nose) - e.planar(e.hand))
	e.pos = nose
	_paint_hook(show, e, nose, true)
	return true

func tick(show, ahead: float) -> void:
	generation += 1
	for b in show.battle._bolts:
		var fx = b.get("fx")
		if not is_instance_valid(fx) or fx.is_queued_for_deletion():
			continue
		var key: int = fx.get_instance_id()
		var e: Moment = live.get(key)
		if e == null:
			e = _make(show, b)
			if e == null:
				continue
			live[key] = e
		e.visible_stamp = generation
		_draw(show, b, e, ahead)
	if not live.is_empty():
		for key in live.keys():
			if live[key].visible_stamp != generation:
				_release_empty(show, live[key], ahead)
				live.erase(key)
