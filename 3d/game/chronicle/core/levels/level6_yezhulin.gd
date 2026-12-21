extends LevelBase
## 第 1 幕《大闹野猪林》：暗随潜行、禅杖拦棍、林冲求情、鲁林双雄破伏、正路破卡或南林绕行出林。
const T := GameMap.T
const GATE_E := Vector2i(49, 20)
const EXIT_W := Vector2i(4, 20)
const PINE := Vector2i(27, 20)
const AMBUSH := Vector2i(39, 13)
const FIRST_MOVE_POINT := Vector2i(32, 13)
const CHECKPOINT_CELL := Vector2i(11, 20)
const BYPASS_CELL := Vector2i(13, 28)
const EXEC_TIME := 20.0
const INTERCEPT_R := 148.0
const INTERCEPT_LOCATOR := "pine_intercept"
const DETECT_COVER_R := 82.0
const DETECT_OPEN_R := 155.0
const EXIT_R := 140.0
const WATCH_X := 32.5

enum { STALK, RESCUE_FIGHT, AMBUSH_FIGHT, BREAKOUT }

var lu: SagaUnit
var lin_prisoner: SagaUnit
var lin_bound: SagaUnit
var lin_hero: SagaUnit
var lu_qian: SagaUnit
var escorts: Array = []
var scouts: Array = []
var ambush_squad: Array = []
var checkpoint_guards: Array = []
var bypass_patrol: Array = []
var escort_subdued: Array = [false, false]

var st := STALK
var rescued := false
var shadow_exposed := false
var early_engaged := false
var escort_killed := false
var escorts_spared_done := false
var ambush_cleared := false
var lu_qian_defeated := false
var checkpoint_alerted := false
var lookback_active := false
var lookback_done := false
var victory := false

var exec_timer := EXEC_TIME
var lookback_t := 0.0
var untie_t := 0.0
var patrol_t := 0.0
var smoke_t := 0.0

# Presentation-only transient field (excluded from save payload).
var _first_move_cue := 0.0


func id() -> String: return "level6"
func title() -> String: return "大闹野猪林"
func subtitle() -> String: return "潜伏拦棍 · 鲁林双雄破伏突围"
func auto_start_after_intro() -> bool: return true
func compact_mission_panel() -> bool: return true
func story_contract_version() -> int: return 4
func campaign_core_goal() -> String: return "救出林冲，由鲁智深与林冲联手突围抵达西林口。"


func campaign_story_goals() -> Array:
	return [
		{"id": "stealth_rescue", "label": "沿林隐蔽跟到大松树，现身拦棍救下林冲", "required_events": ["stealth_intercept"], "forbidden_events": ["shadow_exposed"]},
		{"id": "ambush_cleared", "label": "护住林冲，击退林道上全部伏兵", "required_events": ["ambush_broken"], "forbidden_events": []},
		{"id": "pine_road_open", "label": "击退西口领头的眼线，打开正路", "required_events": ["pine_road_open"], "forbidden_events": []},
	]


func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "lu_zhishen",
		"partner_key": "lin_chong",
		"role_tag": "近战破阵 · 控场开团",
		"core_goal": campaign_core_goal(),
		"threat": "董超、薛霸押着林冲前行。二人回头时可藏入林中，等到举棍再现身。也可提早出手，附近眼线会赶来。",
		"fail_condition": "鲁智深或林冲阵亡，或未能在水火棍落下前救下林冲。",
		"skills": ["lu_zhishen_q", "lu_zhishen_w", "lu_zhishen_e", "lu_zhishen_r"],
	}


func map_w() -> int: return 52
func map_h() -> int: return 40
func map_theme() -> String: return "marsh"
func map_base() -> int: return T.GRASS
func camera_start_cell() -> Vector2i: return Vector2i(36, 18)


func deploy_hint() -> String:
	return "松林与芦丛便于藏身。救下林冲后，可破西口暗卡或走南林小道。"


func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "董超、薛霸受陆谦买嘱，要在野猪林害林冲性命。鲁智深放心不下，一路暗中跟来。"},
		{"who": "鲁智深", "key": "lu_zhishen", "text": "洒家且借林荫暗随至大松树下，待这两个贼子动手时一禅杖掀翻，再与林教头杀出林去！"},
	]


func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	# 保留鲁智深与林冲完整四技能组；仅调校本幕外观与敌方节拍数值。
	defs["lu_zhishen"]["art_variant"] = "lu_zhishen_rescue"
	defs["dong_chao"]["art_variant"] = "dong_chao_escort"
	defs["xue_ba"]["art_variant"] = "xue_ba_escort"
	defs["dong_chao"]["hp"] = 190
	defs["dong_chao"]["atk"] = 16
	defs["xue_ba"]["hp"] = 190
	defs["xue_ba"]["atk"] = 16
	defs["gong_ren"]["hp"] = 95
	defs["gong_ren"]["atk"] = 14
	defs["guan_dao"]["hp"] = 115
	defs["guan_dao"]["atk"] = 16
	defs["guan_gong"]["hp"] = 75
	defs["guan_gong"]["atk"] = 15
	defs["guan_zhanzi"]["hp"] = 190
	defs["guan_zhanzi"]["atk"] = 22
	defs["lu_qian"]["hp"] = 460
	defs["lu_qian"]["atk"] = 28
	defs["lu_qian"]["cd"] = 0.92
	defs["lu_qian"]["speed"] = 84


