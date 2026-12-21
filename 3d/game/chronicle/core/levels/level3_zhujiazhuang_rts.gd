extends LevelBase
## 第 5 幕《三打祝家庄》（C3-5 重塑版）：非对称攻城与真实守军调度。
## 结合 ChatGPT 评审：正门持续佯攻调走偏门含栾廷玉在内的大部守军，创造孙立内应窗口；
## 启用祝龙（正门）、祝彪（机动出击）、栾廷玉（机动预备队）；破主庄并救出七人即直接凯旋。
const Support := preload("res://chronicle/core/campaign_support.gd")
const EXTRA_FEINT := "zhu_scout_delay"
const EXTRA_SECONDS := 4.0
const T := GameMap.T
const SquadOrders := preload("res://chronicle/core/campaign_squad_orders.gd")
const CAMP := Vector2i(55, 28)
const CAMP_GOLD_CELLS := [Vector2i(51, 18), Vector2i(57, 18), Vector2i(60, 24)]
const MAIN_GATE := Vector2i(20, 28)
const SIDE_GATE := Vector2i(20, 18)
const MAIN_TOWER := Vector2i(17, 30)
const GATE_DEFENDER_POSTS := [Vector2i(15, 19), Vector2i(16, 18), Vector2i(15, 20), Vector2i(16, 19)]
const INSIDE_ACTION := "zhu_rts_inside"
const SEND_SUN_BUTTON := "zhu_send_sun_li"
const VIEW_SIDE_BUTTON := "zhu_view_side_gate"
const VIEW_MANOR_BUTTON := "zhu_view_manor"
const VIEW_DANGER_BUTTON := "zhu_view_evacuation_danger"
const EVACUATION_DANGER_NEAR := 3.0 * GameMap.CELL
const FEINT_RULE := "zhu_feint_rule"
const FEINT_HAPPENED := "zhu_feint_happened"
const FEINT_AT_SIDE := "zhu_feint_at_side"
const FEINT_SHIFTS := ["zhu_feint_guard_0", "zhu_feint_guard_1", "zhu_feint_guard_2", "zhu_feint_guard_3"]
const FEINT_PRESSURE_SECONDS := 6.0
const FEINT_WINDOW_SECONDS := 25.0
const FEINT_RETREAT_SECONDS := 10.0
const ESCORT_RULE := "zhu_ram_escort_rule"
const OUTPOST := Vector2i(36, 39)
const EXPANSION := Vector2i(36, 16)
const PRISON := Vector2i(11, 35)
const PRISON_AUTO_RADIUS := 145.0
const PRISON_THREAT_RADIUS := 120.0
const INNER_CONTACT := Vector2i(25, 18)
const NORTH_SIDE_APPROACH := Vector2i(35, 9)
const EVACUATION_RADIUS := 190.0
const EVACUATION_RALLY := CAMP + Vector2i(-3, 0)
const PRISONERS := ["shi_qian", "shi_xiu", "qin_ming", "yang_lin", "huang_xin", "wang_ying", "deng_fei"]
const FIELD_ACTORS := ["song_jiang", "lin_chong", "hua_rong", "sun_li", "liang_dao", "liang_qiang", "liang_gong", "liang_ma"]
const TROOPS := [{"key": "zhu_keke", "cost": "liang_dao"}, {"key": "zhu_gong", "cost": "liang_gong"}, {"key": "zhu_qi", "cost": "liang_ma"}]

var hall: SagaUnit
var song: SagaUnit
var gate: SagaUnit
var side_gate: SagaUnit
var enemy_base: SagaUnit
var outpost: SagaUnit
var hu: SagaUnit
var sun: SagaUnit
var zhu_long: SagaUnit
var zhu_biao: SagaUnit
var luan_tingyu: SagaUnit
var prisoners: Array[SagaUnit] = []
var workers: Array[SagaUnit] = []
var enemy_workers: Array[SagaUnit] = []
var enemy_nodes: Array[SagaUnit] = []
var reserve: Array[SagaUnit] = []
var trained: Array[SagaUnit] = []
var resource_guards: Array[SagaUnit] = []
var elapsed := 0.0
var train_clock := 35.0
var raid_clock := 65.0
var strategic_clock := 0.0
var stage := "scout"
var expansion_secured := false
var supply_cut := false
var inside_open := false
var prisoners_freed := false
var _evacuation_in_danger := false
var manor_fallen := false
var sent_sun := false
var main_breached := false
var ai_trained := 0
var ai_spent_gold := 0
var ai_spent_wood := 0
var raids_sent := 0
var raiders: Array[SagaUnit] = []
var raid_state := "muster"
var raid_strength := 0
var raid_elapsed := 0.0
var raid_think := 0.0
var raid_home := Vector2.ZERO
var raid_announced := false
var raid_warned := false
var outpost_scouted := false
var expansion_spotted := false
var gate_defenders: Array[SagaUnit] = []
var defense_state := "watch"
var defense_target := Vector2.ZERO
var defense_elapsed := 0.0
var defense_announced := false
var feint_window := 0.0
var victory := false
var ram_escorts: Array = []

func id() -> String: return "level3"
func title() -> String: return "三打祝家庄"
func subtitle() -> String: return "佯攻调兵·内应破门·非对称攻城"
func economy_enabled() -> bool: return true
func start_gold() -> int: return 320
func start_wood() -> int: return 220
func base_pop_cap() -> int: return 24
func start_age() -> int: return 3
func hero_start_rank() -> int: return 1
func hero_cap() -> int: return 4
func fog_enabled() -> bool: return true
func auto_start_after_intro() -> bool: return true
func compact_mission_panel() -> bool: return true
func map_w() -> int: return 64
func map_h() -> int: return 56
func map_theme() -> String: return "village"
func map_base() -> int: return T.GRASS
func camera_start_cell() -> Vector2i: return CAMP
func story_contract_version() -> int: return 2

func allows_checkpoint_save(b) -> bool:
	if victory or b == null or b.phase != b.Phase.FIGHT:
		return false
	if not _alive(hall) or not _alive(song):
		return false
	if prisoners.is_empty() or not _alive(prisoners[0]):
		return false
	return true

func campaign_core_goal() -> String:
	return "摧毁祝家庄大营并救出牢院中的时迁等好汉（两目标先后顺序不限），保住宋江、时迁与梁山前营即可凯旋。"

func campaign_story_goals() -> Array[Dictionary]:
	return [
		{"id": "zhu_capture", "label": "生擒扈三娘，仍按敌将看押", "required_events": ["zhu_hu_captured"]},
		{"id": "zhu_inside", "label": "由孙立内应开偏门，不强破偏门", "required_events": ["zhu_gate_opened"], "forbidden_events": ["zhu_side_breached"]},
		{"id": "zhu_seven", "label": "七名被囚好汉全部活着脱险", "required_events": ["zhu_seven_safe"], "forbidden_events": ["zhu_prisoner_lost"]},
	]

func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "song_jiang",
		"partner_key": "lin_chong",
		"role_tag": "非对称攻城 · 佯攻调兵 · 内应破庄",
		"core_goal": campaign_core_goal(),
		"threat": "祝龙守正门，祝彪从南营出击。正门持续施压六秒可引开偏门守军。撤走佯攻部队，守军会提前回防。",
		"fail_condition": "前营失守，或宋江、时迁重伤。",
		"skills": ["song_rally", "song_banner", "song_fire", "song_lead"],
	}

func deploy_hint() -> String:
	return "开局即备小队与双雄1级武技，可抢北矿扩军或拔南营断祝彪袭扰。正门持续攻打6秒可调走偏门栾廷玉与大部守军，派孙立2.5秒速开偏门里应外合；摧毁祝家庄大营并解救牢院七人即直接凯旋。"

