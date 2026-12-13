extends LevelBase
## 第 6 幕《大破连环马》（C3-6 重塑版）：兵种克制与阵型攻防。
## 结合 ChatGPT Batch 2 评审：连环马明确三态（未破连环70%高减伤→一次性钩破翻马眩晕并连锁拽翻至多2邻骑、不递归→永久解链由刀弓主力集火收割）；
## 钩镰手回归1人口专克骑兵，教场木桩400血改为可选演练+全军破阵强化；40秒韩滔前锋试探、90/155秒两路连环马（清波前推提前触发），
## 拆辎重营即时缴获金木而非干等45秒；砍除110秒投石车绕南，改为箭楼+彭玘+呼延灼正面强攻决战。
const T := GameMap.T
const Support := preload("res://scripts/campaign_support.gd")
const SUPPORT_HOOKS := {
	"hook_line":[Vector2i(25,20),Vector2i(25,22)],
	"reserve_hooks":[Vector2i(21,30),Vector2i(21,32)],
	"pincer":[Vector2i(23,23),Vector2i(23,39)],
}
const CAMP := Vector2i(10, 30)
const ENEMY_CAMP := Vector2i(54, 30)
const NORTH_POST := Vector2i(44, 12)
const SOUTH_POST := Vector2i(44, 49)
const LANES := [Vector2i(29, 21), Vector2i(30, 41)]
const RIDER_POSTS := [Vector2i(52, 20), Vector2i(52, 42)]
const DRILL := Vector2i(16, 45)
const DRILL_ENTRY := Vector2i(21, 45)
const LINK_SOURCE := 4705
const HOOK_KEYS := ["gou_lian", "xu_ning"]
const HOOK_TEAM_BUTTON := "lhm_select_hook_team"
const HOOK_FORMATION_BUTTON := "lhm_place_hook_line"
const HOOK_FORMATION_HINT := "按住鼠标左键拖出钩镰阵线，按 Esc 取消。"
const VANGUARD_WARN_TIME := 25.0
const VANGUARD_TIME := 40.0
const WAVE_TIMES := [90.0, 155.0]
const WAVE_WARN_LEAD := 18.0
const PLUNDER_GOLD := 140
const PLUNDER_WOOD := 80
const LINK_DR_GROUP := 0.70
const LINK_DR_SOLO := 0.45
const LINK_NEIGHBOR_RADIUS := 165.0
const CHAIN_TUMBLE_RADIUS := 145.0
const CHAIN_TUMBLE_MAX := 2
const CAMP_FALL_WAVE_EVENTS := ["lhm_north_after_camp_fall", "lhm_south_after_camp_fall"]
const CAMP_FALL_CHARGE := [
	"官军大营已破 · 北路待命连环马正冲向中军！",
	"官军大营已破 · 南路待命连环马正冲向中军！",
]
const LANE_WARNING := [
	"北路六骑连环马正在集结，18秒后沿北芦苇地冲锋！请列好钩镰阵线！",
	"南路六骑连环马正在集结，18秒后沿南芦苇地冲锋！",
]
const LANE_CHARGE := [
	"北路连环马全速冲锋！引至草林或双钩镰合击，钩倒一马即可连环拽翻邻骑！",
	"南路连环马全速冲锋！钩镰破链后立令刀弓与英雄集火收割！",
]
const LANE_SUPPLY_PLUNDER := [
	"北路辎重营已毁！缴获粮饷 +140金 / +80木，北路官军停止补援！",
	"南路辎重营已毁！缴获粮饷 +140金 / +80木，南路官军停止补援！",
]

var hall: Unit
var song: Unit
var xu: Unit
var hu: Unit
var han: Unit
var peng: Unit
var enemy_base: Unit
var dummy: Unit
var drill_lure: Unit
var riders: Array[Unit] = []
var posts: Array[Unit] = []
var workers: Array[Unit] = []
var enemy_workers: Array[Unit] = []
var enemy_nodes: Array[Unit] = []
var escorts: Array[Unit] = []
var vanguard: Array[Unit] = []
var towers: Array[Unit] = []
var waves := [{"time": WAVE_TIMES[0], "warned": false, "sent": false}, {"time": WAVE_TIMES[1], "warned": false, "sent": false}]
var elapsed := 0.0
var strategy_t := 0.0
var escort_t := 42.0
var _hook_line_start := Vector2.INF
var _hook_line_end := Vector2.INF
var _hook_line_mouse_button := MOUSE_BUTTON_NONE
var _hook_line_preview := PackedVector2Array()
var ai_trained := 0
var ai_spent_gold := 0
var ai_spent_wood := 0
var broken_count := 0
var lhm_killed := 0
var manor_fallen := false
var drill_entered := false
var drill_withdrew := false
var drill_coordinated := false
var drill_complete := false
var vanguard_warned := false
var vanguard_sent := false
var victory := false
var drill_lure_origin := Vector2.ZERO
var phase_title := ""

const PREPARE_BRIEFING := {"title": "列阵 · 迎战韩滔前锋", "objective": "钩镰破阵开局即可生效！40秒后韩滔领前锋试探，90秒北路连环马冲锋。兵营1人口速练钩镰手，拆辎重营立获+140金/+80木；教场演练可选，完成后强化全军钩镰破阵。"}
const SOUTH_BRIEFING := {"title": "转阵 · 迎击南路连环马", "objective": "北路连环马已溃！将钩镰队与刀弓主力调往南芦苇地迎击南路六骑；主动向东推进可提前引出南路骑队。"}
const DEFEND_BRIEFING := {"title": "破阵 · 钩倒一马连环俱翻", "objective": "连环马铁索相连时拥有70%高减伤！让钩镰手或徐宁近身钩破，翻马眩晕并连锁拽翻邻骑；解链后立即用刀弓与英雄集火收割！"}
const COUNTER_BRIEFING := {"title": "反攻 · 强破彭玘呼延灼大营", "objective": "十二骑连环马已全溃！集结步弓、英雄与攻城器械，正面突破营前箭楼、彭玘与呼延灼防线，摧毁官军大营即可凯旋。"}
const CAPTURED_COUNTER_BRIEFING := {"title": "反攻 · 韩滔已擒直捣大营", "objective": "韩滔已被生擒！护送主力与攻城器械击破彭玘、呼延灼与营前箭楼，摧毁官军大营即刻大胜。"}
const FINISH_BRIEFING := {"title": "扫尾 · 歼灭残余连环马", "objective": "官军大营已毁，残余连环马正孤注一掷冲来！钩破并全歼余骑即可凯旋。"}

func id() -> String: return "level4"
func title() -> String: return "大破连环马"
func subtitle() -> String: return "钩镰破链·连环俱翻·正面反攻"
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
func map_h() -> int: return 60
func map_theme() -> String: return "plain"
func map_base() -> int: return T.GRASS
func camera_start_cell() -> Vector2i: return CAMP
func story_contract_version() -> int: return 2

func allows_checkpoint_save(b) -> bool:
	if victory or b == null or b.phase != b.Phase.FIGHT:
		return false
	return alive(hall) and alive(song)

func campaign_core_goal() -> String:
	return "守住梁山中军与宋江，以钩镰枪破除十二骑连环马并正面摧毁呼延灼官军大营。"