func paint_map(map: GameMap) -> void:
	map.fill_rect(0, 0, 52, 7, T.CLIFF)
	map.fill_rect(0, 33, 52, 7, T.CLIFF)
	# 野猪林密松与芦丛：兼顾隐蔽路线与南北通透走位
	map.fill_ellipse(Vector2(14, 12), 4, 2, T.FOREST)
	map.fill_ellipse(Vector2(33, 12), 5, 2, T.FOREST)
	map.fill_ellipse(Vector2(42, 13), 4, 2, T.FOREST)
	map.fill_ellipse(Vector2(21, 27), 4, 2, T.FOREST)
	map.fill_ellipse(Vector2(35, 27), 4, 2, T.FOREST)
	map.fill_ellipse(Vector2(11, 27), 4, 2, T.FOREST)
	# 林间官道：东林口 → 行刑松树 → 陆谦暗卡 → 西林口
	map.paint_path([Vector2(49, 20), Vector2(39, 20), Vector2(32, 20), Vector2(27, 20), Vector2(19, 20), Vector2(11, 20), Vector2(4, 20), Vector2(1, 20)], 1, T.ROAD)
	# 行刑大松树空地
	map.fill_ellipse(Vector2(PINE.x, PINE.y), 4, 2, T.DRYHILL, [T.DRYHILL, T.GRASS])
	# 伏身芦丛
	map.fill_ellipse(Vector2(25, 15), 3, 2, T.REEDS)
	map.fill_ellipse(Vector2(31, 25), 3, 2, T.REEDS)
	# 南林绕行小道（通往西林口，林荫掩护但可畅通穿行）
	map.paint_path([Vector2(22, 23), Vector2(19, 27), Vector2(13, 28), Vector2(7, 26), Vector2(4, 21)], 1, T.FOREST)
	map.fill_ellipse(Vector2(14, 28), 3, 1, T.REEDS)


func decorate(map: GameMap) -> void:
	map.decor = [
		["pine", Vector2i(27, 17), 64.0],
		["rocks", Vector2i(10, 9), 48.0], ["rocks", Vector2i(42, 31), 48.0],
		["rocks", Vector2i(6, 30), 44.0], ["pine", Vector2i(15, 30), 52.0],
		["pine", Vector2i(38, 11), 52.0],
	]


func _tune_hero_skills(u: SagaUnit) -> void:
	if u == null or not is_instance_valid(u):
		return
	for i in range(u.ability_slots.size()):
		u.ability_slots[i]["rank"] = 2 if i < 3 else 1
	u._recompute_hero_stats()


func hero_awaiting_rescue(hero_key: String) -> bool:
	return hero_key == "lin_chong" and not rescued and (_alive(lin_prisoner) or _alive(lin_bound))


func _alive(u: SagaUnit) -> bool:
	return u != null and is_instance_valid(u) and u.hp > 0.0 and u.story_outcome == ""


func _remove_unit_cleanly(b, u: SagaUnit) -> void:
	if u != null and is_instance_valid(u):
		b.units.erase(u)
		b.selection.erase(u)
		u.queue_free()


func deploy(b) -> void:
	escorts.clear()
	scouts.clear()
	ambush_squad.clear()
	checkpoint_guards.clear()
	bypass_patrol.clear()
	escort_subdued = [false, false]
	lin_bound = null
	lin_hero = null
	lu_qian = null

	lin_prisoner = b.spawn_at("lin_chong", SagaUnit.FACTION_LIANG, b.map.nearest_open(Vector2i(37, 20)))
	if lin_prisoner == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	lin_prisoner.display_name = "林冲·披枷"
	lin_prisoner.art_variant = "lin_chong_prisoner"
	lin_prisoner.is_noncombat = true
	lin_prisoner.is_hero = false
	lin_prisoner.atk = 0.0
	lin_prisoner.ability_slots.clear()
	lin_prisoner.passive = true
	lin_prisoner.stance = SagaUnit.STANCE_PASSIVE
	lin_prisoner.base_speed = 66.0
	lin_prisoner.hp = lin_prisoner.max_hp * 0.65

	for i in range(2):
		var g: SagaUnit = b.spawn_at(["dong_chao", "xue_ba"][i], SagaUnit.FACTION_GUAN, b.map.nearest_open(Vector2i(38, 19 + i * 2)))
		if g == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		g.passive = true
		g.stance = SagaUnit.STANCE_PASSIVE
		g.defeat_outcome = "subdued"
		escorts.append(g)

	# 暗藏在松树附近的 2 名陆谦眼线公人，待拦棍/暴露后现身夹击
	for cell in [Vector2i(25, 16), Vector2i(25, 24)]:
		var sc: SagaUnit = b.spawn_at("gong_ren", SagaUnit.FACTION_GUAN, b.map.nearest_open(cell))
		if sc != null:
			sc.display_name = "陆谦眼线"
			sc.passive = true
			sc.stance = SagaUnit.STANCE_PASSIVE
			scouts.append(sc)

	lu = b.spawn_at("lu_zhishen", SagaUnit.FACTION_LIANG, b.map.nearest_open(AMBUSH))
	if lu == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	_tune_hero_skills(lu)
	lu.passive = true
	lu.stance = SagaUnit.STANCE_PASSIVE


