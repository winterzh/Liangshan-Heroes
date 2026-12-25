extends RefCounted
## 战役地点只观察逻辑位置。原有旗标命令优先，满足条件后共用原任务的读条和回调。
## PASSIVE 可提前到场。DIRECTED 须特意走向此处并停下。其余只接受原有明确命令。
const MANUAL := 0
const PASSIVE := 1
const DIRECTED := 2
const PAUSE := 0.20

static func policy(id: String) -> int:
	match id:
		"answer_yang", "bring_wine", "taste_wine", "zhu_rts_recon", "zhu_rts_inside", \
				"gao_wind", "gao_fire_withdraw", "daming_admit", "daming_gate", "daming_rescue":
			return PASSIVE
		"distract_yang", "first_axes", "lhm_drill_reset", "gao_lure_main", "gao_lure_side", \
				"gao_liu_return", "drink_0", "drink_1", "drink_2", "drink_3", "provoke":
			return DIRECTED
	return MANUAL


static func radius(id: String, a: Dictionary) -> float:
	# 只扩展可停靠的地面。收兵、备火和举火的点击区保持原样。
	var base := float(a.reach) + clampf(float(a.get("settle_margin", 0.0)), 0.0, 16.0)
	match id:
		"drink_0", "drink_1", "drink_2", "drink_3", "provoke", "lhm_drill_reset", "zhu_rts_recon":
			return maxf(base, 88.0)
		"gao_fire_withdraw":
			return maxf(base, 120.0)
		"gao_liu_return":
			return maxf(base, 64.0)
		"gao_wind", "daming_admit", "daming_gate":
			return maxf(base, 80.0)
	return base


static func wait_reason(b, id: String, unit) -> String:
	if b.level.has_method("arrival_wait"):
		return b.level.arrival_wait(b, id, unit)
	return ""


static func free_to_interact(unit) -> bool:
	return unit._state == SagaUnit.ST_IDLE and unit._queue.is_empty() and not unit._patrolling \
		and not unit._hold_order_active and unit._manual_stop_t <= 0.0 and unit._stun_t <= 0.0 \
		and unit._charge_t <= 0.0 and unit._taunt_t <= 0.0 and not unit._action_queue_busy() \
		and not unit.manual_order_active and not unit._target and not unit._follow_target


static func interrupt(m, unit) -> void:
	if not is_instance_valid(unit) or m.actions.is_empty():
		return
	for id: String in m.actions:
		var a: Dictionary = m.actions[id]
		if a.done or policy(id) == MANUAL or not a.actors.has(unit.key):
			continue
		if a.get("field_actor", 0) == unit.entity_id:
			a.erase("field_actor")
			a.erase("field_seconds")
		# 改令或停止不能马上被同一地点又拉回。离场再来或再次向地点下令后解除。
		if unit.position.distance_to(m.battle.map.cell_to_world(a.cell)) <= radius(id, a):
			if not a.has("field_cancel"):
				a.field_cancel = {}
			a.field_cancel[unit.entity_id] = true


static func _candidate(m, id: String, a: Dictionary, mode: int):
	var b = m.battle
	var at: Vector2 = b.map.cell_to_world(a.cell)
	var reach := radius(id, a)
	var closest := INF
	var candidate = null
	for u in b.units:
		if not is_instance_valid(u) or not a.actors.has(u.key) or not m._valid_action_actor(u, a):
			continue
		var distance: float = u.position.distance_to(at)
		if distance > reach:
			if a.has("field_cancel"):
				a.field_cancel.erase(u.entity_id)
			continue
		if u.get_meta(m.AUTO_DISPATCH_META, false) or not free_to_interact(u):
			continue
		var directed: bool = u.mission_order_token > 0 and u.mission_order_arrival_t > 0.0 \
			and u.mission_order_target.distance_to(at) <= reach
		if directed:
			var exact: String = m._nearest_clicked_action(u.mission_order_target)
			if not exact.is_empty() and exact != id:
				continue
			if a.has("field_cancel"):
				a.field_cancel.erase(u.entity_id)
		elif mode == DIRECTED or a.get("field_cancel", {}).has(u.entity_id) or u.mission_order_token > 0:
			continue
		if distance >= closest or not b.map._segment_open(u.position, at, u.movement_profile):
			continue
		if not wait_reason(b, id, u).is_empty():
			continue
		closest = distance
		candidate = u
	return candidate


static func try_start(m, delta: float) -> void:
	var b = m.battle
	if b.phase != b.Phase.FIGHT or not m.active_action_id.is_empty():
		return
	for id: String in m.actions:
		var a: Dictionary = m.actions[id]
		if a.done or a.get("parallel", false) or not a.get("blocked_reason", "").is_empty():
			continue
		var mode := policy(id)
		if mode == MANUAL or m.needs_explicit_order(id) or not m._marker_shown(a.get("marker")):
			continue
		# 白胜未被接管时按原路线落担。内应先入院等火号，提前开枷仍需明令。
		if id == "bring_wine" and b.level.bai_arrival_auto:
			continue
		if id == "lhm_drill_reset" and b.level.alive(b.level.dummy):
			continue
		var u = _candidate(m, id, a, mode)
		if not is_instance_valid(u):
			a.erase("field_actor")
			a.erase("field_seconds")
			continue
		if a.get("field_actor", 0) != u.entity_id:
			a.field_actor = u.entity_id
			a.field_seconds = 0.0
		a.field_seconds += delta
		if a.field_seconds < PAUSE:
			continue
		if b.level.has_method("can_start_manual_mission_action") and not b.level.can_start_manual_mission_action(b, id):
			continue
		if u.mission_order_token > 0:
			m._consume_mission_order_token(u.mission_order_token)
		a.erase("field_actor")
		a.erase("field_seconds")
		m._start_action(id, u, false)
		a.field_active = true
		if b.hud != null and b.hud.has_method("notify_contextual_hint_completed"):
			b.hud.notify_contextual_hint_completed("pennant_dispatch")
		return