func campaign_story_goals() -> Array:
	return [
		{"id": "lhm_training", "label": "教场演练：徐宁与钩镰手合击制服演练骑（获全军破阵强化）", "required_events": ["lhm_drill_complete"]},
		{"id": "lhm_hooks", "label": "十二骑均先由钩镰枪破链翻马", "required_events": ["lhm_all_hook_broken"], "forbidden_events": ["lhm_direct_break"]},
		{"id": "lhm_han", "label": "生擒百胜将韩滔", "required_events": ["lhm_han_captured"]},
		{"id": "lhm_hu", "label": "呼延灼败走青州", "required_events": ["lhm_hu_fled"]},
	]

func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "xu_ning",
		"partner_key": "song_jiang",
		"role_tag": "兵种克制 · 钩镰破链 · 阵型反攻",
		"core_goal": campaign_core_goal(),
		"threat": "未破阵连环马具70%铁索减伤，纯兵硬冲极难奏效！40秒韩滔率前锋试探，90/155秒南北两路各六骑连环马冲锋；钩倒一马可连锁拽翻至多2名邻骑，解链后由刀弓英雄集火收割，再正攻箭楼、彭玘与呼延灼大营。",
		"fail_condition": "梁山中军被毁或宋江阵亡。",
		"skills": ["xu_ning_q", "xu_ning_w", "xu_ning_e", "xu_ning_r"],
	}

func deploy_hint() -> String:
	return "钩镰枪手改为1人口专克骑兵，开局即可破除连环马70%铁索减伤并连锁拽翻邻骑！拆南北辎重营立获+140金/+80木并断援；可选教场400血木桩演练额外强化全军钩镰。清完十二骑后直取彭玘、呼延灼与官军大营！"

func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "呼延灼驱连环甲马压境，彭玘、韩滔分统先锋。徐宁已入梁山传授钩镰枪法，连环铁索虽硬，只要钩倒一马，邻骑便连环俱翻！"},
		{"who": "徐宁", "key": "xu_ning", "text": "钩镰手只需1人口，开局便可破链！草林中单人即可下钩，平地双钩镰或由我亲上，一钩翻马、连锁拽倒邻骑，再令刀弓合围立毙！"},
		{"who": "宋江", "key": "song_jiang", "text": "韩滔前锋40秒便至，南北连环马随后压上。拆其辎重营立夺粮饷，教场演练亦可助全军精进枪法；破尽十二骑后便直捣官军大营！"},
	]

func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	defs.hall.produces = ["lou_luo", "song_jiang", "xu_ning", "lin_chong", "hua_rong"]
	defs.barracks.produces = ["liang_dao", "liang_qiang", "liang_gong", "liang_ma", "gou_lian"]
	# 钩镰枪手：1人口专克骑兵核心，低基础攻不取代刀弓与攻城械
	var recruitment := {"pop": 1, "cost_gold": 30, "cost_wood": 18, "train_time": 16.0, "trained_at": "barracks", "min_age": 1, "hp": 105, "atk": 11, "bonus_cav": 2.8}
	for field in recruitment:
		defs.gou_lian[field] = recruitment[field]
	# 教场木桩 400 HP，避免未完成合击就被瞬秒
	defs["hook_training_dummy"] = {"name": "教场演练骑", "hp": 400, "atk": 0, "speed": 60, "cavalry": true, "radius": 13, "defeat_outcome": "subdued", "art_variant": "hook_training_dummy", "pop": 0}
	# 校准本幕三将：韩滔40s先锋、彭玘外营猛将、呼延灼压阵主帅
	defs["han_tao"]["hp"] = 360
	defs["han_tao"]["atk"] = 24
	defs["han_tao"]["speed"] = 110
	defs["peng_qi"]["hp"] = 440
	defs["peng_qi"]["atk"] = 28
	defs["peng_qi"]["speed"] = 104
	defs["hu_yanzhuo"]["hp"] = 680
	defs["hu_yanzhuo"]["atk"] = 36
	defs["hu_yanzhuo"]["speed"] = 108

func paint_map(map: GameMap) -> void:
	map.fill_rect(0, 0, 64, 60, T.GRASS)
	map.fill_rect(24, 10, 34, 42, T.PLAIN)
	for lane in LANES:
		map.fill_ellipse(Vector2(lane), 8, 7, T.MARSH)
		map.fill_ellipse(Vector2(lane), 6, 5, T.REEDS)
	map.paint_path([Vector2(CAMP), Vector2(20, 28), Vector2(34, 29), Vector2(ENEMY_CAMP)], 2, T.ROAD)
	map.paint_path([Vector2(13, 27), Vector2(25, 17), Vector2(36, 15), Vector2(NORTH_POST)], 1, T.ROAD)
	map.paint_path([Vector2(14, 35), Vector2(24, 45), Vector2(36, 48), Vector2(SOUTH_POST)], 1, T.ROAD)
	map.fill_ellipse(Vector2(7, 9), 7, 6, T.FOREST)
	map.fill_ellipse(Vector2(26, 53), 7, 4, T.FOREST)
	map.fill_rect(3, 21, 16, 17, T.GRASS)
	map.fill_rect(12, 43, 11, 6, T.PLAIN)

func decorate(map: GameMap) -> void:
	map.decor = [["banner", CAMP + Vector2i(-2, 0), 80.0], ["banner", ENEMY_CAMP + Vector2i(2, -1), 80.0], ["forest", Vector2i(25, 9), 42.0], ["rocks", Vector2i(36, 31), 40.0]]

func alive(u) -> bool:
	return is_instance_valid(u) and u.hp > 0 and u.story_outcome == ""