func on_start(b) -> void:
	st = STALK
	rescued = false
	shadow_exposed = false
	early_engaged = false
	escort_killed = false
	escorts_spared_done = false
	ambush_cleared = false
	lu_qian_defeated = false
	checkpoint_alerted = false
	lookback_active = false
	lookback_done = false
	victory = false
	exec_timer = EXEC_TIME
	lookback_t = 0.0
	untie_t = 0.0
	patrol_t = 0.0
	smoke_t = 0.0
	_first_move_cue = 6.0 if not b._touch_mode or b.touch_orders else 0.0

	b.select_members([lu], false)
	_march_convoy_to_pine(b)
	b.mission.begin("act1_stalk", "暗随押解 · 林荫待机", "沿北侧松林或南侧芦丛暗跟至大松树（草林隐蔽更难被发觉），待公人举棍时现身拦下；也可提前出手强救。")
	b.mission.enable_scrolling()
	_rebuild_stage_buttons(b)
	b.mission.set_status("解差若停步回头，先别急着跟上。")


func _march_convoy_to_pine(b) -> void:
	if _alive(lin_prisoner):
		lin_prisoner.order_move(b.map.cell_to_world(PINE))
	for i in range(escorts.size()):
		if _alive(escorts[i]):
			escorts[i].order_move(b.map.cell_to_world(PINE + Vector2i(1, -1 if i == 0 else 1)))


func _rebuild_stage_buttons(b) -> void:
	if b.mission == null:
		return
	if st == STALK or st == RESCUE_FIGHT:
		b.mission.add_level_button("pine_lu", "选中鲁智深", "立即选中鲁智深并居中视角。")
	else:
		b.mission.add_level_button("pine_heroes", "选中鲁林双雄", "同时选中鲁智深与林冲。")
	if st == BREAKOUT:
		b.mission.add_level_button("pine_route_gate", "查看 · 西口暗卡", "查看西口暗卡与守卡的眼线。")
		b.mission.add_level_button("pine_route_woods", "查看 · 南林绕行小道", "定位南林绕行小道：避开正面硬拼，仅少量眼线巡逻。")


func activate_mission_button(b, button_id: String) -> void:
	match button_id:
		"pine_lu":
			if _alive(lu):
				b.select_members([lu], false)
				b.center_camera_cell(b.map.world_to_cell(lu.position))
		"pine_heroes":
			var group: Array = []
			if _alive(lu): group.append(lu)
			if _alive(lin_hero): group.append(lin_hero)
			if not group.is_empty():
				b.select_members(group, false)
				b.center_camera_cell(b.map.world_to_cell(group[0].position))
		INTERCEPT_LOCATOR:
			if st == STALK and _alive(lin_bound):
				b.center_camera_cell(b.map.world_to_cell(lin_bound.position))
		"pine_route_gate":
			b.center_camera_cell(CHECKPOINT_CELL)
		"pine_route_woods":
			b.center_camera_cell(BYPASS_CELL)


func _ensure_intercept_locator(b) -> void:
	if st != STALK or not _alive(lin_bound) or b.mission.find_level_button(INTERCEPT_LOCATOR) != null:
		return
	var button: Button = b.mission.add_level_button(INTERCEPT_LOCATOR, "查看 · 大松树")
	button.get_parent().move_child(button, 0)
	b.mission.set_status("")
	b.mission.reveal_primary_level_button()


func refresh_forest_checkpoint(b) -> void:
	var m = b.mission
	if m == null or m._result_frozen or m.story_contract_version != 3: return
	# The v3 checkpoint contains actual events, not a prior victory.
	# Preserve stealth and a defeated ambush. The historical west fight
	# cannot fill the new road challenge, even if the old gate was clear.
	var goals := {}
	for entry in campaign_story_goals():
		var goal: Dictionary = entry.duplicate(true)
		goal.required_events = m._event_id_list(goal.required_events)
		goal.forbidden_events = m._event_id_list(goal.get("forbidden_events",[]))
		goal["state"] = m.STORY_PENDING
		goal["note"] = ""
		goal["reason"] = ""
		if goal.id == "stealth_rescue" and m.story_goals.has(goal.id):
			goal.state = m.story_goals[goal.id].state
		elif goal.id == "ambush_cleared" and m.has_event("ambush_broken"):
			goal.state = m.STORY_DONE
		elif goal.id == "pine_road_open" and lu_qian_defeated:
			goal.state = m.STORY_MISSED
		goals[goal.id] = goal
	m.story_goals = goals
	m.story_contract_version = story_contract_version()
	for i in escorts.size():
		var g = escorts[i]
		if not is_instance_valid(g) or g.hp <= 0: continue
		g.defeat_outcome = "subdued"
		if escort_subdued[i] or rescued:
			g.is_noncombat = true
			if g.story_outcome.is_empty(): g.resolve_story("subdued")
			if rescued: g.faction = SagaUnit.FACTION_LIANG
	if is_instance_valid(lu_qian):
		lu_qian.display_name = "守卡头目"
		lu_qian.art_variant = "gong_ren"
		lu_qian.queue_redraw()
	var gate := m.find_level_button("pine_route_gate") as Button
	if is_instance_valid(gate):
		var desc: Dictionary = gate.get_meta(m.PRESENTATION_META, {})
		desc["label"] = "查看 · 西口暗卡"
		desc["tooltip"] = "查看西口暗卡与守卡的眼线。"
		Localize.bind_text(gate, "查看 · 西口暗卡")
		Localize.bind_text(gate, "查看西口暗卡与守卡的眼线。", &"tooltip_text")
	if st == BREAKOUT:
		m.set_objective("护送林冲与鲁智深抵达西林口。可以正面破卡，也可以绕过南林。")
		m.set_status("西口有眼线把守，南林小道也能出林。")
	elif st == RESCUE_FIGHT:
		m.set_objective("击退两名眼线，护住林冲。董超、薛霸告饶后会退出战斗。")
		m.set_status("解差交给洒家，先护住林教头！")
	elif st == STALK:
		m.set_status("解差若停步回头，先别急着跟上。")
	for i in m.report.size():
		if "正路斩落陆谦" in m.report[i] or "正路击溃陆谦" in m.report[i]:
			m.report[i] = "西口眼线溃散，正路已通。"
	m._refresh_campaign_text()


