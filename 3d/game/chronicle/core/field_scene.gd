extends RefCounted
## 只读的现场提示和当场决策。玩家按下后重新求一次，不能沿用旧阶段按钮。
## 目的地用战役逻辑坐标，招式、镜头和选择框各自优先。
const Arrival = preload("res://chronicle/core/field_arrival.gd")


static func live(m, key: String) -> bool:
	var a: Dictionary = m.actions.get(key, {})
	return not a.is_empty() and not a.done and a.get("blocked_reason", "").is_empty() and m._marker_shown(a.marker)


static func _role(m, unit, key: String) -> bool:
	return live(m, key) and m._valid_action_actor(unit, m.actions[key])


static func _point(b, cell: Vector2i, title: String, radius := 0.0) -> Dictionary:
	return {"at":b.map.cell_to_world(cell), "title":title, "range":radius}


static func _flag(m, id: String, label := "") -> Dictionary:
	if not live(m, id):
		return {}
	var a: Dictionary = m.actions[id]
	return {"at":m.battle.map.cell_to_world(a.cell), "title":a.label if label == "" else label, "flag":id}


static func _first(m, ids: Array) -> Dictionary:
	for u in m.battle.selection:
		for id: String in ids:
			if _role(m, u, id):
				return _flag(m, id)
	for id: String in ids:
		if live(m, id):
			return _flag(m, id)
	return {}


static func _wine(m, b, l) -> Dictionary:
	if l.st == l.MARCH:
		return _point(b, l.ANSWER, "刘唐 · 当面应答杨志", 52.0)
	if l.st in [l.INQUIRY, l.ARRIVAL, l.WINE] and not l._identity_ready(b):
		for id: String in m.actions:
			if id.begins_with("return_") and live(m, id):
				return _flag(m, id)
	if l.st == l.WINE and l.wine_step == "cooperate":
		var site := _point(b, l.SALE_WINE, "乙桶 · 下药配合处", 82.0)
		site.count = int(l._at(b, b.find_unit("wu_yong"), l.SALE_WINE, 82.0)) + int(l._at(b, b.find_unit("bai_sheng"), l.SALE_WINE, 82.0))
		site.total = 2
		site.seconds = ceili(l.attention_left)
		site.progress = l.team_t / 2.2
		return site
	if l.st in [l.CARRY, l.FORCE]:
		return _flag(m, l._selected_transport_action(b))
	if l.st == l.WITHDRAW:
		return _point(b, l.GATE_W, "西冈口", l.WITHDRAW_RADIUS)
	return _first(m, ["answer_yang", "bring_wine", "taste_wine", "distract_yang"])


static func _river(m, b, l) -> Dictionary:
	if l.execution_halted:
		var goal := _first(m, ["free_song", "free_dai"])
		if not goal.is_empty():
			return goal
		if l.first_rescued:
			return _point(b, l.DOCK, "码头", l.DOCK_BOARDING_RADIUS)
	if not l.alarm:
		var front := _first(m, ["first_axes", "west_street", "south_lane"])
		if not front.is_empty():
			return front
	return _point(b, l.SCAFFOLD, "刑场")


static func _manor(m, b, l) -> Dictionary:
	if l.prisoners_freed:
		# 救人和破营顺序不限。护送伤员属于可选战术，不能误导成必须全员撤回前营。
		for u in b.selection:
			if u in l.prisoners and not l._at_forward_camp(u):
				return _point(b, l.CAMP, "接应地", l.EVACUATION_RADIUS)
		if not l.manor_fallen and l._alive(l.enemy_base) and b.is_explored_world(l.enemy_base.position):
			return {"at":l.enemy_base.position, "title":"祝家庄大营 · 核心目标"}
		if not l.main_breached and not l._side_gate_is_open(b):
			return _point(b, l.MAIN_GATE, "祝家庄正门")
		return {}
	if live(m, "zhu_rts_inside") and (l.sun in b.selection or not l._side_gate_is_open(b)):
		return _flag(m, "zhu_rts_inside")
	if live(m, "zhu_rts_recon") and not l.sent_sun:
		return _flag(m, "zhu_rts_recon")
	return _flag(m, "zhu_rts_rescue")