func intro_lines() -> Array:
	var opening := "时迁、石秀、秦明等七位好汉陷在祝家庄。宋江、林冲领前部扎下独龙冈前营，祝氏三杰与教头栾廷玉重兵据险而守。"
	if OS.get_name() == "Windows" or preload("res://scripts/touch_shell.gd").enabled():
		var record := Campaign.level_record("level2")
		if record.get("earned_tactic") == "old_friends":
			opening = "宋江、戴宗在白龙庙会合水军，回到梁山。如今时迁等七人被困祝家庄，宋江与林冲已在独龙冈扎营。"
		elif record.get("cleared", false):
			opening = "江州脱险后，宋江又与旧部会师独龙冈。祝家庄扣下时迁等七人，林冲已在庄外扎营。"
	return [
		{"who": "旁白", "key": "narrator", "text": opening},
		{"who": "宋江", "key": "song_jiang", "text": "祝龙守正门、祝彪在南营蠢动、栾廷玉兼顾偏门。正门佯攻可将栾廷玉调离偏门，孙立兄弟便可乘虚换旗开门！"},
		{"who": "林冲", "key": "lin_chong", "text": "北面有金矿可夺、南营拆毁可断来援。破掉祝家庄大营再进牢院救出七位弟兄，大局即定！"},
	]

func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	for key in ["zhu_gate", "arrow_tower"]:
		defs[key]["fortification_damage_mult"] = 0.25
		defs[key]["fortification_faction"] = SagaUnit.FACTION_GUAN
	defs["hall"]["produces"] = ["lou_luo", "song_jiang", "lin_chong", "hua_rong"]
	for troop in TROOPS:
		for field in ["cost_gold", "cost_wood", "pop"]:
			defs[troop.key][field] = defs[troop.cost].get(field, 1 if field == "pop" else 0)
	for key in PRISONERS:
		defs[key]["hero_trainable"] = false
		defs[key]["pop"] = 0
	# 校准祝龙、祝彪、栾廷玉为本幕差异化名将，而非据守战后期高血 Boss
	defs["zhu_long"]["hp"] = 580
	defs["zhu_long"]["atk"] = 24
	defs["zhu_long"]["speed"] = 92
	defs["zhu_biao"]["hp"] = 460
	defs["zhu_biao"]["atk"] = 22
	defs["zhu_biao"]["speed"] = 94
	defs["luan_tingyu"]["hp"] = 680
	defs["luan_tingyu"]["atk"] = 28
	defs["luan_tingyu"]["speed"] = 84

func paint_map(map: GameMap) -> void:
	map.fill_rect(0, 0, 64, 56, T.GRASS)
	map.fill_rect(23, 7, 23, 42, T.FOREST)
	map.fill_rect(3, 10, 15, 36, T.FIELD)
	map.fill_rect(47, 13, 16, 33, T.GRASS)
	map.fill_ellipse(Vector2(EXPANSION), 8, 7, T.FIELD)
	map.fill_ellipse(Vector2(OUTPOST), 8, 7, T.PLAIN)
	map.paint_path([Vector2(CAMP), Vector2(44, 28), Vector2(39, 25), Vector2(30, 28), Vector2(10, 28)], 2, T.ROAD)
	map.paint_path([Vector2(49, 25), Vector2(44, 18), Vector2(EXPANSION), Vector2(25, 18), Vector2(12, 18)], 2, T.ROAD)
	map.paint_path([Vector2(49, 32), Vector2(45, 39), Vector2(OUTPOST), Vector2(29, 35), Vector2(28, 28)], 2, T.ROAD)
	for y in range(56):
		if y in [17, 18, 19, 27, 28, 29]:
			continue
		for x in [19, 20, 21]:
			map.set_cell_t(x, y, T.CLIFF)
	map.set_meta("campaign_wall_segments", [[Vector2(20, 0), Vector2(20, 16)], [Vector2(20, 20), Vector2(20, 26)], [Vector2(20, 30), Vector2(20, 55)]])

func decorate(map: GameMap) -> void:
	map.decor = [["forest", Vector2i(42, 23), 40.0], ["forest", Vector2i(31, 25), 40.0],
		["banner", Vector2i(53, 31), 96.0], ["rocks", Vector2i(39, 12), 44.0]]

func _alive(u) -> bool:
	return is_instance_valid(u) and u.hp > 0.0 and u.story_outcome == ""