func allows_checkpoint_save(b) -> bool:
	if victory or b.phase != b.Phase.FIGHT:
		return false
	if not _alive(lu):
		return false
	if rescued and not _alive(lin_hero):
		return false
	if not rescued and lin_bound != null and exec_timer <= 2.5:
		return false
	return true


func _in_cover(b, pos: Vector2) -> bool:
	var tt: int = b.map.t_world(pos)
	return tt == T.FOREST or tt == T.REEDS


func _detect_radius_for(b, pos: Vector2) -> float:
	var base := DETECT_COVER_R if _in_cover(b, pos) else DETECT_OPEN_R
	return base * (1.18 if lookback_active else 1.0)


func _escort_anchor() -> Vector2:
	for g in escorts:
		if _alive(g):
			return g.position
	if _alive(lin_prisoner):
		return lin_prisoner.position
	return Vector2.ZERO


func _trigger_rescue_fight(b, stealth_ok: bool, early: bool) -> void:
	if st != STALK:
		return
	st = RESCUE_FIGHT
	lookback_active = false
	early_engaged = early
	if not stealth_ok:
		shadow_exposed = true
		b.mission.mark("shadow_exposed", "行迹提前暴露，押送队与暗藏眼线立刻发难！")
	else:
		b.mission.mark("stealth_intercept", "禅杖破空而出，在水火棍落下前稳稳拦住！")

	lu.passive = false
	lu.stance = SagaUnit.STANCE_AGGRO
	if stealth_ok:
		lu.play_story_pose("intercept", "lu_zhishen_rescue", 0.55)
		b.msg("鲁智深：洒家在此！两个撮鸟休伤林教头！", 4.0)
	else:
		b.msg("董超：林子里有贼和尚埋伏！眼线快上，先结果了林冲！", 4.0)

	# 停止押解行进；若林冲尚未绑树，原地受惊止步，且取消行刑倒计时防软锁
	if _alive(lin_prisoner):
		lin_prisoner.order_stop()
	exec_timer = EXEC_TIME

	for g in escorts:
		if _alive(g) and g.story_outcome == "":
			g.passive = false
			g.stance = SagaUnit.STANCE_AGGRO
			if stealth_ok:
				g.apply_stun(1.2)
			g.order_attack(lu)

	for sc in scouts:
		if _alive(sc):
			sc.passive = false
			sc.stance = SagaUnit.STANCE_AGGRO
			sc.order_attack(lu)

	b.mission.begin("act1_rescue", "拦棍破围 · 救出林冲", "击退两名眼线，护住林冲。董超、薛霸告饶后会退出战斗。")
	_rebuild_stage_buttons(b)
	b.mission.set_status("解差交给洒家，先护住林教头！")


func on_unit_resolved(b, u, outcome: String) -> void:
	if outcome != "subdued" or not escorts.has(u): return
	if st == STALK:
		_trigger_rescue_fight(b, _alive(lin_bound), not _alive(lin_bound))
	_accept_surrender(b, escorts.find(u))


func _accept_surrender(b, i: int) -> void:
	if i < 0 or escort_subdued[i]: return
	var guard = escorts[i]
	if not is_instance_valid(guard): return
	escort_subdued[i] = true
	guard.is_noncombat = true
	guard._root_t = 0.0
	guard._stun_t = 0.0
	if guard.story_outcome == "":
		guard.resolve_story("subdued")
	if not b.mission.has_event("pine_plea"):
		b.mission.mark("pine_plea", "林冲：师兄住手！是陆虞候买嘱了他两个，且饶他们性命。")


func _check_escort_surrender(b) -> void:
	for i in escorts.size():
		var g = escorts[i]
		if not is_instance_valid(g) or escort_subdued[i]: continue
		if g.hp <= g.max_hp * 0.45 or g.story_outcome == "subdued":
			_accept_surrender(b,i)