func _guard(b, key: String, cell: Vector2i) -> Unit:
	var u: Unit = b.spawn_at(key, 1, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.set_stance(Unit.STANCE_DEFEND)
	return u

func _resource(b, key: String, cell: Vector2i, amount: float) -> Unit:
	var u: Unit = b.spawn_at(key, 0, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.res_left = amount
	return u

func deploy(b) -> void:
	hall = b.spawn_at("hall", 0, CAMP)
	if hall == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	hall.display_name = "梁山中军"
	var bar: Unit = b.spawn_at("barracks", 0, Vector2i(8, 36))
	if bar == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	song = b.spawn_at("song_jiang", 0, Vector2i(14, 29))
	if song == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	xu = b.spawn_at("xu_ning", 0, Vector2i(15, 31))
	if xu == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	for i in range(6):
		var w: Unit = b.spawn_at("lou_luo", 0, Vector2i(5 + i, 25))
		if w == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		workers.append(w)
	var plan := Support.selected(b.mission)
	for i in range(6):
		var cell := Vector2i(17 + i % 3, 28 + i / 3)
		if i<2 and SUPPORT_HOOKS.has(plan): cell=SUPPORT_HOOKS[plan][i]
		if plan=="flank_supply" and i in [2,4]: cell=Vector2i(26 + (i-2)/2,16)
		var tr: Unit = b.spawn_at(["gou_lian", "gou_lian", "liang_dao", "liang_qiang", "liang_gong", "liang_gong"][i], 0, cell)
		if tr == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		if i<2 and plan=="reserve_hooks": b.mission.events["lhm_reserve_%d" % tr.entity_id]=true
		if (i<2 and SUPPORT_HOOKS.has(plan)) or (plan=="flank_supply" and i in [2,4]): tr.order_hold_position()
	for cell in [Vector2i(5, 20), Vector2i(10, 20)]:
		if _resource(b, "gold_mine", cell, 2400) == null:
			return
	for cell in [Vector2i(5, 39), Vector2i(8, 41), Vector2i(12, 40), Vector2i(3, 33)]:
		if _resource(b, "tree", cell, 1500) == null:
			return
	for cell in [Vector2i(36, 10), Vector2i(38, 51)]:
		if _resource(b, "gold_mine", cell, 4500) == null:
			return
	for cell in [Vector2i(33, 10), Vector2i(35, 52)]:
		if _resource(b, "tree", cell, 1800) == null:
			return

	enemy_base = b.spawn_at("hall", 1, ENEMY_CAMP)
	if enemy_base == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	enemy_base.display_name = "官军大营"

	# 官军大营前两座真实箭楼，形成决战火力阵线（取代绕南投石车跑图）
	for cell in [Vector2i(48, 25), Vector2i(48, 35)]:
		var tw: Unit = b.spawn_at("arrow_tower", 1, cell)
		if tw == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tw.display_name = "官军营前箭楼"
		towers.append(tw)

	for cell in [NORTH_POST, SOUTH_POST]:
		var post: Unit = b.spawn_at("barracks", 1, cell)
		if post == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		post.display_name = "北路辎重营" if cell == NORTH_POST else "南路辎重营"
		posts.append(post)
		for i in range(3):
			if _guard(b, "guan_dao" if i < 2 else "guan_gong", cell + Vector2i(-3, i * 2 - 2)) == null:
				return

	for lane in range(2):
		for i in range(6):
			var u: Unit = _guard(b, "lian_huan_ma", RIDER_POSTS[lane] + Vector2i(i / 3, (i % 3 - 1) * 2))
			if u == null:
				return
			u.set_meta("wave_group", lane)
			u.set_meta("formation_broken", false)
			u.set_meta("wave_state", "waiting")
			riders.append(u)

	hu = _guard(b, "hu_yanzhuo", Vector2i(51, 29))
	if hu == null:
		return
	hu.defeat_outcome = "retreated"

	peng = _guard(b, "peng_qi", Vector2i(47, 30))
	if peng == null:
		return

	# 40秒韩滔前锋试探小队：韩滔 + 2精骑 + 2刀盾，提前点燃中路交锋
	han = _guard(b, "han_tao", Vector2i(43, 29))
	if han == null:
		return
	han.defeat_outcome = "captured"
	for spec in [["guan_qi", Vector2i(42, 28)], ["guan_qi", Vector2i(42, 30)], ["guan_dao", Vector2i(43, 27)], ["guan_dao", Vector2i(43, 31)]]:
		var vu: Unit = _guard(b, spec[0], spec[1])
		if vu == null:
			return
		vanguard.append(vu)

	for cell in [Vector2i(49, 27), Vector2i(49, 33)]:
		if _guard(b, "guan_gong", cell) == null:
			return

	for cell in [Vector2i(58, 24), Vector2i(58, 37)]:
		var node := _resource(b, "gold_mine", cell, 1800)
		if node == null:
			return
		enemy_nodes.append(node)
	for i in range(2):
		var ew: Unit = b.spawn_at("lou_luo", 1, Vector2i(58, 27 + i * 7))
		if ew == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		enemy_workers.append(ew)

func on_start(b) -> void:
	b.faction_res[1] = {"gold": 180.0, "wood": 240.0}
	for i in range(workers.size()):
		var node = b.nearest_free_gold(workers[i].position, null, workers[i]) if i < 3 else null
		if node == null:
			node = b.nearest_resource(workers[i].position, "wood", workers[i])
		if node != null:
			workers[i].order_gather(node)
	for i in range(enemy_workers.size()):
		enemy_workers[i].order_gather(enemy_nodes[i])
	phase_title = PREPARE_BRIEFING.title
	b.mission.begin("lhm_rts", phase_title, PREPARE_BRIEFING.objective)
	b.mission.add_action("lhm_drill_reset", Localize.text("教场演练（可选·全军强化）"), DRILL + Vector2i(-2, 0), ["xu_ning"], 1.0, 64.0)
	b.mission.add_actor_locator("lhm_drill_reset", "xu_ning")
	b.mission.add_map_locator("北侧芦苇地", LANES[0])
	b.mission.add_map_locator("南侧芦苇地", LANES[1])
	b.mission.add_map_locator("北路辎重营", NORTH_POST)
	b.mission.add_map_locator("南路辎重营", SOUTH_POST)
	b.mission.add_map_locator("官军大营", ENEMY_CAMP)
	for cell in [LANES[0], LANES[1], NORTH_POST, SOUTH_POST]:
		b.lit_cells[cell] = 20.0
	b.msg("40秒后韩滔领前锋试探，90秒北路连环马冲锋！钩镰手1人口即可速练，破链后立令刀弓集火！", 9.0)

func on_mission_action(b, action_id: String, _actor) -> void:
	if action_id != "lhm_drill_reset" or drill_complete:
		return
	var replacement: Unit = b.spawn_at("hook_training_dummy", 1, DRILL_ENTRY)
	if replacement == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_REPLACEMENT")
		return
	xu = _actor
	if is_instance_valid(dummy):
		dummy.queue_free()
		b.units.erase(dummy)
	dummy = replacement
	dummy.set_meta("campaign_no_auto_target", true)
	dummy.passive = true
	dummy.set_stance(Unit.STANCE_PASSIVE)
	drill_lure = null
	drill_entered = false
	drill_withdrew = false
	drill_coordinated = false
	var action: Dictionary = b.mission.actions.lhm_drill_reset
	action.done = false
	action.button.disabled = false
	action.actor_button.disabled = false
	action.marker.show()
	b.mission.set_status("教场演练（400血木桩）：令徐宁与至少一名钩镰手合击制服演练骑，即可激发全军钩镰破阵强化！")

func _drill_tick(b) -> void:
	if not alive(dummy) or drill_complete:
		return
	if not drill_entered:
		for u in b.units:
			if alive(u) and u.faction == 0 and not u.is_building and not u.is_worker and u.key not in HOOK_KEYS and u.position.distance_to(dummy.position) < 96.0:
				drill_lure = u
				drill_lure_origin = u.position
				drill_entered = true
				dummy.order_move(b.map.cell_to_world(DRILL))
				break
	elif alive(drill_lure) and not drill_withdrew and drill_lure.position.distance_to(dummy.position) > 110.0:
		drill_withdrew = true
	if not drill_coordinated:
		var attackers: Array = _hook_team(b, dummy).filter(func(u): return u._target == dummy and u.position.distance_to(dummy.position) <= u.atk_range + u.radius + dummy.radius + 14.0)
		if attackers.has(xu) and attackers.any(func(u): return u.key == "gou_lian"):
			drill_coordinated = true

func _hook_team(b, rider) -> Array:
	return b.units.filter(func(u): return alive(u) and u.faction == 0 and u.key in HOOK_KEYS and not u.garrisoned and not u.is_captive and u._stun_t <= 0 and u._disarm_t <= 0 and u.position.distance_to(rider.position) <= 104.0 and b.map._segment_open(u.position, rider.position, u.movement_profile))

## 单一纯读破阵条件，同时供模拟与提示使用。
func hook_conditions(b, rider) -> Dictionary:
	if rider not in riders or not alive(rider):
		return {"valid": false}
	var terrain: int = b.map.t_world(rider.position)
	var impeded: bool = terrain in [T.REEDS, T.MARSH] or rider.temp_speed < 0.8 or rider._stun_t > 0.0
	var hooks: Array = _hook_team(b, rider)
	var attacking_hooks: Array = hooks.filter(func(h): return h._target == rider and h.position.distance_to(rider.position) <= h.atk_range + rider.radius + h.radius + 14.0)
	var attacking := not attacking_hooks.is_empty()
	var has_xu := hooks.any(func(h): return h.key == "xu_ning")
	var broken := bool(rider.get_meta("formation_broken", false))
	var enough_hooks := impeded or hooks.size() >= 2 or has_xu or drill_complete
	var breaker = attacking_hooks[0] if not attacking_hooks.is_empty() else (hooks[0] if not hooks.is_empty() else null)
	return {
		"valid": true, "broken": broken, "impeded": impeded,
		"partners": hooks.size(), "attacking": attacking, "has_xu": has_xu,
		"breaker": breaker,
		"ready": not broken and attacking and enough_hooks,
	}

func _drill_hint(b) -> String:
	if not alive(xu):
		return Localize.text("教场缺徐宁。可在中军重新招募，再摆演练骑。")
	var team := _hook_team(b, dummy)
	if xu not in team or not team.any(func(u): return u.key == "gou_lian"):
		return Localize.text("令徐宁与至少一名钩镰手贴近并合击400血演练骑，完成即获全军钩镰强化！")
	if drill_coordinated:
		return Localize.text("合击成立！击倒演练骑即可激发全军钩镰破阵强化。")
	return Localize.text("徐宁与钩镰手已就位，集火演练骑即可完成演练。")

func _hook_line_actor(unit) -> bool:
	return alive(unit) and unit.faction == Unit.FACTION_LIANG and unit.key == "gou_lian" \
		and not unit.garrisoned and not unit.is_captive

func _line_hooks(b) -> Array:
	return b.selection.filter(_hook_line_actor)

func _available_hook_line_team(b) -> Array:
	if b.hud.touch_ui or lhm_killed >= 12:
		return []
	return b.units.filter(_hook_line_actor)

func _update_hook_team_button(b) -> void:
	var button: Button = b.mission.find_level_button(HOOK_TEAM_BUTTON)
	var formation: Button = b.mission.find_level_button(HOOK_FORMATION_BUTTON)
	if _available_hook_line_team(b).size() < 2:
		cancel_hook_line()
		for action: Button in [button, formation]:
			if action != null:
				action.get_parent().remove_child(action)
				action.queue_free()
		return
	if button == null:
		button = b.mission.add_level_button(HOOK_TEAM_BUTTON, "选中 · 钩镰队",
			"一键选中全部钩镰枪手，按 Alt 拖动右键可划出阵线。")
		button.get_parent().move_child(button, 0)
	if formation == null:
		formation = b.mission.add_level_button(HOOK_FORMATION_BUTTON, "布阵 · 钩镰队", HOOK_FORMATION_HINT)
		formation.get_parent().move_child(formation, 0)
		b.mission.reveal_primary_level_button()

func begin_hook_line(b, point: Vector2, mouse_button := MOUSE_BUTTON_RIGHT) -> bool:
	if b.hud.touch_ui or _line_hooks(b).size() < 2:
		return false
	_hook_line_mouse_button = mouse_button
	_hook_line_start = point
	_hook_line_end = point
	_hook_line_preview.clear()
	return true

func begin_armed_hook_line(b, point: Vector2) -> bool:
	if _hook_line_mouse_button != MOUSE_BUTTON_LEFT or _hook_line_start != Vector2.INF:
		return false
	if not b.is_armed() and begin_hook_line(b, point, MOUSE_BUTTON_LEFT):
		return true
	cancel_hook_line()
	return false

func cancel_hook_line() -> void:
	_hook_line_start = Vector2.INF
	_hook_line_end = Vector2.INF
	_hook_line_mouse_button = MOUSE_BUTTON_NONE
	_hook_line_preview.clear()

func continue_hook_line(b, event: InputEvent) -> bool:
	if _hook_line_mouse_button == MOUSE_BUTTON_NONE:
		return false
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel_hook_line()
		return true
	if _hook_line_mouse_button == MOUSE_BUTTON_LEFT and event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_hook_line()
			return true
	if _hook_line_start == Vector2.INF:
		return false
	if event is InputEventMouseMotion:
		_hook_line_end = b.get_canvas_transform().affine_inverse() * event.position
		_hook_line_preview = _hook_line_slots(b, b.to_logic(_hook_line_start), b.to_logic(_hook_line_end), _line_hooks(b))
		return true
	if event is not InputEventMouseButton or event.button_index != _hook_line_mouse_button or event.pressed:
		return false
	var mouse: Vector2 = event.position
	var world: Vector2 = b.get_canvas_transform().affine_inverse() * mouse
	var from: Vector2 = b.to_logic(_hook_line_start)
	cancel_hook_line()
	if mouse.y < b.get_viewport_rect().size.y - RTSCamera.PANEL_H:
		_order_hook_line(b, from, b.to_logic(world))
	return true

func _arrival_warning(lane:int) -> String:
	var remaining:=maxi(0,ceili(float(waves[lane].time)-elapsed))
	if remaining==int(WAVE_WARN_LEAD):return LANE_WARNING[lane]
	return Localize.format_text("北路连环马还有%d秒发起冲锋！" if lane==0 else "南路连环马还有%d秒发起冲锋！",remaining)


func _warn_lane(b, overlay: Node2D, lane: int) -> void:
	# Keep the threat visible in the approach lane, never reveal hidden actors.
	var wave: Dictionary=waves[lane]
	if not wave.warned or wave.sent: return
	var place: Vector2=b.to_screen(b.map.cell_to_world(LANES[lane]))
	var line: Vector2=b.to_screen(b.map.cell_to_world(RIDER_POSTS[lane])).direction_to(place)
	var across:=line.orthogonal()
	var ink:=Color("f5cd72") if float(wave.time)-elapsed>6.0 else Color("ff795a")
	var top:=place-Vector2(0,52)
	overlay.draw_line(place,top,Color("26170d"),5.0,true)
	overlay.draw_line(place,top,ink,2.0,true)
	overlay.draw_colored_polygon(PackedVector2Array([top,top+Vector2(35,9),top+Vector2(0,19)]),ink)
	var text:=str(maxi(0,ceili(float(wave.time)-elapsed)))
	overlay.draw_string(ThemeDB.fallback_font,top+Vector2(4,14),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("281c12"))
	for i in 3:
		var tip:=place-line*(14.0+22.0*i+fmod(-elapsed*28.0,22.0))
		overlay.draw_polyline(PackedVector2Array([tip-line*9+across*8,tip,tip-line*9-across*8]),ink,2.5,true)


func _show_chain(b, overlay: Node2D) -> void:
	# A short flash follows the actual breaker and its specific neighbors.
	for original in riders:
		if not alive(original) or original._stun_t<=1.4 or not b.is_visible_world(original.position): continue
		if not b.mission.has_event("lhm_first_%d" % original.entity_id): continue
		var start: Vector2=b.to_screen(original.position)
		var fade:=clampf((original._stun_t-1.4)/0.8,0.0,1.0)
		overlay.draw_arc(start,16.0+12.0*(1.0-fade),0,TAU,30,Color(1.0,0.8,0.32,fade),2.5,true)
		for other in riders:
			if not alive(other) or not b.is_visible_world(other.position) or not b.mission.has_event("lhm_pair_%d_%d" % [original.entity_id,other.entity_id]): continue
			var end: Vector2=b.to_screen(other.position)
			overlay.draw_dashed_line(start,end,Color(1.0,0.65,0.22,fade),2.5,6.0)
			overlay.draw_circle(end,5.0,Color(1.0,0.8,0.35,fade))


func draw_tactical_overlay(b, overlay: Node2D) -> void:
	if b.phase==b.Phase.FIGHT:
		for lane in 2: _warn_lane(b,overlay,lane)
		_show_chain(b,overlay)
	if _hook_line_start == Vector2.INF:
		return
	var gold := Color(0.98, 0.78, 0.32, 0.96)
	var line_color := Color(0.76, 0.37, 0.31, 0.88) if _hook_line_preview.is_empty() else gold
	overlay.draw_line(_hook_line_start, _hook_line_end, line_color, 3.0, true)
	for point in _hook_line_preview:
		var spot: Vector2 = b.to_screen(point)
		overlay.draw_circle(spot, 8.0, Color(0.16, 0.12, 0.08, 0.92), true, -1.0, true)
		overlay.draw_circle(spot, 6.0, gold, true, -1.0, true)

func _hook_line_slots(b, from: Vector2, to: Vector2, hooks: Array) -> PackedVector2Array:
	var length := from.distance_to(to)
	if hooks.size() < 2 or length < 26.0:
		return PackedVector2Array()
	var spacing := 26.0
	for hook: Unit in hooks:
		spacing = maxf(spacing, hook.radius * 2.0 + 4.0)
	var samples := clampi(ceili(length / 10.0), 2, 300)
	var valid := PackedVector2Array()
	for index in range(samples + 1):
		var point := from.lerp(to, float(index) / samples)
		if b.map.is_open_world(point, "land") and (valid.is_empty() or point.distance_to(valid[-1]) >= spacing):
			valid.append(point)
	var count := mini(valid.size(), hooks.size())
	if count < 2:
		return PackedVector2Array()
	var slots := PackedVector2Array()
	for index in range(count):
		var slot := roundi(float(index) * (valid.size() - 1) / (count - 1))
		slots.append(valid[slot])
	return slots

func _order_hook_line(b, from: Vector2, to: Vector2) -> void:
	var hooks := _line_hooks(b)
	if hooks.size() < 2:
		return
	var slots := _hook_line_slots(b, from, to, hooks)
	if slots.is_empty():
		b.msg("沿可通行地面拖长一点，至少为两名钩镰手留出位置。", 3.0)
		return
	var axis := (to - from).normalized()
	hooks.sort_custom(func(a, c):
		var pa: float = a.position.dot(axis)
		var pc: float = c.position.dot(axis)
		return a.entity_id < c.entity_id if is_equal_approx(pa, pc) else pa < pc)
	var assigned: Array[Unit] = []
	var destinations := PackedVector2Array()
	# 只在松手后核对路径，避免拖动每一帧重复寻路。
	for index in range(slots.size()):
		var soldier: Unit = hooks[index]
		var target := slots[index]
		if not b.map._segment_open(soldier.position, target, soldier.movement_profile):
			var path: PackedVector2Array = b.map.find_path(soldier.position, target, soldier.faction, soldier.movement_profile)
			if path.is_empty() or not path[-1].is_equal_approx(target):
				continue
		assigned.append(soldier)
		destinations.append(target)
	if assigned.size() < 2:
		b.msg("钩镰队可到达的站位不足两处。请在可通行处另画阵线。", 3.0)
		return
	b._stamp_manual(assigned)
	for index in range(assigned.size()):
		var soldier: Unit = assigned[index]
		soldier.set_stance(Unit.STANCE_DEFEND)
		soldier.order_move(destinations[index])
	b.msg(Localize.format_text("钩镰布阵 · %d/%d 人前往站位", [assigned.size(), hooks.size()]), 3.0)

func unit_tactical_hint(b, unit) -> String:
	if not alive(unit):
		return ""
	if alive(dummy) and not drill_complete and (unit == dummy or (unit.key in HOOK_KEYS and unit._target == dummy)):
		return _drill_hint(b) if b.is_visible_world(dummy.position) else Localize.text("暂无视野，无法判断破阵条件")
	if unit == han and b.is_visible_world(unit.position):
		return Localize.text("可选演义 · 击败韩滔即可生擒")
	if unit == peng and b.is_visible_world(unit.position):
		return Localize.text("天目将彭玘 · 镇守官军大营前沿")
	if unit == enemy_base and b.is_visible_world(unit.position):
		for lane in range(waves.size()):
			if not waves[lane].sent and _lane_has_riders(lane):
				return Localize.text("若先攻破大营，待命连环马会立刻冲向中军。记得留钩镰守营。")
	var lane := posts.find(unit)
	if lane >= 0:
		if not b.is_visible_world(unit.position):
			return ""
		return Localize.text("摧毁辎重营立获 +140金 / +80木 缴获，并彻底断绝该路护军增援！")
	if unit in escorts:
		if not b.is_visible_world(unit.position):
			return Localize.text("暂无视野，无法判断破阵条件")
		var plan := _escort_plan(b, int(unit.get_meta("source_lane", -1)))
		return Localize.text({"muster": "护军集结中 · 拆辎重营可夺饷断援", "follow": "护军伴随连环马 · 刀弓先清步军", "retreat": "本路甲马已溃 · 护军退守大营"}.get(plan.get("phase", ""), ""))
	var rider = unit
	if unit.key in HOOK_KEYS and unit.faction == Unit.FACTION_LIANG:
		# A razed post may be freed one frame before the soldier retargets.
		# Validate it before asking a typed rider list to look it up.
		if alive(unit._target) and unit._target in riders and b.is_visible_world(unit._target.position):
			rider = unit._target
		else:
			if drill_complete:
				return Localize.text("全军钩镰已强化！单人近身即可钩翻连环马并连锁拽倒邻骑。")
			if unit.key == "gou_lian" and b.mission.find_level_button(HOOK_FORMATION_BUTTON) != null:
				return Localize.text("点「布阵 · 钩镰队」拖出阵线。草林中单人可破阵，平地双人或徐宁协同立破！")
			return Localize.text("钩镰破链：草林中单人可钩翻连环马；平地需两名钩镰或徐宁协同。")
	elif unit not in riders:
		return ""
	if not b.is_visible_world(rider.position):
		return Localize.text("暂无视野，无法判断破阵条件")
	var state := hook_conditions(b, rider)
	if not state.valid:
		return ""
	if state.broken:
		return Localize.text("铁索已断（永久解链）· 速令刀弓英雄集火收割！")
	var link: Dictionary = rider._damage_reduction_sources.get(LINK_SOURCE, {})
	var protection := float(link.get("amount", 0.0)) if float(link.get("t", 0.0)) > 0.0 else 0.0
	var guard := Localize.format_text("铁索连环减伤%d%%", roundi(protection * 100.0))
	var instruction := "钩镰条件已齐，近身攻击立破！"
	if not state.impeded and state.partners < 2 and not state.has_xu and not drill_complete:
		instruction = "引入芦苇沼泽（单人可破），或调2名钩镰/徐宁近身合击"
	elif not state.attacking:
		instruction = "钩镰已就位，攻击此骑即可钩翻并连锁拽倒邻骑"
	return Localize.format_text("%s · 钩镰%d人", [guard, state.partners]) + "\n" + Localize.text(instruction)

func _apply_single_break(b, target: Unit, breaker: Unit, burst_ratio: float, stun_dur: float, slow_dur: float, is_chain: bool) -> void:
	# 必须先置位 formation_broken 并剥离 LINK_SOURCE，保证击杀时正确记为钩镰破阵且零残留减伤
	target.set_meta("formation_broken", true)
	target.set_meta("wave_state", "broken")
	target._damage_reduction_sources.erase(LINK_SOURCE)
	target._refresh_damage_reduction()
	broken_count += 1
	b.show_story_art("broken_cavalry", target.position, 72, 1.5)
	if is_chain:
		b.mission.mark("lhm_break_%d" % broken_count, Localize.format_text("铁索相牵！连锁拽翻第%d骑连环马！", broken_count))
	else:
		b.mission.mark("lhm_break_%d" % broken_count, Localize.format_text("钩镰破阵！翻马解链第%d骑连环马！", broken_count))
	target.apply_stun(stun_dur)
	target.apply_slow(0.50, slow_dur)
	target.take_damage(target.max_hp * burst_ratio, breaker, true, true)

func _break_rider_link(b, rider: Unit, breaker: Unit) -> void:
	if not alive(rider) or rider not in riders or bool(rider.get_meta("formation_broken",false)): return
	b.mission.events["lhm_first_%d" % rider.entity_id]=true
	var primary_burst := 0.26 if drill_complete else 0.22
	var chain_burst := 0.15 if drill_complete else 0.12
	var origin: Vector2 = rider.position
	_apply_single_break(b, rider, breaker, primary_burst, 2.2, 4.5, false)

	# 一次性非递归连锁拽翻：最多波及附近 2 匹仍处于连环态的邻骑（永不递归连爆）
	var neighbors: Array = []
	for other in riders:
		if other == rider or not alive(other) or bool(other.get_meta("formation_broken", false)):
			continue
		var d := other.position.distance_to(origin)
		if d <= CHAIN_TUMBLE_RADIUS:
			neighbors.append({"unit": other, "dist": d})
	neighbors.sort_custom(func(a, c): return float(a.dist) < float(c.dist))
	var chain_n := mini(CHAIN_TUMBLE_MAX, neighbors.size())
	var pincer: bool=chain_n>0 and b.mission.has_event(Support.PREFIX+"pincer") and not b.mission.has_event(Support.SPENT)
	if pincer:
		b.mission.events[Support.SPENT]=true
		b.mission.events["lhm_flanks_closed"]=true
	for i in range(chain_n):
		var nb: Unit = neighbors[i].unit
		if alive(nb) and not bool(nb.get_meta("formation_broken", false)):
			b.mission.events["lhm_pair_%d_%d" % [rider.entity_id,nb.entity_id]]=true
			_apply_single_break(b, nb, breaker, chain_burst, 3.0 if pincer else 2.0, 4.0, true)
	if pincer:
		b.msg("两翼夹击，邻骑多停一秒，趁机合围！",4.5)
	elif chain_n > 0:
		b.msg(Localize.format_text("钩倒一马、连环俱翻！额外拽翻 %d 匹邻骑，趁眩晕集火收割！", chain_n), 4.5)

func _rider_tick(b) -> void:
	for u in riders:
		if not alive(u) or bool(u.get_meta("formation_broken", false)):
			continue
		var neighbors: int = riders.filter(func(other): return other != u and alive(other) and not bool(other.get_meta("formation_broken", false)) and other.position.distance_to(u.position) < LINK_NEIGHBOR_RADIUS).size()
		var dr := LINK_DR_GROUP if neighbors > 0 else LINK_DR_SOLO
		u.apply_damage_reduction(dr, 1.25, LINK_SOURCE)
		var cond := hook_conditions(b, u)
		if cond.ready:
			_break_rider_link(b, u, cond.breaker)
	if broken_count >= 12 and not b.mission.has_event("lhm_all_hook_broken"):
		b.mission.mark("lhm_all_hook_broken", "十二骑连环马均已由钩镰枪破链翻马！")

func _send_vanguard(b) -> void:
	if vanguard_sent:
		return
	vanguard_sent = true
	var dest: Vector2 = hall.position if alive(hall) else b.map.cell_to_world(CAMP)
	var mid: Vector2 = b.map.cell_to_world(Vector2i(26, 29))
	if alive(han):
		han.set_stance(Unit.STANCE_AGGRO)
		han.order_amove(mid)
		han.order_amove(dest, true)
	for vu in vanguard:
		if alive(vu):
			vu.set_stance(Unit.STANCE_AGGRO)
			vu.order_amove(mid)
			vu.order_amove(dest, true)
	b.lit_cells[Vector2i(36, 29)] = 20.0
	b.msg("百胜将韩滔率前锋精骑沿中路杀来！迎击击溃即可生擒韩滔！", 7.0)

func _send_wave(b, lane: int, camp_fell := false) -> void:
	waves[lane].sent = true
	for u in riders:
		if alive(u) and int(u.get_meta("wave_group")) == lane:
			if not bool(u.get_meta("formation_broken", false)):
				u.set_meta("wave_state", "charging")
			u.order_amove(b.map.cell_to_world(LANES[lane]))
			u.order_amove(hall.position, true)
	if camp_fell:
		b.mission.mark(CAMP_FALL_WAVE_EVENTS[lane], CAMP_FALL_CHARGE[lane])
	else:
		b.msg(LANE_CHARGE[lane], 7.0)

func _lane_has_riders(lane: int) -> bool:
	return riders.any(func(u): return alive(u) and int(u.get_meta("wave_group", -1)) == lane)

func _player_pushed_east(b) -> bool:
	for u in b.units:
		if alive(u) and u.faction == Unit.FACTION_LIANG and not u.is_building and not u.is_worker:
			if b.map.world_to_cell(u.position).x >= 34:
				return true
	return false

func activate_mission_button(b, button_id: String) -> void:
	if button_id in [HOOK_TEAM_BUTTON, HOOK_FORMATION_BUTTON]:
		var formation_button := button_id == HOOK_FORMATION_BUTTON
		var toggled_off := formation_button and _hook_line_mouse_button == MOUSE_BUTTON_LEFT
		cancel_hook_line()
		if toggled_off:
			return
		var team := _available_hook_line_team(b)
		if team.size() >= 2:
			b.select_members(team, false)
			if formation_button:
				b.cancel_armed()
				_hook_line_mouse_button = MOUSE_BUTTON_LEFT
				b.msg(HOOK_FORMATION_HINT, 5.0)
		return
	if button_id != "lhm_locate_remaining" or not manor_fallen or not alive(hall):
		return
	var closest: Unit
	var best_distance := INF
	for rider in riders:
		if not alive(rider):
			continue
		var distance: float = rider.position.distance_squared_to(hall.position)
		if distance < best_distance:
			closest = rider
			best_distance = distance
	if closest == null:
		b.mission.set_feedback("余骑已全部击溃。")
		return
	b.center_camera_cell(b.map.world_to_cell(closest.position))
	b.mission.set_feedback("已定位北路余骑，请派钩镰手与主力迎击。" if int(closest.get_meta("wave_group")) == 0
		else "已定位南路余骑，请派钩镰手与主力迎击。")

func _support_tick(b, delta: float) -> void:
	if not alive(enemy_base):
		return
	escort_t -= delta
	if escort_t > 0.0:
		return
	escort_t = 26.0
	escorts = escorts.filter(func(u): return alive(u))
	if escorts.size() >= 10:
		return
	for lane in range(2):
		if escorts.size() >= 10:
			break
		if not alive(posts[lane]):
			continue
		var key: String = "guan_gong" if ai_trained % 3 == 2 else "guan_dao"
		var cost: Dictionary = b._defs.liang_gong if key == "guan_gong" else b._defs.liang_dao
		if not b.faction_spend(1, int(cost.cost_gold), int(cost.cost_wood)):
			continue
		var u: Unit = _guard(b, key, (NORTH_POST if lane == 0 else SOUTH_POST) + Vector2i(-3, 0))
		if u == null:
			b.add_resources(int(cost.cost_gold), int(cost.cost_wood), 1)
			return
		u.set_meta("source_lane", lane)
		escorts.append(u)
		ai_trained += 1
		ai_spent_gold += int(cost.cost_gold)
		ai_spent_wood += int(cost.cost_wood)

func _escort_plan(b, lane: int) -> Dictionary:
	if lane not in [0, 1]:
		return {}
	var cavalry: Array = riders.filter(func(u): return alive(u) and int(u.get_meta("wave_group", -1)) == lane)
	if cavalry.is_empty():
		var home: Vector2i = ENEMY_CAMP + Vector2i(-4, -4 if lane == 0 else 4)
		if not alive(enemy_base):
			home = (NORTH_POST if lane == 0 else SOUTH_POST) if alive(posts[lane]) else LANES[lane]
		return {"phase": "retreat", "goal": b.map.cell_to_world(home)}
	if not waves[lane].sent:
		return {"phase": "muster", "goal": b.map.cell_to_world(RIDER_POSTS[lane] + Vector2i(2, 3 if lane == 0 else -3))}
	var center := Vector2.ZERO
	for rider in cavalry:
		center += rider.position
	return {"phase": "follow", "goal": center / float(cavalry.size()) + Vector2(96, 0)}

func _escort_orders(b) -> void:
	for lane in range(2):
		var plan := _escort_plan(b, lane)
		var goal: Vector2 = plan.goal
		for u in escorts:
			if not alive(u) or int(u.get_meta("source_lane", -1)) != lane or u.garrisoned or u.is_captive:
				continue
			if u._taunt_t > 0:
				continue
			var retreat: bool = plan.phase == "retreat"
			var sight: float = float(u.setup_def.get("sight", 8)) * GameMap.CELL
			if (not retreat or u.position.distance_to(goal) <= 160) and alive(u._target) and u._target.faction != u.faction \
					and u.position.distance_to(u._target.position) <= sight and b.target_visible_to(u, u._target):
				continue
			if u.position.distance_to(goal) <= 80:
				if u._state != Unit.ST_IDLE or u._target != null:
					u.order_stop()
				u._amove_dest = Vector2.ZERO
				u._idle_push_t = 0.0
				if u.stance != Unit.STANCE_DEFEND:
					u.set_stance(Unit.STANCE_DEFEND)
				continue
			if retreat:
				if u._state != Unit.ST_MOVE or u._home.distance_to(goal) > 96:
					u.order_move(goal)
			elif u._state != Unit.ST_AMOVE or u._amove_dest.distance_to(goal) > 96:
				u.order_amove(goal)

func _reserve_transfer(b) -> void:
	if not b.mission.has_event(Support.PREFIX+"reserve_hooks") or b.mission.has_event(Support.SPENT): return
	var moving: Array[Unit]=[]
	for u in b.units:
		if not alive(u) or u.key!="gou_lian" or u.faction!=0 or not b.mission.has_event("lhm_reserve_%d" % u.entity_id): continue
		if not u.manual_order_active or u._path_i>=u._path.size(): continue
		var finish: Vector2i=b.map.world_to_cell(u._path[-1])
		var start: Vector2i=b.map.world_to_cell(u.position)
		if start.y>=26 and finish.y<=24 or start.y<=35 and finish.y>=37:
			moving.append(u)
	if moving.is_empty(): return
	for u in moving: u.apply_move_boost(1.28,8.0)
	b.mission.mark(Support.SPENT,"预备钩镰手已加速换防。")


func process(b, delta: float) -> void:
	if victory or not alive(hall) or not alive(song):
		return
	elapsed += delta
	_support_tick(b, delta)
	if not b._gameplay_rng_issue.is_empty():
		return
	strategy_t -= delta
	if strategy_t > 0.0:
		return
	strategy_t = 0.25
	_reserve_transfer(b)
	_drill_tick(b)
	_rider_tick(b)

	# 40秒韩滔前锋试探
	if not vanguard_sent and (alive(han) or vanguard.any(alive)):
		if elapsed >= VANGUARD_WARN_TIME and not vanguard_warned:
			vanguard_warned = true
			b.lit_cells[Vector2i(42, 29)] = 18.0
			b.msg("中路急报：百胜将韩滔正集结前锋精骑，15秒后沿中路试探进攻！", 6.0)
		if elapsed >= VANGUARD_TIME:
			_send_vanguard(b)

	# 若北路已清且我军向东压进（或已拆南辎重营），提前触发南路连环马，告别坐等
	if waves[0].sent and not _lane_has_riders(0) and not waves[1].sent and _lane_has_riders(1):
		if (_player_pushed_east(b) or not alive(posts[1])) and float(waves[1].time) > elapsed + 12.0:
			waves[1].time = elapsed + 12.0
			waves[1].warned = false

	for lane in range(2):
		if waves[lane].sent or not _lane_has_riders(lane):
			continue
		if manor_fallen:
			_send_wave(b, lane, true)
			continue
		if elapsed >= float(waves[lane].time) - WAVE_WARN_LEAD and not waves[lane].warned:
			waves[lane].warned = true
			b.lit_cells[RIDER_POSTS[lane]] = 25.0
			b.msg(_arrival_warning(lane), 6.0)
		if elapsed >= float(waves[lane].time):
			_send_wave(b, lane)

	_escort_orders(b)
	_update_briefing(b)
	if manor_fallen:
		for u in riders:
			if alive(u):
				b.lit_cells[b.map.world_to_cell(u.position)] = 2.0
	if manor_fallen and lhm_killed >= 12:
		victory = true
		if alive(hu):
			hu.resolve_story("retreated")
		b.mission.mark("lhm_victory", "十二骑连环马与呼延灼官军大营均已攻破！")
		if b.mission.has_event("lhm_all_hook_broken") and not b.mission.has_event("lhm_direct_break"):
			b.win("钩镰破阵，连环俱翻！十二骑连环马全军覆没，官军大营已破，呼延灼单骑败走青州！")
		else:
			b.win("十二骑已败，官军大营告破，呼延灼单骑败走青州。")

func _update_briefing(b) -> void:
	var briefing: Dictionary = PREPARE_BRIEFING
	if manor_fallen:
		briefing = FINISH_BRIEFING
	elif lhm_killed >= 12:
		briefing = CAPTURED_COUNTER_BRIEFING if b.mission.has_event("lhm_han_captured") else COUNTER_BRIEFING
	elif not waves[1].sent and not _lane_has_riders(0):
		briefing = SOUTH_BRIEFING
	elif waves[0].sent or waves[1].sent:
		briefing = DEFEND_BRIEFING
	var objective: String = briefing.objective
	_update_hook_team_button(b)
	if briefing == FINISH_BRIEFING and CAMP_FALL_WAVE_EVENTS.any(b.mission.has_event):
		objective = "待命连环马因大营被毁已向中军突袭！守住中军与宋江，钩破并歼灭余骑即刻大胜。"
	if phase_title != briefing.title:
		phase_title = briefing.title
		b.mission.set_title(phase_title)
	if b.mission.objective != objective:
		b.mission.set_objective(objective)

func on_unit_died(b, u) -> void:
	if u == hall or u == song:
		b.lose(Localize.format_text("%s失守。重开后可先多练1人口钩镰手迎骑，再合刀弓反攻。", u.display_name))
	elif u in riders:
		lhm_killed += 1
		if not bool(u.get_meta("formation_broken", false)):
			b.mission.mark("lhm_direct_break", "部分甲马由正面强杀击溃，未先由钩镰枪破链")
	elif u == enemy_base:
		manor_fallen = true
		b.mission.mark("lhm_manor_fallen", "官军大营已破，护军停止补充！")
		if riders.any(alive):
			b.mission.add_level_button("lhm_locate_remaining", "查看 · 余骑", "移镜头到离中军最近的剩余连环马。")
	elif u == peng:
		b.mission.mark("lhm_peng_defeated", "天目将彭玘已退，大营外围防线洞开！")
		b.msg("彭玘已败退，直捣呼延灼官军大营！", 5.0)
	elif u == xu:
		b.msg("徐宁负伤退阵，可在中军重新招募。钩镰手仍能破阵。", 6.0)
	elif u in posts:
		var lane: int = posts.find(u)
		b.add_resources(PLUNDER_GOLD, PLUNDER_WOOD, 0)
		b.mission.mark("lhm_supply_%d" % lane, LANE_SUPPLY_PLUNDER[lane])
		if b.mission.has_event(Support.PREFIX+"flank_supply") and not b.mission.has_event(Support.SPENT):
			b.add_resources(35,20,0)
			b.mission.mark(Support.SPENT,"先断辎重，首座辎重营多缴获35金、20木。")

func on_unit_trained(_b, u, _building) -> void:
	if u.faction==0 and u.key=="xu_ning": xu=u


func on_unit_resolved(b, u, outcome: String) -> void:
	if u == han and outcome == "captured":
		b.mission.mark("lhm_han_captured", "百胜将韩滔被生擒！")
		b.msg("韩滔已被生擒！乘胜击破连环马与官军大营！", 5.0)
	elif u == hu and outcome == "retreated":
		b.mission.mark("lhm_hu_fled", "呼延灼骑踢雪乌骓败走青州！")
	elif u == dummy:
		var team := _hook_team(b, u)
		var has_pair := drill_coordinated or (alive(xu) and xu.position.distance_to(u.position) <= 128.0 and team.any(func(h): return h.key == "gou_lian"))
		if has_pair:
			drill_complete = true
			b.mission.mark("lhm_drill_complete", "教场演练完成！全军钩镰破阵强化生效（平地单人可破、翻马伤害提升）！")
			var action: Dictionary = b.mission.actions.lhm_drill_reset
			action.done = true
			action.button.disabled = true
			action.actor_button.disabled = true
			action.marker.hide()
			b.msg("教场演练大成！全军钩镰手现于平地亦可单人破链，且翻马破阵伤害提升！", 7.0)
		else:
			b.msg("需由徐宁与至少一名钩镰手合击制服演练骑；可随时重摆演练。", 6.0)

func _remaining_by_lane() -> Array[int]:
	var remaining: Array[int] = [0, 0]
	for rider in riders:
		if not alive(rider):
			continue
		var lane := int(rider.get_meta("wave_group", -1))
		if lane >= 0 and lane < remaining.size():
			remaining[lane] += 1
	return remaining

func campaign_debrief(mission) -> Array[Dictionary]:
	var remaining := _remaining_by_lane()
	var rows: Array[Dictionary] = []
	if mission.has_event(Support.PREFIX+"flank_supply") and mission.has_event(Support.SPENT):
		rows.append({"source":"先断辎重，首座辎重营多缴获35金、20木。"})
	if mission.has_event("lhm_hu_fled"): rows.append({"source":"呼延灼骑踢雪乌骓败走青州！"})
	for lane in range(waves.size()):
		var dir_name := "北路" if lane == 0 else "南路"
		var supply_cut: bool = mission.has_event("lhm_supply_%d" % lane)
		var source := "%s · 余 %d 骑 · %s · 辎重营仍在"
		var args: Array = [dir_name, remaining[lane], "已出击" if waves[lane].sent else "未出击"]
		if mission.has_event(CAMP_FALL_WAVE_EVENTS[lane]):
			source = "%s · 余 %d 骑 · 破营后出击 · 辎重已缴获" if supply_cut else "%s · 余 %d 骑 · 破营后出击 · 辎重仍在"
			args.resize(2)
		elif supply_cut:
			source = "%s · 余 %d 骑 · %s · 辎重已缴获(+140金/+80木)"
		rows.append({"source": source, "args": args})
	rows.append({"source": "钩镰破链 %d/12 · %s", "args": [broken_count, "韩滔已生擒" if mission.has_event("lhm_han_captured") else "未擒获韩滔"]})
	return rows

func top_status(_b) -> String:
	var remaining := _remaining_by_lane()
	var wave_text: Array[String] = []
	if not vanguard_sent and (alive(han) or vanguard.any(alive)):
		wave_text.append(Localize.format_text("先锋 %d秒", maxi(0, ceili(VANGUARD_TIME - elapsed))))
	for lane in range(2):
		var direction := Localize.text("北" if lane == 0 else "南")
		var status := Localize.format_text("余%d骑", remaining[lane]) if manor_fallen or waves[lane].sent or remaining[lane] == 0 \
			else Localize.format_text("%d秒", maxi(0, ceili(float(waves[lane].time) - elapsed)))
		wave_text.append(direction + " " + status)
	return Localize.format_text("%s\n击溃%d/12 · 破链%d · 辎重%d/2", [" / ".join(wave_text), lhm_killed, broken_count, posts.filter(func(u): return alive(u)).size()])