static func _cavalry(m, b, l) -> Dictionary:
	if l._hook_line_mouse_button != MOUSE_BUTTON_NONE:
		return {}
	if l.lhm_killed >= 12:
		return {} if l.manor_fallen else _point(b, l.ENEMY_CAMP, "官军大营")
	if not l.manor_fallen and not l.drill_complete and l.xu in b.selection:
		if not l.alive(l.dummy):
			return _flag(m, "lhm_drill_reset")
		if b.is_visible_world(l.dummy.position):
			return {"at":l.dummy.position, "title":"徐宁与钩镰手合击演练骑"}
	# 预警只指向已经公告的阵地。大营攻破后，只追踪看得见的余骑。
	for i in l.waves.size():
		var wave: Dictionary = l.waves[i]
		if wave.warned and not wave.sent:
			return _point(b, l.LANES[i], "北侧芦苇地" if i == 0 else "南侧芦苇地")
	if l.manor_fallen and l.alive(l.hall):
		var best := INF
		var closest = null
		for rider in l.riders:
			if not l.alive(rider) or not b.is_visible_world(rider.position) or rider._invis_t > 0.0 or rider.hidden_in_reeds:
				continue
			var distance: float = rider.position.distance_squared_to(l.hall.position)
			if distance < best:
				best = distance
				closest = rider
		if closest != null:
			return {"at":closest.position, "title":"余骑"}
		for i in l.LANES.size():
			if l._lane_has_riders(i):
				return _point(b, l.LANES[i], "北侧芦苇地" if i == 0 else "南侧芦苇地")
	return {}


static func _water(m, b, l) -> Dictionary:
	if l.core_ready and l.hall in b.selection:
		return _point(b, l.HALL, "忠义堂")
	if not l.capture_lost and l.landed and l.alive(l.prisoner) and not m.has_event("gao_captured"):
		if l.prisoner._state == SagaUnit.ST_IDLE:
			return {"at":l.prisoner.position, "title":"押送高俅回堂", "external":true}
		return _point(b, l.PRISONER_HANDOVER, "押俘终点 · 忠义堂前")
	if not l.capture_lost and l.recovered and not l.landed and l.alive(l.carrier):
		return _flag(m, "gao_land")
	if l.flagship_disabled and not l.capture_lost and not l.recovered:
		return _first(m, ["gao_scuttle", "gao_seal"])
	if l.core_ready and l.alive(l.hall):
		return _point(b, l.HALL, "忠义堂")
	if l.fire_lit:
		return _first(m, ["gao_fire_withdraw", "gao_liu_return"])
	if l._can_select_fireboat(b):
		if l.fireboat not in b.selection:
			return {"at":l.fireboat.position, "title":"刘唐·举火小船"}
		return {}
	for u in b.selection:
		for id in ["gao_lure_main", "gao_lure_side"]:
			if _role(m, u, id):
				return _flag(m, id)
	return _first(m, ["gao_wind", "gao_prepare"])


static func _city(m, b, l) -> Dictionary:
	if l.rescued:
		if not l.gate_open:
			return _flag(m, "daming_gate")
		# waters.gd 已绘制按行截断的真实接应范围和题字，出画时才需方向。
		return {"at":b.map.cell_to_world(l.EXIT_CELL), "title":"接应地", "external":true}
	if not l.prison_open:
		return _flag(m, "daming_admit")
	if not l.signaled and not l.gate_open and live(m, "daming_fire") and l._effective(l.chai) and l._effective(l.yue):
		var count := int(l._inside_prison(b, l.chai)) + int(l._inside_prison(b, l.yue))
		if count < 2:
			var inside := _point(b, l.PRISON_INSIDE, "牢内接应")
			inside.count = count
			inside.total = 2
			return inside
		return _flag(m, "daming_fire")
	return _first(m, ["daming_rescue", "daming_gate"])


static func guide(m) -> Dictionary:
	if not m.active_action_id.is_empty():
		return _flag(m, m.active_action_id)
	var b = m.battle
	var l = b.level
	match l.id():
		"level1": return _wine(m, b, l)
		"level2": return _river(m, b, l)
		"level3": return _manor(m, b, l)
		"level4": return _cavalry(m, b, l)
		"level5": return _water(m, b, l)
		"level7":
			if l.st == l.ROAD:
				var next: String = l._next_road_drink()
				return _flag(m, "provoke" if next.is_empty() else next)
		"level8": return _city(m, b, l)
	return {}