func _follow_escort(b, delta: float) -> void:
	if not _alive(lin_hero) or not _alive(lu): return
	# Tag each crossing independently. Going straight to the exit without
	# attacking the checkpoint is a valid third outcome.
	for hero in [lu,lin_hero]:
		var cell: Vector2i = b.map.world_to_cell(hero.position)
		if cell.x >= 8 and cell.x <= 18 and cell.y >= 25:
			b.mission.events["pine_south_" + hero.key] = true
	if b.mission.has_event("pine_south_lin_chong") and b.mission.has_event("pine_south_lu_zhishen"):
		b.mission.events["pine_bypass"] = true
	# Subdued guards no longer auto-target, take hits or accept commands.
	# Reuse the normal terrain and path stepping so they can trail the convoy.
	for i in escorts.size():
		var guard = escorts[i]
		if not is_instance_valid(guard) or guard.story_outcome != "subdued": continue
		var pos: Vector2 = lin_hero.position + Vector2(54, -26 if i == 0 else 26)
		if guard.position.distance_to(pos) < 42.0:
			guard._stepped = false
			continue
		if guard._path_i >= guard._path.size() or guard._path[-1].distance_to(pos) > 96.0:
			var cell: Vector2i = b.map.nearest_open(b.map.world_to_cell(pos))
			guard._path = b.map.find_path(guard.position, b.map.cell_to_world(cell), guard.faction, guard.movement_profile)
			guard._path_i = 0
		guard._follow_path(delta)
		guard._request_redraw()


func _rescue_threat_cleared() -> bool:
	for sc in scouts:
		if _alive(sc):
			return false
	for i in range(escorts.size()):
		var g: SagaUnit = escorts[i]
		if _alive(g) and not escort_subdued[i]:
			return false
	return true


func _complete_rescue_and_start_act2(b) -> void:
	if rescued:
		return
	rescued = true

	# 先将披枷/绑树林冲切换为完整可操作战斗英雄林冲，并生成第二幕伏兵，
	# 再切换状态与触发 mission.mark/begin，避免 recheck_state 在伏兵生成前误判清场。
	var spawn_pos: Vector2 = b.map.cell_to_world(PINE)
	if _alive(lin_bound):
		spawn_pos = lin_bound.position
		_remove_unit_cleanly(b, lin_bound)
		lin_bound = null
	if _alive(lin_prisoner):
		spawn_pos = lin_prisoner.position
		_remove_unit_cleanly(b, lin_prisoner)
		lin_prisoner = null

	var hero_cell: Vector2i = b.map.nearest_open(b.map.world_to_cell(spawn_pos))
	lin_hero = b.spawn_at("lin_chong", SagaUnit.FACTION_LIANG, hero_cell)
	if lin_hero == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	_tune_hero_skills(lin_hero)
	lin_hero.hp = roundf(lin_hero.max_hp * 0.78)
	lin_hero.passive = false
	lin_hero.stance = SagaUnit.STANCE_AGGRO
	if _alive(lu):
		lu.heal(lu.max_hp * 0.15)
	b.select_members([lu, lin_hero], false)

	# 生成第二幕：中段林道官军伏兵（3 刀盾 + 2 弓手 + 1 伏兵队长）
	var act2_specs := [
		["guan_zhanzi", Vector2i(19, 20), "伏兵队长"],
		["guan_dao", Vector2i(20, 19), ""],
		["guan_dao", Vector2i(20, 21), ""],
		["guan_dao", Vector2i(18, 20), ""],
		["guan_gong", Vector2i(18, 18), ""],
		["guan_gong", Vector2i(18, 22), ""],
	]
	for spec in act2_specs:
		var e: SagaUnit = b.spawn_at(spec[0], SagaUnit.FACTION_GUAN, b.map.nearest_open(spec[1]))
		if e != null:
			if not String(spec[2]).is_empty():
				e.display_name = String(spec[2])
			e.stance = SagaUnit.STANCE_DEFEND
			ambush_squad.append(e)

	st = AMBUSH_FIGHT

	# The guards follow at the rear under Lu's supervision. The mercy is
	# narrative, never a free point on the new three-goal contract.
	for i in escorts.size():
		var g = escorts[i]
		if not is_instance_valid(g): continue
		_accept_surrender(b,i)
		g.faction = SagaUnit.FACTION_LIANG
		g.is_noncombat = true
		g.passive = true
		g.stance = SagaUnit.STANCE_PASSIVE
	if not escort_killed and escorts.size()==2 and escorts.all(func(g):return is_instance_valid(g) and g.story_outcome=="subdued"):
		escorts_spared_done = true
		b.mission.mark("escorts_spared", "董超、薛霸收起家伙，仍押林冲去沧州。鲁智深一路护送。")


	b.msg("林冲提枪在手：多谢师兄搭救！前方林道尚有陆谦伏兵，咱们一同杀出去！", 5.0)
	b.mission.begin("act2_ambush", "双雄合璧 · 林道破伏", "林冲已恢复战力加入战斗！联手击破前方林道伏兵，再择路突围西林口。")
	_rebuild_stage_buttons(b)
	b.mission.set_status("提示：林冲 Q 破阵突刺可击退伏兵、W 回马枪格挡反晕；鲁智深 R 禅杖回音专克敌群。")