func _guard(b, key: String, cell: Vector2i) -> SagaUnit:
	var u: SagaUnit = b.spawn_at(key, SagaUnit.FACTION_GUAN, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.set_stance(SagaUnit.STANCE_DEFEND)
	return u

func _resource(b, key: String, cell: Vector2i, faction: int, amount: float) -> SagaUnit:
	var u: SagaUnit = b.spawn_at(key, faction, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.res_left = amount
	return u

func deploy(b) -> void:
	hall = b.spawn_at("hall", SagaUnit.FACTION_LIANG, CAMP)
	if hall == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	hall.display_name = "梁山前营"
	var bar: SagaUnit = b.spawn_at("barracks", SagaUnit.FACTION_LIANG, Vector2i(55, 37))
	if bar == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	song = b.spawn_at("song_jiang", SagaUnit.FACTION_LIANG, Vector2i(50, 28))
	if song == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	var lin: SagaUnit = b.spawn_at("lin_chong", SagaUnit.FACTION_LIANG, Vector2i(49, 29))
	if lin == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	song.defeat_outcome = "retreated"
	lin.defeat_outcome = "retreated"
	# 开局即备完整 6 兵先遣小队（2刀2枪2弓），立即可以侦察、争矿或佯攻，零干等。
	var start_specs := [
		["liang_dao", Vector2i(48, 28)], ["liang_dao", Vector2i(48, 30)],
		["liang_qiang", Vector2i(49, 32)], ["liang_qiang", Vector2i(50, 32)],
		["liang_gong", Vector2i(51, 32)], ["liang_gong", Vector2i(52, 32)],
	]
	# Same six soldiers. Their first orders and approach are up to the player.
	var tactic := Support.selected(b.mission)
	var anchor := Vector2i.ZERO
	match tactic:
		"lin_guard": anchor = Vector2i(51, 30)
		"north_mine": anchor = Vector2i(45, 19)
		"south_camp": anchor = Vector2i(48, 37)
		"old_friends": anchor = Vector2i(40, 26)
	for i in range(start_specs.size()):
		var sp: Array = start_specs[i]
		var cell: Vector2i = sp[1]
		if anchor != Vector2i.ZERO: cell = anchor + Vector2i(i / 2, i % 2)
		var s: SagaUnit = b.spawn_at(sp[0], SagaUnit.FACTION_LIANG, cell)
		if s == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		if anchor != Vector2i.ZERO:
			s.order_hold_position()
			if tactic == "south_camp":
				b.mission.events["zhu_advance_%d" % s.entity_id] = true
	for i in range(6):
		var w: SagaUnit = b.spawn_at("lou_luo", SagaUnit.FACTION_LIANG, Vector2i(53 + i, 23))
		if w == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		workers.append(w)
	for c in CAMP_GOLD_CELLS:
		if _resource(b, "gold_mine", c, 0, 1500.0) == null:
			return
	for c in [Vector2i(59, 33), Vector2i(60, 36), Vector2i(60, 40), Vector2i(51, 42), Vector2i(55, 43), Vector2i(59, 44)]:
		if _resource(b, "tree", c, 0, 900.0) == null:
			return
	for c in [Vector2i(34, 13), Vector2i(38, 13)]:
		if _resource(b, "gold_mine", c, 0, 4000.0) == null:
			return
	for c in [Vector2i(31, 15), Vector2i(32, 12), Vector2i(40, 15)]:
		if _resource(b, "tree", c, 0, 1200.0) == null:
			return
	for spec in [["zhu_keke", Vector2i(36, 18)], ["zhu_keke", Vector2i(38, 18)], ["zhu_gong", Vector2i(33, 16)]]:
		var rg: SagaUnit = _guard(b, spec[0], spec[1])
		if rg == null:
			return
		resource_guards.append(rg)
	gate = b.spawn_at("zhu_gate", 1, MAIN_GATE)
	if gate == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	gate.display_name = "祝家庄正门"
	preload("res://chronicle/core/campaign_gate_visual.gd").configure_zhujiazhuang(gate)
	side_gate = b.spawn_at("zhu_gate", 1, SIDE_GATE)
	if side_gate == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	side_gate.display_name = "祝家庄偏门"
	side_gate.set_meta("campaign_no_auto_target", true)
	preload("res://chronicle/core/campaign_gate_visual.gd").configure_zhujiazhuang(side_gate)
	for c in [MAIN_TOWER, Vector2i(17, 20)]:
		var tower: SagaUnit = b.spawn_at("arrow_tower", 1, c)
		if tower == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tower.display_name = "护庄箭楼"
	outpost = b.spawn_at("barracks", 1, OUTPOST)
	if outpost == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	outpost.display_name = "庄客外营 · 拆除可断援"
	for spec in [["zhu_keke", Vector2i(39, 39)], ["zhu_gong", Vector2i(35, 36)]]:
		var og: SagaUnit = _guard(b, spec[0], spec[1])
		if og == null:
			return
		reserve.append(og)
	# 祝彪镇南营、主动带队袭扰外围；扈三娘守南侧、生擒看押记演义印
	zhu_biao = _guard(b, "zhu_biao", Vector2i(35, 38))
	if zhu_biao == null:
		return
	hu = _guard(b, "hu_sanniang", Vector2i(33, 41))
	if hu == null:
		return
	hu.defeat_outcome = "captured"
	enemy_base = b.spawn_at("hall", 1, Vector2i(10, 26))
	if enemy_base == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	enemy_base.display_name = "祝家庄大营 · 核心目标"
	# 偏门重兵预备队（受正门佯攻调度）：槽0 栾廷玉 + 2庄客 + 1弓手
	luan_tingyu = _guard(b, "luan_tingyu", GATE_DEFENDER_POSTS[0])
	if luan_tingyu == null:
		return
	gate_defenders.append(luan_tingyu)
	for i in range(1, 4):
		var key := "zhu_gong" if i == 3 else "zhu_keke"
		var gd: SagaUnit = _guard(b, key, GATE_DEFENDER_POSTS[i])
		if gd == null:
			return
		gate_defenders.append(gd)
	# 祝龙坐镇正门防线，另配牢院守卫
	zhu_long = _guard(b, "zhu_long", Vector2i(15, 28))
	if zhu_long == null:
		return
	for spec in [["zhu_keke", Vector2i(15, 26)], ["zhu_gong", Vector2i(16, 29)], ["zhu_keke", Vector2i(8, 34)], ["zhu_gong", Vector2i(9, 32)]]:
		if _guard(b, spec[0], spec[1]) == null:
			return
	for c in [Vector2i(5, 20), Vector2i(10, 17)]:
		var n: SagaUnit = _resource(b, "gold_mine", c, 1, 1600.0)
		if n == null:
			return
		enemy_nodes.append(n)
	for c in [Vector2i(5, 33), Vector2i(6, 37), Vector2i(14, 39)]:
		var n: SagaUnit = _resource(b, "tree", c, 1, 1000.0)
		if n == null:
			return
		enemy_nodes.append(n)
	for i in range(4):
		var ew: SagaUnit = b.spawn_at("lou_luo", 1, Vector2i(7 + i, 21))
		if ew == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		enemy_workers.append(ew)
	for i in range(PRISONERS.size()):
		var u: SagaUnit = b.spawn_at(PRISONERS[i], 2, PRISON + Vector2i(i % 3, i / 3))
		if u == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		u.is_captive = true
		u.is_noncombat = true
		u.passive = true
		u.stance = SagaUnit.STANCE_PASSIVE
		u.base_speed = 0.0
		u.atk = 0.0
		u.ability = ""
		u.ability_slots.clear()
		u.defeat_outcome = "retreated"
		u.art_variant = "bound_" + u.key
		prisoners.append(u)

func on_start(b) -> void:
	b.faction_res[1] = {"gold": 210.0, "wood": 120.0}
	for i in range(workers.size()):
		var node = b.nearest_free_gold(workers[i].position, null, workers[i]) if i < 3 else null
		if node == null:
			node = b.nearest_resource(workers[i].position, "wood", workers[i])
		if node != null:
			workers[i].order_gather(node)
	for i in range(enemy_workers.size()):
		enemy_workers[i].order_gather(enemy_nodes[i])
	b.mission.begin("zhu_rts", "第一打 · 扎营探路", "可抢北矿扩军或拔南营断祝彪来援；正门持续佯攻6秒可调走偏门栾廷玉，助孙立乘虚开偏门！")
	b.mission.events[FEINT_RULE] = true
	Support.announce(b.mission)
	b.mission.events[ESCORT_RULE] = true
	b.mission.enable_scrolling()
	b.mission.add_action("zhu_rts_recon", "探路 · 呼应孙立", Vector2i(42, 22), FIELD_ACTORS, 0.8, 72.0)
	b.mission.add_action("zhu_rts_rescue", Localize.text("解救牢院七位好汉"), PRISON + Vector2i(4, 0), FIELD_ACTORS, 1.2, 84.0)
	b.mission.add_map_locator("北面资源区", EXPANSION)
	b.mission.add_map_locator("庄客外营 · 祝彪/扈三娘", OUTPOST)
	b.mission.add_level_button("zhu_find_camp_gold", "查看 · 前营金矿", "优先查看工人较少的可见前营金矿。")
	b.msg("先遣小队与双雄已就绪！北可夺矿、南可拔营擒扈三娘，正门佯攻可把栾廷玉调离偏门！", 8.0)

func _introduce_sun(b) -> void:
	if sent_sun:
		return
	sent_sun = true
	sun = b.spawn_at("sun_li", 0, Vector2i(52, 25))
	if sun == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	sun.defeat_outcome = "retreated"
	sun.order_hold_position()
	b.mission.add_action(INSIDE_ACTION, "孙立内应 · 打开偏门", INNER_CONTACT, ["sun_li"], 5.0, 96.0, 64.0)
	b.mission.actions[INSIDE_ACTION]["quiet_complete"] = true
	b.mission.add_actor_locator(INSIDE_ACTION, "sun_li")
	if not _alive(side_gate):
		b.mission.block_action(INSIDE_ACTION, "偏门已被攻破，可直接入庄破营救人。")
	_update_inside_shortcut(b)
	b.msg("孙立与栾廷玉同门。他带登州众人来做内应，可趁正门佯攻打开偏门。", 9.0)

func _free_all_prisoners(b) -> void:
	if prisoners_freed:
		return
	prisoners_freed = true
	if b.mission.actions.has("zhu_rts_rescue"):
		var a: Dictionary = b.mission.actions["zhu_rts_rescue"]
		a.done = true
		if is_instance_valid(a.get("button")):
			a.button.disabled = true
		if is_instance_valid(a.get("marker")):
			a.marker.hide()
	for u in prisoners:
		if not _alive(u):
			continue
		u.faction = SagaUnit.FACTION_LIANG
		u.is_captive = false
		u.is_hero = false
		u.base_speed = 82.0
		u.art_variant = ""
		u.queue_redraw()
	b.mission.mark("zhu_prisoners_freed", "七名被囚好汉已脱困！")
	if manor_fallen:
		_try_finish(b)
	else:
		_add_evacuation_controls(b)
		b.msg("七名好汉已脱困！攻破祝家庄大营即直接凯旋，无需长途护送回营。", 7.0)

func _try_finish(b) -> void:
	if victory or b.phase != b.Phase.FIGHT:
		return
	if not _finish_ready():
		return
	victory = true
	if prisoners.size() == PRISONERS.size() and prisoners.all(_alive):
		b.mission.mark("zhu_seven_safe", "七名被囚好汉全部活着脱险！")
	b.mission.mark("zhu_victory", "祝家庄大营已破，时迁等众好汉全部脱困！")
	if b.mission.has_event(FEINT_AT_SIDE):
		b.win("祝家庄大营已毁，时迁等众好汉尽数脱困！佯攻调兵、里应外合大获全胜。")
	elif inside_open:
		b.win("内应打开偏门，梁山破庄救出了时迁等人。")
	else:
		b.win("梁山攻破祝家庄，时迁等人脱困。")

func on_mission_action(b, action_id: String, _actor) -> void:
	match action_id:
		"zhu_rts_recon":
			b.mission.mark("zhu_route_known", "探明北面金矿与南面祝彪外营，孙立已来投效。")
			b.lit_cells[EXPANSION] = 30.0
			b.lit_cells[OUTPOST] = 30.0
			_introduce_sun(b)
			if not b._gameplay_rng_issue.is_empty():
				return
		INSIDE_ACTION:
			if not _alive(sun) or not _alive(side_gate):
				return
			inside_open = true
			b.unregister_building_footprint(side_gate)
			side_gate.resolve_story("retreated")
			if b.hud != null and b.hud.has_method("_clear_info_toasts"):
				b.hud._clear_info_toasts()
			var during_feint := _feint_seconds_until_return(b) > 0.0 and _has_feint_guards(b.mission)
			if during_feint:
				b.mission.mark("zhu_gate_opened", "正门佯攻牵制生效！孙立趁虚打开偏门，内院门户洞开！")
				b.mission.mark(FEINT_AT_SIDE, "孙立打开偏门时，正门佯攻正牵制栾廷玉等守军。")
			else:
				b.mission.mark("zhu_gate_opened", "孙立打开偏门！注意偏门守军仍在，请大军掩护杀入！")
				_commit_gate_defense(b, SIDE_GATE)
		"zhu_rts_rescue":
			_free_all_prisoners(b)

func _rescued_members(only_shi_qian := false) -> Array:
	var candidates: Array = prisoners
	if only_shi_qian:
		candidates = [] if prisoners.is_empty() else [prisoners[0]]
	return candidates.filter(func(u): return _alive(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_captive and not u.garrisoned)

func _add_evacuation_controls(b) -> void:
	if b.mission.find_level_button("zhu_select_shi_qian") == null:
		b.mission.add_level_button("zhu_select_shi_qian", "选中 · 时迁", "选中并定位已脱困的时迁，保护他避开余敌。")
	if b.mission.find_level_button("zhu_select_rescued") == null:
		b.mission.add_level_button("zhu_select_rescued", "选中 · 获救好汉", "选中并定位已脱困的七位好汉。")

func _at_forward_camp(u) -> bool:
	return _alive(u) and _alive(hall) and u.position.distance_to(hall.position) < EVACUATION_RADIUS

func _rescued_outside_camp() -> Array:
	return _rescued_members().filter(func(u): return not _at_forward_camp(u))

func _evacuation_danger(b) -> SagaUnit:
	if b.hud.touch_ui or not prisoners_freed or not _alive(hall):
		return null
	for wounded: SagaUnit in _rescued_members():
		if wounded._hit_recent_t > 0.0:
			return wounded
		for enemy: SagaUnit in b.units:
			if not _alive(enemy) or enemy.faction != SagaUnit.FACTION_GUAN or enemy.atk <= 0.0 \
					or enemy.is_captive or enemy.garrisoned or enemy._invis_t > 0.0:
				continue
			var reach := maxf(EVACUATION_DANGER_NEAR, enemy.atk_range + enemy.radius + wounded.radius)
			if wounded.position.distance_squared_to(enemy.position) <= reach * reach and b.is_visible_world(enemy.position):
				return wounded
	return null

func _update_evacuation_danger_control(b, wounded: SagaUnit) -> void:
	_evacuation_in_danger = wounded != null
	var button: Button = b.mission.find_level_button(VIEW_DANGER_BUTTON)
	if wounded == null:
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
		return
	if button != null:
		return
	button = b.mission.add_level_button(VIEW_DANGER_BUTTON, "查看 · 伤员险情", "把镜头移到遇险的获救好汉。")
	button.get_parent().move_child(button, 0)

func _inside_action_available(b, action: Dictionary) -> bool:
	return not action.is_empty() and not action.done and String(action.get("blocked_reason", "")).is_empty() \
		and _alive(side_gate) and b.mission._valid_action_actor(sun, action)

func _side_gate_is_open(b) -> bool:
	return inside_open or b.mission.has_event("zhu_side_breached")

func _sun_ordered_to_side_gate(b) -> bool:
	return _alive(sun) and (sun.mission_order_active or sun.mission_order_arrival_t > 0.0) \
		and b.mission._nearest_clicked_action(sun.mission_order_target) == INSIDE_ACTION

func _update_inside_shortcut(b) -> void:
	var opened := _side_gate_is_open(b)
	if b.hud.touch_ui or (not sent_sun and not opened):
		return
	var action: Dictionary = b.mission.actions.get(INSIDE_ACTION, {})
	if not action.is_empty() and not action.done:
		# 正门佯攻的有效窗口内，孙立开门加速至 2.5 秒。
		action["duration"] = 2.5 if _feint_seconds_until_return(b) > 0.0 else 5.0
	var button: Button = b.mission.find_level_button(SEND_SUN_BUTTON)
	if opened or not _inside_action_available(b, action):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(SEND_SUN_BUTTON, "派孙立去偏门",
			"派孙立前往偏门旗标接应；正门佯攻调走守军时开门更快更安全。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()
	if opened and b.mission.find_level_button(VIEW_SIDE_BUTTON) == null:
		var locator: Button = b.mission.add_level_button(VIEW_SIDE_BUTTON, "查看 · 偏门",
			"定位祝家庄偏门入口。")
		locator.get_parent().move_child(locator, 0)
		b.mission.reveal_primary_level_button()

func _can_view_manor(b) -> bool:
	return not b.hud.touch_ui and (main_breached or _side_gate_is_open(b)) \
		and _alive(enemy_base) and b.is_explored_world(enemy_base.position)

func _update_manor_locator(b) -> void:
	var button: Button = b.mission.find_level_button(VIEW_MANOR_BUTTON)
	if not _can_view_manor(b):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
		return
	if button == null:
		button = b.mission.add_level_button(VIEW_MANOR_BUTTON, "查看 · 祝家庄大营",
			"定位祝家庄大营。")
		var danger_button: Button = b.mission.find_level_button(VIEW_DANGER_BUTTON)
		button.get_parent().move_child(button, 1 if danger_button != null else 0)
		b.mission.reveal_primary_level_button()

func _side_gate_route(b, target: Vector2, reach: float) -> PackedVector2Array:
	var route := PackedVector2Array()
	var origin := sun.position
	var cell: Vector2i = b.map.world_to_cell(origin)
	if not expansion_secured and cell.x > EXPANSION.x:
		var approach: Vector2 = b.map.cell_to_world(NORTH_SIDE_APPROACH)
		var north_path: PackedVector2Array = b.map.find_path(origin, approach, sun.faction, sun.movement_profile)
		if north_path.is_empty() or not north_path[-1].is_equal_approx(approach):
			return PackedVector2Array()
		route.append(approach)
		origin = approach
	var path: PackedVector2Array = b.map.find_path(origin, target, sun.faction, sun.movement_profile)
	if path.is_empty() or path[-1].distance_to(target) > reach \
			or not b.map._segment_open(path[-1], target, sun.movement_profile):
		return PackedVector2Array()
	route.append(target)
	return route

func _order_sun_to_side_gate(b) -> void:
	if b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var action: Dictionary = b.mission.actions.get(INSIDE_ACTION, {})
	if not _inside_action_available(b, action) or b.mission.active_action_id == INSIDE_ACTION:
		return
	if _sun_ordered_to_side_gate(b):
		return
	var target: Vector2 = b.map.cell_to_world(action.cell)
	var route := _side_gate_route(b, target, float(action.reach))
	if route.is_empty():
		b.mission.set_feedback("暂时走不到偏门旗标，请先清开通路或手动改道。")
		return
	var group := [sun]
	var move: Dictionary = b.mission.prepare_manual_move(group, target)
	if move.is_empty() or move.actor != sun:
		return
	b._stamp_manual(group)
	route[-1] = move.target
	for index in range(route.size()):
		sun.order_move(route[index], index > 0)
	b._stamp_mission_move(group, target)
	Sfx.play("order")
	b.mission.set_feedback("孙立已前往偏门接应。")

func activate_mission_button(b, button_id: String) -> void:
	if b.phase != b.Phase.FIGHT:
		return
	if button_id == SEND_SUN_BUTTON:
		_order_sun_to_side_gate(b)
		return
	if button_id == VIEW_SIDE_BUTTON:
		if not b.hud.touch_ui and _side_gate_is_open(b):
			b.mission._activate_map_locator("祝家庄偏门", SIDE_GATE)
		return
	if button_id == VIEW_MANOR_BUTTON:
		if _can_view_manor(b):
			b.mission._activate_map_locator("祝家庄大营 · 核心目标", b.map.world_to_cell(enemy_base.position))
		return
	if button_id == VIEW_DANGER_BUTTON:
		var wounded := _evacuation_danger(b)
		if wounded != null:
			b.mission._activate_map_locator(wounded.display_name, b.map.world_to_cell(wounded.position))
		return
	if button_id == "zhu_find_camp_gold":
		_view_camp_gold(b)
		return
	if button_id not in ["zhu_select_shi_qian", "zhu_select_rescued"]:
		return
	var only_shi_qian := button_id == "zhu_select_shi_qian"
	var members := _rescued_members(only_shi_qian)
	if members.is_empty():
		b.mission.set_status("时迁当前无法行动。" if only_shi_qian else "当前没有可选择的获救好汉。")
		return
	b.select_members(members, false)
	b.center_camera_cell(b.map.world_to_cell(members[0].position))
	b.mission.set_status("已选中时迁，请护其避开残敌。" if only_shi_qian else "已选中获救好汉，攻破祝家庄大营即可凯旋。")

func _view_camp_gold(b) -> void:
	var assignments := {}
	for u in b.units:
		if _alive(u) and u.faction == SagaUnit.FACTION_LIANG and u.is_worker \
				and u._state in [SagaUnit.ST_GATHER, SagaUnit.ST_RETURN] and is_instance_valid(u._gather_node):
			assignments[u._gather_node] = int(assignments.get(u._gather_node, 0)) + 1
	var best: SagaUnit = null
	var fewest := 0
	for mine in b.units:
		if not _alive(mine) or mine.key != "gold_mine" or mine.res_left <= 0.0:
			continue
		if b.map.world_to_cell(mine.position) not in CAMP_GOLD_CELLS \
				or not b.is_visible_world(mine.position) or b._resource_blocked(mine):
			continue
		var count := int(assignments.get(mine, 0))
		if best == null or count < fewest or (count == fewest and mine.res_left > best.res_left):
			best = mine
			fewest = count
	if best == null:
		b.mission.set_feedback("前营暂无可见的可采金矿。可争夺北矿，或在集市卖木。", 5.0)
		return
	b.center_camera_cell(b.map.world_to_cell(best.position))
	var prompt := "此矿约剩%d金，%d名工人采运。选工人后轻点金矿采集。" if b.hud.touch_ui \
		else "此矿约剩%d金，%d名工人采运。选工人右键金矿可采集。"
	b.mission.set_feedback(Localize.format_text(prompt, [ceili(best.res_left), fewest]), 5.0)

func _enemy_economy(b, delta: float) -> void:
	if not _alive(enemy_base):
		return
	train_clock -= delta
	if train_clock > 0.0:
		return
	train_clock = 18.0
	trained = trained.filter(func(u): return _alive(u))
	if trained.size() >= 18:
		return
	var spec: Dictionary = TROOPS[ai_trained % TROOPS.size()]
	var cost: Dictionary = b._defs[spec.cost]
	var enemy_pop := 0
	for unit in b.units:
		if _alive(unit) and unit.faction == 1 and not unit.is_building:
			enemy_pop += int(unit.setup_def.get("pop", 1))
	if enemy_pop + int(cost.get("pop", 1)) > 36:
		return
	var g := int(cost.get("cost_gold", 0))
	var w := int(cost.get("cost_wood", 0))
	if not b.faction_spend(1, g, w):
		return
	var at := OUTPOST + Vector2i(3, 0) if _alive(outpost) else Vector2i(14, 23)
	var u: SagaUnit = _guard(b, spec.key, at)
	if u == null:
		b.add_resources(g, w, 1)
		return
	trained.append(u)
	if _alive(outpost):
		reserve.append(u)
	ai_trained += 1
	ai_spent_gold += g
	ai_spent_wood += w

func _raids(b, delta: float) -> void:
	if raid_state == "muster":
		raid_clock = maxf(0.0, raid_clock - delta)
	else:
		raid_elapsed += delta
	raid_think -= delta
	if raid_think > 0.0:
		return
	raid_think = 0.5
	reserve.assign(SquadOrders.survivors(reserve))
	raiders.assign(SquadOrders.survivors(raiders))
	var home_alive := _alive(outpost) and _alive(enemy_base)
	var seeing_post: bool = _alive(outpost) and b.is_visible_world(outpost.position)
	if seeing_post:
		outpost_scouted = true
	_observe_expansion(b)
	if raid_state == "attack":
		if not raid_announced and _raiders_visible(b):
			raid_announced = true
			var msg_text := "祝彪率南营庄客袭来！可迎击来敌，或趁空虚拔除南营！" if _alive(zhu_biao) and zhu_biao in raiders \
				else "发现南营庄客出击队！可迎击，或分兵直捣外营断援。"
			b.msg(msg_text, 6.0)
		if raiders.is_empty():
			_reset_raid()
			return
		if SquadOrders.should_withdraw(raiders, raid_strength) or raid_elapsed >= 70.0:
			raid_state = "retreat"
			raid_elapsed = 0.0
			raid_home = b.map.cell_to_world(OUTPOST + Vector2i(3, 0) if home_alive else Vector2i(25, 28))
			SquadOrders.withdraw(raiders, raid_home)
			if _raiders_visible(b):
				b.msg("庄客出击队正在退守！可乘势追击或趁空档攻庄。", 5.0)
		return
	if raid_state == "retreat":
		var next_home: Vector2 = b.map.cell_to_world(OUTPOST + Vector2i(3, 0) if home_alive else Vector2i(25, 28))
		if raid_home != next_home:
			raid_home = next_home
			SquadOrders.withdraw(raiders, raid_home)
		if raiders.is_empty() or SquadOrders.gathered(raiders, raid_home) or raid_elapsed >= 40.0:
			SquadOrders.guard(raiders)
			if home_alive:
				for u in raiders:
					if u != zhu_biao and u.position.distance_to(raid_home) <= 150.0 and u not in reserve:
						reserve.append(u)
			_reset_raid()
		return
	if not home_alive:
		return
	var rally: Vector2 = b.map.cell_to_world(OUTPOST + Vector2i(3, 0))
	var available_count := reserve.size() + (1 if _alive(zhu_biao) and zhu_biao.position.distance_to(rally) <= 220.0 else 0)
	if raid_clock <= 15.0 and available_count >= 3 and seeing_post and not raid_warned:
		raid_warned = true
		b.msg("急报：祝彪正集结南营庄客准备袭营！可提前布防或抢攻外营。", 6.0)
	if raid_clock > 0.0 or available_count < 3:
		return
	for u in reserve:
		if u.position.distance_to(rally) <= 200.0:
			raiders.append(u)
	if _alive(zhu_biao) and zhu_biao.position.distance_to(rally) <= 240.0 and zhu_biao not in raiders:
		raiders.append(zhu_biao)
	if raiders.size() < 3:
		raiders.clear()
		return
	for u in raiders:
		reserve.erase(u)
	raid_strength = raiders.size()
	raid_state = "attack"
	raid_elapsed = 0.0
	raid_announced = false
	var target := EXPANSION if expansion_spotted and raids_sent % 2 == 1 else CAMP
	SquadOrders.advance(raiders, b.map.cell_to_world(target))
	raids_sent += 1

func _reset_raid() -> void:
	raiders.clear()
	raid_state = "muster"
	raid_strength = 0
	raid_elapsed = 0.0
	raid_clock = 50.0
	raid_announced = false
	raid_warned = false

func _raiders_visible(b) -> bool:
	return raiders.any(func(u): return _alive(u) and b.is_visible_world(u.position))

func _observe_expansion(b) -> void:
	if expansion_spotted:
		return
	var at: Vector2 = b.map.cell_to_world(EXPANSION)
	for target in b.units:
		if not _alive(target) or target.faction != SagaUnit.FACTION_LIANG or target.is_captive or target.garrisoned:
			continue
		if target.position.distance_to(at) > 180.0:
			continue
		for observer in resource_guards + reserve + raiders:
			if not _alive(observer):
				continue
			var sight := float(observer.setup_def.get("sight", 8)) * GameMap.CELL
			if observer.position.distance_to(target.position) <= sight and b.target_visible_to(observer, target):
				expansion_spotted = true
				return

func _commit_gate_defense(b, entrance: Vector2i) -> void:
	if _feint_seconds_until_return(b) > 0.0 and entrance == SIDE_GATE:
		return
	if defense_state not in ["watch", "feint", "returning"]:
		return
	if defense_state != "watch":
		_clear_feint_shifts(b.mission)
	b.mission.events.erase(EXTRA_FEINT)
	feint_window = 0.0
	gate_defenders.assign(SquadOrders.survivors(gate_defenders))
	if gate_defenders.is_empty():
		defense_state = "guard"
		return
	defense_state = "moving"
	defense_target = b.map.cell_to_world(entrance + Vector2i(-4, 0))
	defense_elapsed = 0.0
	SquadOrders.advance(gate_defenders, defense_target)

func _gate_defense_tick(b, delta: float) -> void:
	if defense_state != "moving":
		return
	defense_elapsed += delta
	gate_defenders.assign(SquadOrders.survivors(gate_defenders))
	if not defense_announced and gate_defenders.any(func(u): return b.is_visible_world(u.position)):
		defense_announced = true
		b.msg("栾廷玉率庄内机动预备队增援破口！可正面迎击，也可另辟一路夹击！", 6.0)
	if gate_defenders.is_empty() or SquadOrders.gathered(gate_defenders, defense_target, 100.0) or defense_elapsed >= 40.0:
		SquadOrders.guard(gate_defenders)
		defense_state = "guard"

func _front_tower(b) -> SagaUnit:
	var at: Vector2 = b.map.cell_to_world(MAIN_TOWER)
	for u in b.units:
		if _alive(u) and u.faction == SagaUnit.FACTION_GUAN and u.key == "arrow_tower" and u.position.distance_to(at) < GameMap.CELL * 0.5:
			return u
	return null

func _front_is_pressured(b, tower: SagaUnit) -> bool:
	if not _alive(gate) and not _alive(tower):
		return false
	var gate_pos: Vector2 = b.map.cell_to_world(MAIN_GATE)
	var count := 0
	for u in b.units:
		if not _alive(u) or u.faction != SagaUnit.FACTION_LIANG or u.is_building \
				or u.is_worker or u.is_noncombat or u.is_captive or u.garrisoned or u.is_summon or u.atk <= 0.0:
			continue
		var near_gate: bool = u.position.distance_to(gate_pos) <= 290.0
		var near_tower: bool = _alive(tower) and u.position.distance_to(tower.position) <= tower.atk_range + tower.radius + u.radius + 32.0
		if near_gate or near_tower:
			count += 1
			if count >= 2:
				return true
	return false

func _has_feint_guards(mission) -> bool:
	for index in range(mini(gate_defenders.size(), FEINT_SHIFTS.size())):
		if mission.has_event(FEINT_SHIFTS[index]) and _alive(gate_defenders[index]):
			return true
	return false

func _clear_feint_shifts(mission) -> void:
	for key: String in FEINT_SHIFTS:
		mission.events.erase(key)

func _feint_seconds_until_return(b = null) -> float:
	if defense_state != "feint":
		return 0.0
	if defense_elapsed > 0.0:
		var delay := EXTRA_SECONDS if b != null and b.mission.has_event(EXTRA_FEINT) else 0.0
		return minf(feint_window, maxf(0.0, FEINT_RETREAT_SECONDS + delay - defense_elapsed))
	return feint_window

func _feint_tick(b, seconds: float) -> void:
	if not b.mission.has_event(FEINT_RULE) or defense_state not in ["watch", "feint", "returning"] \
			or gate_defenders.size() > FEINT_SHIFTS.size():
		return
	if defense_state == "returning":
		var still_returning := false
		for index in range(gate_defenders.size()):
			var guard := gate_defenders[index]
			if not b.mission.has_event(FEINT_SHIFTS[index]) or not _alive(guard):
				continue
			if guard.position.distance_to(b.map.cell_to_world(GATE_DEFENDER_POSTS[index])) > 40.0:
				still_returning = true
			elif guard.stance == SagaUnit.STANCE_PASSIVE:
				SquadOrders.guard([guard])
		if still_returning:
			return
		_clear_feint_shifts(b.mission)
		defense_state = "watch"
		feint_window = 0.0
		if inside_open or b.mission.has_event("zhu_side_breached"):
			_commit_gate_defense(b, SIDE_GATE)
		return
	var pressured := _front_is_pressured(b, _front_tower(b))
	if defense_state == "feint":
		feint_window = maxf(0.0, feint_window - seconds)
		defense_elapsed = 0.0 if pressured else defense_elapsed + seconds
		var left := _feint_seconds_until_return(b)
		if left > 0.0:
			if left <= 4.0 and not b.mission.has_event("zhu_return_warning") and not _side_gate_is_open(b) and _has_feint_guards(b.mission):
				b.mission.events["zhu_return_warning"] = true
				b.msg("正门旗队准备回撤，留意偏门！", 4.0)
			return
		var window_expired := feint_window <= 0.0
		b.mission.events.erase(EXTRA_FEINT)
		defense_state = "returning"
		defense_elapsed = 0.0
		feint_window = 0.0
		for index in range(gate_defenders.size()):
			var guard := gate_defenders[index]
			if b.mission.has_event(FEINT_SHIFTS[index]) and _alive(guard):
				guard.order_move(b.map.cell_to_world(GATE_DEFENDER_POSTS[index]))
				guard.set_stance(SagaUnit.STANCE_PASSIVE)
		b.msg("佯攻已解除 · 守军正回防偏门" if window_expired else "正门压力解除，栾廷玉等守军回防偏门！可再次佯攻重开窗口。", 5.0)
		return
	var available := SquadOrders.survivors(gate_defenders)
	defense_elapsed = defense_elapsed + seconds if pressured and available.size() >= 2 else 0.0
	if defense_elapsed < FEINT_PRESSURE_SECONDS:
		return
	# 真实守军调度：调走偏门 60%~75% 守军（必含槽0 栾廷玉！）驰援正门，创造 25 秒偏门空虚窗！
	defense_state = "feint"
	b.mission.events.erase("zhu_return_warning")
	defense_elapsed = 0.0
	feint_window = FEINT_WINDOW_SECONDS
	var delayed: bool = b.mission.has_event(Support.PREFIX + "old_friends") and not b.mission.has_event(Support.SPENT)
	if delayed:
		b.mission.events[Support.SPENT] = true
		b.mission.events[EXTRA_FEINT] = true
		feint_window += EXTRA_SECONDS
	defense_target = b.map.cell_to_world(MAIN_GATE + Vector2i(-3, 0))
	var shift_count := maxi(1, available.size() - 1)
	for i in range(shift_count):
		var member: SagaUnit = available[i]
		var index := gate_defenders.find(member)
		if index >= 0 and index < FEINT_SHIFTS.size():
			b.mission.events[FEINT_SHIFTS[index]] = true
		var offset := Vector2(0.0, (float(i) - 1.0) * 28.0)
		SquadOrders.advance([member], defense_target + offset)
	if delayed:
		b.mission.mark(FEINT_HAPPENED, "故人引开守军，偏门回防延后四秒。孙立可趁机开门！")
	elif not b.mission.mark(FEINT_HAPPENED, "正门佯攻奏效！栾廷玉率偏门大部守军南调增援，孙立速趁25秒空虚窗打开偏门！"):
		b.msg("正门佯攻再次奏效！偏门守备空虚25秒，速令孙立开偏门！", 6.0)

static func escort_footman(u: SagaUnit) -> bool:
	return SquadOrders.alive(u) and u.faction == SagaUnit.FACTION_LIANG and u.movement_profile == "land" \
		and not (u.is_worker or u.is_hero or u.is_building or u.is_cavalry or u.is_captive or u.garrisoned or u.is_summon) \
		and u.atk > 0.0 and not u.key.begins_with("siege_")

static func escort_ram(u: SagaUnit) -> bool:
	return SquadOrders.alive(u) and u.faction == SagaUnit.FACTION_LIANG and u.key == "siege_ram"

func try_ram_escort(b, screen_point: Vector2, movers: Array, model: SagaUnit = null) -> bool:
	if not b.mission.has_event(ESCORT_RULE):
		return false
	var foot := movers.filter(escort_footman)
	if foot.is_empty():
		return false
	var ram: SagaUnit = model if model else b._unit_at(screen_point)
	if not escort_ram(ram):
		return false
	b._stamp_manual(foot)
	for u: SagaUnit in foot:
		u.order_stop()
		u.passive = false
		u._amove_dest = Vector2.ZERO
		u.set_stance(SagaUnit.STANCE_DEFEND)
		ram_escorts.append([u, ram])
	_escort_tick(b)
	b.msg(Localize.format_text("%d 名步兵护卫撞车。给步兵下新命令可解除护卫。", foot.size()), 4.0)
	return true

func cancel_ram_escort(movers: Array) -> void:
	if not ram_escorts.is_empty():
		ram_escorts = ram_escorts.filter(func(pair): return not movers.has(pair[0]))

func _escort_tick(b) -> void:
	var slots := {}
	for index in range(ram_escorts.size() - 1, -1, -1):
		var pair: Array = ram_escorts[index]
		if not is_instance_valid(pair[0]) or not escort_footman(pair[0]) or not is_instance_valid(pair[1]) or not escort_ram(pair[1]):
			if is_instance_valid(pair[0]) and escort_footman(pair[0]):
				pair[0].order_stop()
			ram_escorts.remove_at(index)
	for pair: Array in ram_escorts:
		var foot: SagaUnit = pair[0]
		var ram: SagaUnit = pair[1]
		var slot: int = slots.get(ram, 0)
		slots[ram] = slot + 1
		var reach := ram.radius + foot.radius + 22.0 + float(slot / 8) * 32.0
		var dest := ram.position + Vector2.from_angle(float(slot % 8) * TAU / 8.0) * reach
		if not b.map.is_open_world(dest, foot.movement_profile):
			dest = b.map.cell_to_world(b.map.nearest_open_from(b.map.world_to_cell(dest), b.map.world_to_cell(foot.position), foot.movement_profile))
		if foot._state == SagaUnit.ST_MOVE:
			if foot._home.distance_to(dest) > 48.0 and foot.position.distance_to(dest) > 42.0:
				foot._begin_move(dest)
		else:
			foot._home = dest
			foot._has_home = true

func _tick_prison_auto_rescue(b) -> void:
	if prisoners_freed:
		return
	var prison_w: Vector2 = b.map.cell_to_world(PRISON)
	var has_ally := false
	for u in b.units:
		if not _alive(u) or u.faction != SagaUnit.FACTION_LIANG or u.is_building or u.is_noncombat or u.is_captive or u.garrisoned:
			continue
		if u.position.distance_to(prison_w) <= PRISON_AUTO_RADIUS:
			has_ally = true
			break
	if not has_ally:
		return
	# 牢院近身无敌军即自动解救全部七位好汉
	for e in b.units:
		if _alive(e) and e.faction == SagaUnit.FACTION_GUAN and not e.is_building and e.position.distance_to(prison_w) <= PRISON_THREAT_RADIUS:
			return
	_free_all_prisoners(b)

func unit_tactical_hint(b, u: SagaUnit) -> String:
	if not _alive(u) or u.garrisoned or u._invis_t > 0.0:
		return ""
	if u.faction == SagaUnit.FACTION_GUAN and not b.is_visible_world(u.position):
		return ""
	if escort_ram(u) and b.mission.has_event(ESCORT_RULE):
		var count := 0
		for pair: Array in ram_escorts:
			if is_instance_valid(pair[1]) and pair[1] == u:
				count += 1
		if count > 0:
			return Localize.format_text("撞车护卫 · %d 名步兵跟随", count)
		if b.touch_orders:return preload("res://chronicle/core/touch_hud_words.gd").text("ram")
		return Localize.text("选中步兵，右键这辆撞车即可指定护卫。")
	if u == zhu_long:
		return Localize.text("祝龙 · 镇守正门防线，正面强攻须重点集火。")
	if u == zhu_biao:
		return Localize.text("祝彪 · 南营机动主将，会率庄客袭扰我方营地与矿区。")
	if u == luan_tingyu:
		return Localize.text("栾廷玉 · 庄内机动预备队，正门佯攻可将其调离偏门！")
	if u == outpost:
		return Localize.text("拆掉外营可断新援与祝彪出击；已出击的庄客仍在场。")
	if u in resource_guards:
		return Localize.text("北矿守军。击退后可占领两座富金矿扩军。")
	var seconds_left := _feint_seconds_until_return(b)
	if u == gate:
		if b.mission.has_event(FEINT_RULE):
			if seconds_left > 0.0 and _has_feint_guards(b.mission):
				return Localize.format_text("正门佯攻生效 · 栾廷玉等已南调（偏门空虚余%d秒）", ceili(seconds_left))
			if defense_state == "returning" and _has_feint_guards(b.mission):
				return Localize.text("佯攻已解除 · 守军正回防偏门")
			if defense_state == "watch" and SquadOrders.survivors(gate_defenders).size() >= 2:
				return Localize.text("正门佯攻 · 两名以上战斗单位持续施压6秒，可将偏门栾廷玉等守军南调！")
		return Localize.text("正攻可先用投石车拆箭楼，再让步兵护撞车攻门。")
	if u == side_gate:
		if _alive(sun):
			if seconds_left > 0.0:
				return Localize.text("偏门守备空虚！速派孙立前往接应，仅需2.5秒即可开门！")
			return Localize.text("偏门内有栾廷玉等重兵！建议先佯攻正门调兵，再派孙立内应。")
		if sent_sun:
			return Localize.text("孙立不在阵，可带器械攻破偏门。")
		return Localize.text("偏门可强攻，也可探路呼应孙立内应。")
	if u == sun and _alive(side_gate):
		return Localize.text("正门佯攻生效后令孙立赴偏门旗标，2.5秒即破偏门。")
	return ""

func _refresh_stage(b) -> void:
	var side_open := _side_gate_is_open(b)
	stage = "siege" if main_breached or side_open or manor_fallen or prisoners_freed else "contest" if expansion_secured or supply_cut or sent_sun else "scout"
	var heading := "第一打 · 扎营探路"
	var objective := "先遣小队可夺北矿或拔南营断祝彪来援；也可直接压向正门佯攻调兵。"
	if stage == "contest":
		heading = "第二打 · 调兵破局"
		objective = "正门持续施压六秒可引开偏门守军。撤走佯攻部队，守军会提前回防。"
	elif stage == "siege":
		heading = "第三打 · 破营救人"
		objective = "摧毁祝家庄大营并进入牢院救出七位好汉（先后顺序不限），完成即直接凯旋！"
	if not main_breached and not side_open and _alive(sun):
		var seconds_left := _feint_seconds_until_return(b)
		if seconds_left > 0.0 and _has_feint_guards(b.mission):
			heading = "佯攻生效 · 偏门空虚"
			objective = Localize.format_text("栾廷玉等偏门守军已被引向正门（余%d秒）！速派孙立2.5秒内应开偏门！", ceili(seconds_left))
	if sent_sun and not _alive(sun) and not main_breached and not side_open:
		objective = "孙立负伤，请改攻正门或强破偏门。"
	if manor_fallen and not prisoners_freed:
		heading = "营救 · 直奔牢院"
		objective = "祝家庄大营已毁！带兵清开牢院近身即可自动解救七位好汉并直接凯旋！"
	elif prisoners_freed and not manor_fallen:
		heading = "总攻 · 摧毁大营"
		objective = "七位好汉已脱困！保住时迁并摧毁祝家庄大营即可直接凯旋！"
	if prisoners_freed:
		var danger := _evacuation_danger(b)
		_update_evacuation_danger_control(b, danger)
	_update_manor_locator(b)
	if b.mission.stage_title != heading:
		b.mission.set_title(heading)
	if b.mission.objective != objective:
		b.mission.set_objective(objective)

func recheck_mission_state(b) -> void:
	if b == null or b.phase != b.Phase.FIGHT or victory:
		return
	_tick_prison_auto_rescue(b)
	_try_finish(b)
	if not victory:
		_refresh_stage(b)

func _cover_retreat(b) -> void:
	if not b.mission.has_event(Support.PREFIX + "lin_guard") or b.mission.has_event(Support.SPENT): return
	var lin = b.find_unit("lin_chong")
	if not _alive(lin) or not _alive(hall) or lin.position.distance_to(hall.position) > 360.0: return
	for u in b.units:
		if not _alive(u) or u == lin or u.faction != 0 or u.is_building or u.garrisoned: continue
		if u._combat_cool <= 0.0 or u._path_i >= u._path.size() or u.position.distance_to(lin.position) > 260.0: continue
		if u._path[-1].distance_to(hall.position) + 32.0 >= u.position.distance_to(hall.position): continue
		b.mission.events[Support.SPENT] = true
		u.apply_damage_reduction(0.25,6.0)
		lin.apply_damage_reduction(0.25,6.0)
		b.msg("林冲：当年师兄护我出林，今日我来接应诸位！",5.0)
		return


func _cover_advance(b) -> void:
	if not b.mission.has_event(Support.PREFIX + "south_camp") or b.mission.has_event(Support.SPENT): return
	var team: Array[SagaUnit] = []
	var engaged := false
	for u in b.units:
		if not _alive(u) or u.faction != SagaUnit.FACTION_LIANG or u.key not in ["liang_dao", "liang_qiang", "liang_gong"]: continue
		if not b.mission.has_event("zhu_advance_%d" % u.entity_id): continue
		team.append(u)
		if u._combat_cool > 0.0: engaged = true
	if not engaged: return
	b.mission.events[Support.SPENT] = true
	for u in team:
		u.apply_damage_reduction(0.20, 6.0)
	b.msg("前营接应，先遣队六秒内受到的伤害降低两成。", 5.0)


func process(b, delta: float) -> void:
	elapsed += delta
	_enemy_economy(b, delta)
	if not b._gameplay_rng_issue.is_empty():
		return
	_raids(b, delta)
	_gate_defense_tick(b, delta)
	strategic_clock -= delta
	if strategic_clock > 0.0:
		return
	strategic_clock = 0.5
	_cover_advance(b)
	_cover_retreat(b)
	_feint_tick(b, 0.5)
	_update_inside_shortcut(b)
	if not ram_escorts.is_empty():
		_escort_tick(b)
	preload("res://chronicle/core/zhujiazhuang_recovery_hint.gd").refresh(b)
	if not expansion_secured and resource_guards.all(func(u): return not _alive(u)):
		for u in b.units:
			if _alive(u) and u.faction == 0 and not u.is_building and not u.is_captive and u.position.distance_to(b.map.cell_to_world(EXPANSION)) < 220.0:
				expansion_secured = true
				b.mission.mark("zhu_resource_secured", "北面富金矿区已夺下，可派工人采金扩军！")
				b.msg("北面富金矿区已夺下：两座高储量金矿可供迅速爆兵！", 6.0)
				_introduce_sun(b)
				if not b._gameplay_rng_issue.is_empty():
					return
				break
	_tick_prison_auto_rescue(b)
	_try_finish(b)
	if not victory:
		_refresh_stage(b)

func on_unit_resolved(b, u, outcome: String) -> void:
	if outcome == "retreated" and (u == song or u == sun or u in prisoners):
		_remove_from_battle(b, u)
	elif u == hu and outcome == "captured":
		b.mission.mark("zhu_hu_captured", "扈三娘已被生擒看押！")

func on_unit_died(b, u) -> void:
	_remove_from_battle(b, u)


func _remove_from_battle(b, u) -> void:
	for index in range(ram_escorts.size() - 1, -1, -1):
		var pair: Array = ram_escorts[index]
		if is_instance_valid(pair[1]) and pair[1] == u:
			if is_instance_valid(pair[0]) and escort_footman(pair[0]):
				pair[0].order_stop()
			ram_escorts.remove_at(index)
		elif is_instance_valid(pair[0]) and pair[0] == u:
			ram_escorts.remove_at(index)
	if u == hall:
		b.lose("梁山前营被攻破，本次攻庄失败。下次请留意祝彪南营出击并及时回防。")
		return
	if u == song:
		b.lose("宋江重伤，攻庄失败。可让步兵先行。")
		return
	if not prisoners.is_empty() and u == prisoners[0]:
		b.lose("时迁重伤，营救失败。先清开牢院守军再救人。")
		return
	if u == outpost:
		supply_cut = true
		b.mission.mark("zhu_supply_cut", "南营已拔除！祝彪不再从外营集结来袭。")
		b.msg("南营已拔除，外围援军已断！", 6.0)
		_introduce_sun(b)
		if not b._gameplay_rng_issue.is_empty():
			return
	elif u == zhu_long:
		b.msg("正门守将祝龙已斩落马下，正门防线大乱！", 5.0)
	elif u == zhu_biao:
		b.msg("南营主将祝彪已被击破，外围袭扰锐减！", 5.0)
	elif u == luan_tingyu:
		b.msg("祝家庄教头栾廷玉已倒下，内院预备队群龙无首！", 5.0)
	elif u == gate:
		main_breached = true
		b.mission.mark("zhu_gate_breached", "祝家庄正门已被攻破，大军可直入庄内！")
		_commit_gate_defense(b, MAIN_GATE)
	elif u == side_gate:
		b.mission.mark("zhu_side_breached", "偏门被强攻攻破！")
		b.mission.block_action(INSIDE_ACTION, "偏门已被攻破，可直接入庄破营救人。")
		_commit_gate_defense(b, SIDE_GATE)
	elif u == sun:
		b.mission.block_action(INSIDE_ACTION, "孙立负伤，请改攻正门或强破偏门。")
		_update_inside_shortcut(b)
		b.msg("孙立负伤，请改攻正门或强破偏门。", 7.0)
	elif u == enemy_base:
		manor_fallen = true
		b.mission.mark("zhu_manor_fallen", "祝家庄大营已毁，敌军停止补兵！")
		if prisoners_freed:
			_try_finish(b)
		else:
			b.msg("祝家庄大营已毁！直奔牢院救出七位好汉即可直接凯旋！", 7.0)
	elif u in prisoners:
		b.mission.mark("zhu_prisoner_lost", "有好汉负伤离队。")

func campaign_debrief(mission) -> Array[Dictionary]:
	var side_result := "偏门未开"
	if inside_open:
		side_result = "孙立内应打开偏门"
	elif mission.has_event("zhu_side_breached"):
		side_result = "偏门由强攻攻破"
	var seconds := floori(mission.total_game_seconds)
	var alive_p := prisoners.filter(_alive).size()
	var lost := PRISONERS.size() - alive_p
	var count_label := "用时 %d:%02d · 七位好汉在队 %d/%d · 离队 %d" if prisoners_freed else "用时 %d:%02d · 牢院待救 %d/%d · 离队 %d"
	var rows: Array[Dictionary] = [
		{"source": count_label, "args": [floori(seconds / 60.0), seconds % 60, alive_p, PRISONERS.size(), lost]},
		{"source": "北矿 · %s · 南营 · %s（出击 %d 队）", "args": ["已夺下" if expansion_secured else "未夺下", "已断援" if supply_cut else "未拆", raids_sent]},
		{"source": "破庄方式 · %s · %s", "args": ["正门已破" if main_breached else "正门未破", side_result]},
	]
	if mission.has_event(FEINT_AT_SIDE):
		rows.append({"source": "战法评析 · 正门佯攻成功调走栾廷玉，孙立乘虚打开偏门，经典声东击西！"})
	elif not inside_open:
		rows.append({"source": "重玩建议 · 下次可尝试以小队持续施压正门6秒调走栾廷玉，再派孙立速开偏门。"})
	return rows

func _finish_ready() -> bool:
	return manor_fallen and prisoners_freed and _alive(hall) and _alive(song) and not prisoners.is_empty() and _alive(prisoners[0])

func top_status(b) -> String:
	if _evacuation_in_danger and not b.mission._expanded:
		return Localize.text("祝家庄 · 获救好汉遇险 · 查看任务目标")
	if not _side_gate_is_open(b) and not main_breached:
		var seconds_left := _feint_seconds_until_return(b)
		if seconds_left > 0.0:
			return Localize.format_text("祝家庄 · 正门佯攻生效！偏门空虚余%d秒", ceili(seconds_left))
		if defense_state == "returning" and _has_feint_guards(b.mission):
			return Localize.text("佯攻已解除 · 守军正回防偏门")
		if defense_state == "watch" and defense_elapsed > 0.0:
			return Localize.format_text("祝家庄 · 正门佯攻 %d/%d 秒", [floori(defense_elapsed), int(FEINT_PRESSURE_SECONDS)])
	var core := "大营已破 · 速救七人" if (manor_fallen and not prisoners_freed) else ("七人已救 · 速破大营" if (prisoners_freed and not manor_fallen) else ("攻庄破营" if stage == "siege" else "调兵探路"))
	var supply := "南营已断援" if supply_cut else ("祝彪出击中" if (raid_state == "attack" and _raiders_visible(b)) else "南营尚存")
	return Localize.format_text("祝家庄 · %s · %s · %s", [core, "北矿已夺" if expansion_secured else "北矿待争", supply])