static func _verb(id: String, text: String, at: Vector2, risk := false) -> Dictionary:
	return {"id":id, "title":text, "at":at, "risk":risk}


static func _near_ready(m, key: String, unit) -> bool:
	if not _role(m, unit, key) or not Arrival.free_to_interact(unit):
		return false
	var a: Dictionary = m.actions[key]
	var at: Vector2 = m.battle.map.cell_to_world(a.cell)
	return unit.position.distance_to(at) <= float(a.reach) + 48.0 \
		and m.battle.map._segment_open(unit.position, at, unit.movement_profile)


static func _can_end(b, l) -> bool:
	return l.core_ready and l._core_threats_clear() and l.alive(l.hall) and l.alive(l.song) and not l._capture_completed(b)


static func _water_choice(m, b, l, at_hall: bool) -> Dictionary:
	var finish := {}
	if _can_end(b, l):
		finish = _verb("gao_end", "收兵通关 · 三败高太尉" if l.capture_lost else "收兵 · 不再追俘", l.hall.position, true)
	if at_hall or (l.hall in b.selection and not finish.is_empty()):
		return finish
	if l._can_select_fireboat(b) and l.fireboat in b.selection:
		var boat = l.fireboat
		var escort: int = l._fire_escorts(b, boat).size()
		if escort < 2:
			return _verb("", Localize.text("接应船") + "  %d/2" % escort, boat.position)
		if l._visible_fire_target_count(b) == 0:
			return _verb("", "靠近官船", boat.position)
		return _verb(l.IGNITE_BUTTON, "立即点燃火船", boat.position, true)
	if l.landed and not l.capture_lost and l.alive(l.prisoner) and not m.has_event("gao_captured") \
			and l.prisoner._state == SagaUnit.ST_IDLE:
		return _verb("gao_escort", "押送高俅回堂", l.prisoner.position)
	if not finish.is_empty():
		return finish
	if live(m, "gao_prepare") and not l.fire_prepared and not l.fire_abandoned:
		var liu = b.find_unit("liu_tang")
		if _near_ready(m, "gao_prepare", liu):
			var ready: bool = b.wood >= 60 and l._near(b, l.fireboat, l.LANDING_WATER, 80.0)
			return _verb("gao_prepare" if ready else "", "备火登船 · 60木", liu.position, true)
	return {}


static func _pair(b, l) -> Array:
	var missing := []
	for key in ["wu_yong", "bai_sheng"]:
		var u = b.find_unit(key)
		if not is_instance_valid(u) or u.hp <= 0 or u.story_outcome != "" or u.garrisoned or u.is_captive:
			return []
		if not l._at(b, u, l.SALE_WINE, 82.0):
			missing.append(u)
	return missing