func _spawn_act3_forces(b) -> void:
	if checkpoint_alerted:
		return
	checkpoint_alerted = true
	st = BREAKOUT

	# 正路暗卡沿用旧槽位，数据键只用于读旧档。
	lu_qian = b.spawn_at("gong_ren", SagaUnit.FACTION_GUAN, b.map.nearest_open(CHECKPOINT_CELL))
	if lu_qian == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	lu_qian.display_name = "守卡头目"
	lu_qian.max_hp = 320.0
	lu_qian.hp = lu_qian.max_hp
	lu_qian.atk = 21.0
	lu_qian.stance = SagaUnit.STANCE_DEFEND
	for spec in [
		["guan_dao", Vector2i(12, 19)],
		["guan_dao", Vector2i(12, 21)],
		["guan_gong", Vector2i(10, 18)],
		["guan_gong", Vector2i(10, 22)],
	]:
		var cg: SagaUnit = b.spawn_at(spec[0], SagaUnit.FACTION_GUAN, b.map.nearest_open(spec[1]))
		if cg != null:
			cg.stance = SagaUnit.STANCE_DEFEND
			checkpoint_guards.append(cg)

	# 南林绕行小道：仅 2 名巡逻眼线（可绕行或夹击）
	for cell in [Vector2i(16, 28), Vector2i(9, 27)]:
		var bp: SagaUnit = b.spawn_at("gong_ren", SagaUnit.FACTION_GUAN, b.map.nearest_open(cell))
		if bp != null:
			bp.display_name = "南林巡哨"
			bp.stance = SagaUnit.STANCE_DEFEND
			bypass_patrol.append(bp)

	b.msg("西口有眼线把守，南林小道也能出林。", 5.5)
	b.mission.begin("act3_breakout", "双路突围 · 杀出野猪林", "护送林冲与鲁智深抵达西林口。可以正面破卡，也可以绕过南林。")
	_rebuild_stage_buttons(b)
	b.mission.set_status("两人都到西口，解差便会接着押送林冲。")


func _ambush_alive_count() -> int:
	var n := 0
	for u in ambush_squad:
		if _alive(u):
			n += 1
	return n


func _both_at_exit(b) -> bool:
	var exit_pos: Vector2 = b.map.cell_to_world(EXIT_W)
	return rescued and _hero_at_exit(lu, exit_pos) and _hero_at_exit(lin_hero, exit_pos)


func _hero_at_exit(hero, exit_pos: Vector2) -> bool:
	return _alive(hero) and hero.position.distance_to(exit_pos) <= EXIT_R


func top_status(b) -> String:
	if st == STALK and _alive(lin_bound):
		return Localize.format_text("水火棍即将落下：%d 秒！立刻让鲁智深靠近大松树拦棍！", ceili(exec_timer))
	if st == STALK:
		return Localize.text("解差若停步回头，先别急着跟上。" if lookback_active else "暗随押解 · 林荫待机")
	if st == RESCUE_FIGHT:
		return Localize.text("解差交给洒家，先护住林教头！")
	if st == AMBUSH_FIGHT:
		return Localize.text("两人同出西林口，击退伏兵可恢复气血。")
	if st == BREAKOUT:
		var exit_pos: Vector2 = b.map.cell_to_world(EXIT_W)
		var arrived := int(_hero_at_exit(lu, exit_pos)) + int(_hero_at_exit(lin_hero, exit_pos))
		return Localize.format_text("西林口 · 双雄到位%d/2", arrived)
	return ""


func _try_win(b) -> void:
	if victory or b.phase != b.Phase.FIGHT:
		return
	if not _both_at_exit(b):
		return
	victory = true
	b.mission.mark("yezhulin_breakout", "鲁智深与林冲联手突出野猪林！")
	var detail := "鲁智深与林冲顺利杀出野猪林。"
	if b.mission.has_event("pine_road_open"):
		detail = "鲁智深和林冲击破暗卡，护送一行出了野猪林。"
	b.win(detail)


func recheck_mission_state(b) -> void:
	if victory or b.phase != b.Phase.FIGHT:
		return
	_ensure_intercept_locator(b)
	if st == RESCUE_FIGHT and not rescued and _rescue_threat_cleared() and untie_t <= 0.0:
		untie_t = 0.01
	if st in [AMBUSH_FIGHT, BREAKOUT] and not ambush_cleared and _ambush_alive_count() == 0:
		ambush_cleared = true
		if _alive(lu):
			lu.heal(lu.max_hp * 0.25)
		if _alive(lin_hero):
			lin_hero.heal(lin_hero.max_hp * 0.25)
		b.mission.mark("ambush_broken", "鲁林双雄合力荡平林道伏兵，双双回复气血！")
		_spawn_act3_forces(b)
	if rescued:
		_try_win(b)


func process(b, delta: float) -> void:
	if victory or b.phase != b.Phase.FIGHT:
		return
	if _first_move_cue > 0.0:
		_first_move_cue = maxf(0.0, _first_move_cue - delta)
		if _alive(lu) and lu._order_serial > 0:
			_first_move_cue = 0.0

	if not _alive(lu):
		b.lose("鲁智深力竭倒下，无人再能护林冲出林。")
		return
	if rescued and not _alive(lin_hero):
		b.lose("林冲在突围中阵亡。")
		return

	if rescued:
		_follow_escort(b,delta)
	match st:
		STALK:
			_process_stalk(b, delta)
		RESCUE_FIGHT:
			_process_rescue_fight(b, delta)
		AMBUSH_FIGHT:
			_process_ambush_fight(b, delta)
		BREAKOUT:
			_process_breakout(b, delta)


func _process_stalk(b, delta: float) -> void:
	# 1. 若玩家提前下令攻击任何押送/眼线单位，或对其造成伤害，立即进入提前强救
	for u in escorts + scouts:
		if _alive(u) and (u.hp < u.max_hp - 0.5 or lu._target == u):
			_trigger_rescue_fight(b, lin_bound != null, lin_bound == null)
			return

	# 2. 抵达大松树前：押送队行进 + 中途回头警戒 + 地形隐蔽检测
	if lin_bound == null:
		if not _alive(lin_prisoner):
			b.lose("林冲途中遇害。")
			return
		var pine_pos: Vector2 = b.map.cell_to_world(PINE)
		var lin_cell: Vector2i = b.map.world_to_cell(lin_prisoner.position)
		if not lookback_done and float(lin_cell.x) <= WATCH_X:
			lookback_done = true
			lookback_active = true
			lookback_t = 1.5
			lin_prisoner.order_stop()
			for g in escorts:
				if _alive(g):
					g.order_stop()
					g._face_dir(Vector2.RIGHT,true)
			b.msg("董超猛然停步回望：总觉得林边有动静…快藏进松林或芦丛！", 3.0)
		elif lookback_active:
			lookback_t -= delta
			if lookback_t <= 0.0:
				lookback_active = false
				_march_convoy_to_pine(b)

		var anchor := _escort_anchor()
		if anchor != Vector2.ZERO:
			var dr := _detect_radius_for(b, lu.position)
			if lu.position.distance_to(anchor) <= dr:
				_trigger_rescue_fight(b, false, true)
				return

		if lin_prisoner.position.distance_to(pine_pos) <= 44.0:
			# 抵达大松树，绑树行刑倒计时开启！
			var bp: Vector2 = lin_prisoner.position
			_remove_unit_cleanly(b, lin_prisoner)
			lin_prisoner = null
			lin_bound = b.spawn_at("lin_chong_bound", SagaUnit.FACTION_LIANG, b.map.world_to_cell(bp))
			if lin_bound != null:
				lin_bound.display_name = "林冲·绑于松树"
				lin_bound.art_variant = "lin_chong_bound"
			exec_timer = EXEC_TIME
			for g in escorts:
				if _alive(g):
					g._face_dir(bp-g.position,true)
			b.msg("薛霸举起水火棍：林冲，今日便是你的死期！鲁智深速冲松树拦棍！", 5.0)
			b.mission.set_title("千钧一发 · 禅杖拦棍")
			b.mission.set_objective("公人已举水火棍！立刻指挥鲁智深冲近大松树（或发动技能）现身救人！")
			_ensure_intercept_locator(b)
	else:
		# 已绑于松树下：倒计时内靠拢松树即触发完美暗随拦棍！
		exec_timer -= delta
		var pine_pos: Vector2 = lin_bound.position if _alive(lin_bound) else b.map.cell_to_world(PINE)
		if lu.position.distance_to(pine_pos) <= INTERCEPT_R:
			_trigger_rescue_fight(b, not shadow_exposed, false)
			return
		if exec_timer <= 0.0:
			b.lose("水火棍落下，未能及时救下林冲。")
			return


func _process_rescue_fight(b, delta: float) -> void:
	_check_escort_surrender(b)
	if _rescue_threat_cleared():
		untie_t += delta
		if untie_t >= 0.85:
			_complete_rescue_and_start_act2(b)


func _process_ambush_fight(b, _delta: float) -> void:
	if _ambush_alive_count() == 0:
		ambush_cleared = true
		if _alive(lu):
			lu.heal(lu.max_hp * 0.25)
		if _alive(lin_hero):
			lin_hero.heal(lin_hero.max_hp * 0.25)
		b.mission.mark("ambush_broken", "鲁林双雄合力荡平林道伏兵，双双回复气血！")
		_spawn_act3_forces(b)
		return
	# 若玩家选择不纠缠伏兵直接向西突进，提前激活西口布防，永不软锁
	var lu_x: int = b.map.world_to_cell(lu.position).x
	var lin_x: int = b.map.world_to_cell(lin_hero.position).x
	if mini(lu_x, lin_x) <= 15:
		_spawn_act3_forces(b)
		return
	_try_win(b)


func _process_breakout(b, delta: float) -> void:
	if not ambush_cleared and _ambush_alive_count() == 0:
		recheck_mission_state(b)
		if victory: return
	patrol_t += delta
	# 南林 2 名巡哨小范围来回巡走，保持路线鲜活可读
	if patrol_t >= 4.5:
		patrol_t = 0.0
		for i in range(bypass_patrol.size()):
			var bp: SagaUnit = bypass_patrol[i]
			if _alive(bp) and bp._target == null:
				var target_cell := Vector2i(14, 28) if i == 0 else Vector2i(8, 27)
				if bp.position.distance_to(b.map.cell_to_world(target_cell)) < 64.0:
					target_cell = Vector2i(18, 27) if i == 0 else Vector2i(12, 28)
				bp.order_move(b.map.cell_to_world(b.map.nearest_open(target_cell)))
	_try_win(b)