static func choice(m, at_hall := false) -> Dictionary:
	var b = m.battle
	var l = b.level
	if b.phase != b.Phase.FIGHT or b.is_armed() or not m.active_action_id.is_empty() or not b._gameplay_rng_issue.is_empty():
		return {}
	match l.id():
		"level1":
			if l.st in [l.INQUIRY, l.ARRIVAL, l.WINE] and l.decoy_cd <= 0.0 and l.exposure >= 30.0:
				var wu = b.find_unit("wu_yong")
				if is_instance_valid(wu) and wu.hp > 0.0 and wu.story_outcome.is_empty():
					return _verb(l.WUYONG_DECOY, "吴用 · 借话消疑", wu.position)
			if l.st == l.WINE and l.wine_step in ["attention", "cooperate"] and not _pair(b, l).is_empty():
				return _verb("wine_team", "吴用、白胜到乙桶", b.map.cell_to_world(l.SALE_WINE))
			if l.st in [l.CARRY, l.FORCE] and not l.auto_haul:
				return _verb(l.AUTO_HAUL_BTN, "全队 · 并行装车出冈", b.map.cell_to_world(l.SHADE))
			if l.st == l.WITHDRAW and live(m, "withdraw_now") and not l.depart_requested:
				return _verb("withdraw_now", "先走 · 不等同伴", b.map.cell_to_world(l.EARLY_WITHDRAW), true)
		"level2":
			if l.rally and l._rescued_pair_aboard() and not l._dock_roster(b).ashore.is_empty():
				return _verb("jiang_depart", "开船 · 不等后队", b.map.cell_to_world(l.DOCK), true)
		"level4":
			var hooks: Array = l._line_hooks(b)
			if hooks.size() >= 2 and l.lhm_killed < 12:
				var leader = hooks[0]
				if b.touch_orders and l._hook_line_mouse_button == MOUSE_BUTTON_LEFT and not l._hook_line_start.is_finite():
					return _verb(l.HOOK_FORMATION_BUTTON, "取消布阵", leader.position)
				if l._hook_line_mouse_button == MOUSE_BUTTON_NONE and leader._state == SagaUnit.ST_IDLE:
					return _verb(l.HOOK_FORMATION_BUTTON, "布阵 · 钩镰队", leader.position)
		"level5":
			return _water_choice(m, b, l, at_hall)
		"level7":
			if l.st in [l.STEP_DRILL, l.SHOWDOWN] and l.shi_cheer_cd <= 0.0 and is_instance_valid(l.shi) \
					and l.shi.hp > 0.0 and is_instance_valid(l.wu) and l.wu.hp > 0.0:
				return _verb(l.SHI_CHEER_BUTTON, "施恩 · 递酒助威", l.wu.position)
		"level8":
			if not l.signaled and not l.gate_open and not l.rescued and _near_ready(m, "daming_fire", l.scout):
				if not l._inside_prison(b, l.chai) or not l._inside_prison(b, l.yue):
					return _verb("", "等内应入牢", l.scout.position)
				if l.scout._invis_t <= 0:
					return _verb("", "回蔡福家重整乔装", l.scout.position)
				return _verb("daming_fire", "翠云楼举火", l.scout.position, true)
	return {}


static func _to_flag(m, id: String, u) -> void:
	var b = m.battle
	if not _role(m, u, id):
		return
	var target: Vector2 = b.map.cell_to_world(m.actions[id].cell)
	b._stamp_manual([u])
	b._issue_pennant_order([u], target)
	b._mark_order(b.to_screen(target))
	b._order_sound(false)


static func confirm(m, id: String) -> void:
	if id.is_empty() or choice(m, id == "gao_end").get("id", "") != id:
		return
	var b = m.battle
	var l = b.level
	match id:
		"wine_team":
			# 只调缺席的人，各走各的站位。白胜已在桶边时不会被重新拉开。
			for u in _pair(b, l):
				b._stamp_manual([u])
				u.order_move(b.map.cell_to_world(l.WU_STATION if u.key == "wu_yong" else l.BAI_STATION))
			b._mark_order(b.to_screen(b.map.cell_to_world(l.SALE_WINE)))
			b._order_sound(false)
		"withdraw_now":
			var u = null
			var best := INF
			var at: Vector2 = b.map.cell_to_world(l.EARLY_WITHDRAW)
			for actor in l._living_companions():
				if not _role(m, actor, id):
					continue
				var distance: float = actor.position.distance_to(at)
				if distance < best:
					u = actor
					best = distance
			if u != null:
				_to_flag(m, id, u)
		"gao_prepare": _to_flag(m, id, b.find_unit("liu_tang"))
		"daming_fire": _to_flag(m, id, l.scout)
		_: m._activate_level_button(id)

## 点选旗面只选人，不改行军和战斗指令，优先就近且实际能办此事的人。
static func select_role(m, id: String) -> void:
	if not live(m, id):
		return
	var b = m.battle
	var a: Dictionary = m.actions[id]
	var target: Vector2 = b.map.cell_to_world(a.cell)
	if not b.is_explored_world(target):
		return
	var best := INF
	var actor = null
	for u in b.units:
		if not m._valid_action_actor(u, a) or u.is_building or u.is_resource:
			continue
		if id == "withdraw_now" and u not in b.level.actors:
			continue
		var d: float = u.position.distance_squared_to(target)
		if d < best:
			actor = u
			best = d
	if actor == null:
		return
	var group := [actor]
	if id in ["daming_admit", "gao_fire_withdraw"]:
		var other = b.level.yue if id == "daming_admit" else b.find_unit("ruan_xiaoer_boat" if actor.key == "ruan_xiaowu_boat" else "ruan_xiaowu_boat")
		if m._valid_action_actor(other, {"actors":[]}) and other != actor:
			group.append(other)
	b.select_members(group, false)