func on_unit_died(b, u: SagaUnit) -> void:
	# 立即清理已死引用，确保任意时刻中途存档不触发 UNBOUND_UNIT
	if u == lu:
		lu = null
		if not victory and b.phase == b.Phase.FIGHT:
			b.lose("鲁智深阵亡，未能护住林冲。")
		return
	if u == lin_hero:
		lin_hero = null
		if not victory and b.phase == b.Phase.FIGHT:
			b.lose("林冲阵亡。")
		return
	if u == lin_prisoner:
		lin_prisoner = null
		if not rescued and not victory and b.phase == b.Phase.FIGHT:
			b.lose("林冲遇害。")
		return
	if u == lin_bound:
		lin_bound = null
		if not rescued and not victory and b.phase == b.Phase.FIGHT:
			b.lose("林冲遇害。")
		return
	if u == lu_qian:
		lu_qian = null
		if not lu_qian_defeated:
			lu_qian_defeated = true
			b.mission.mark("pine_road_open", "西口眼线溃散，正路已通。")
		return

	for i in range(escorts.size()):
		if escorts[i] == u:
			escorts[i] = null
			escort_subdued[i] = true
			if not escort_killed:
				escort_killed = true
				b.mission.mark("escort_killed", "解差毙命，未能留全董超、薛霸性命。")
			return

	scouts.erase(u)
	ambush_squad.erase(u)
	checkpoint_guards.erase(u)
	bypass_patrol.erase(u)


func _draw_ground_ring(b, canvas: Node2D, center: Vector2, radius: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	points.resize(49)
	for index in range(points.size()):
		var offset := Vector2.from_angle(TAU * index / (points.size() - 1)) * radius
		points[index] = b.to_screen(center + offset)
	canvas.draw_polyline(points, color, width, true)


func draw_tactical_overlay(b, canvas: Node2D) -> void:
	if b.phase != b.Phase.FIGHT:
		return
	# 1. 开局首步松林隐蔽引导圈
	if _first_move_cue > 0.0 and st == STALK and not b._touch_mode and _alive(lu) and lu._order_serial == 0 and lu in b.selection:
		var landing: Vector2 = b.map.cell_to_world(FIRST_MOVE_POINT)
		if b.map.is_open_world(landing) and b.is_visible_world(landing):
			var c: Vector2 = b.to_screen(landing)
			var r := 15.0 + 2.0 * sin(_first_move_cue * 6.0)
			canvas.draw_arc(c, r, 0, TAU, 32, Color(0.08, 0.14, 0.09, 0.9), 5.0, true)
			canvas.draw_arc(c, r, 0, TAU, 32, Color(0.59, 0.93, 0.66, 0.95), 2.0, true)

	# 2. 潜行阶段：绘制押解队真实警戒圈（回头警惕时更醒目）
	if st == STALK and lin_bound == null:
		var anchor := _escort_anchor()
		if anchor != Vector2.ZERO and b.is_visible_world(anchor):
			var dr := _detect_radius_for(b, lu.position) if _alive(lu) else DETECT_OPEN_R
			var col := Color(0.95, 0.38, 0.28, 0.72) if lookback_active else Color(0.92, 0.76, 0.35, 0.42)
			_draw_ground_ring(b, canvas, anchor, dr, col, 2.5 if lookback_active else 1.5)

	# 3. 绑树行刑警报圈
	if st == STALK and _alive(lin_bound):
		# The bar shrinks with the same clock that determines intervention.
		var center: Vector2 = b.to_screen(lin_bound.position) + Vector2(0,-64)
		var left := clampf(exec_timer / EXEC_TIME, 0.0, 1.0)
		canvas.draw_rect(Rect2(center-Vector2(38,4),Vector2(76,8)),Color("241614"))
		canvas.draw_rect(Rect2(center-Vector2(36,2),Vector2(72.0*left,4)),Color("ebbd72") if left > 0.25 else Color("f46947"))
		var alpha := 0.78 + 0.11 * sin(exec_timer * 7.0)
		_draw_ground_ring(b, canvas, lin_bound.position, INTERCEPT_R, Color(0.95, 0.26, 0.22, alpha), 3.0)

	# 4. 突围阶段：西林口翠绿撤离信标
	if rescued:
		var ep: Vector2 = b.map.cell_to_world(EXIT_W)
		if b.is_visible_world(ep):
			_draw_ground_ring(b, canvas, ep, EXIT_R, Color(0.32, 0.88, 0.48, 0.85), 2.5)


func campaign_debrief(_mission) -> Array[Dictionary]:
	var rescue_txt := "暗随松树拦棍" if _mission.has_event("stealth_intercept") else ("强行提前破围" if shadow_exposed or early_engaged else "未定")
	var escort_txt := "求情留命，继续押送" if escorts_spared_done else ("未能同行" if escort_killed else "未定")
	var exit_txt := "抵达西口" if victory else "未定"
	if _mission.has_event("pine_road_open"):
		exit_txt = "正路破卡"
	elif _mission.has_event("pine_bypass"):
		exit_txt = "南林绕行突围" if victory else "绕入南林，未能出林"
	return [
		{"source": "救人方式 · %s", "args": [rescue_txt]},
		{"source": "董超薛霸 · %s", "args": [escort_txt]},
		{"source": "突围路线 · %s", "args": [exit_txt]},
	]
