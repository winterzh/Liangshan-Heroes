extends LevelBase
## 第 7 幕《智取大名府》（C3-7 重塑版）：双线时间协同（城外稳守控场 + 城内元宵潜入举火）。
## 结合 ChatGPT Batch 2 评审：城外默认稳守给足城内15-25秒微操窗，西外营仅在45s/100s发动两波有限袭扰；
## 城内增设3组元宵灯巡（96px侦测+1.6s疑心宽限+蔡福家3s重整乔装）；翠云楼举火永久瘫痪南门设防+城内箭楼60s停火+30s调走巡防与预备队；
## 开枷后9秒预警大刀闻达率骑步沿主街截杀，卢俊义与石秀自动跟随护卫冲出南门即刻凯旋。
const T := GameMap.T
const Support := preload("res://chronicle/core/campaign_support.gd")
const SWAP := "daming_switch_group"
const SCOUT_GRACE := "daming_shortcut_active"
const CAMP := Vector2i(31, 57)
const SOUTH_GATE := Vector2i(30, 39)
const GATE_APPROACH := Vector2i(30, 43)
const GATE_GUARD_RADIUS := 150.0
const WICKET := Vector2i(33, 39)
const SAFEHOUSE := Vector2i(24, 28)
const SAFEHOUSE_RADIUS := 88.0
const COVER_RECOVERY := 3.0
const PATROL_DETECT_RADIUS := 96.0
const SUSPICION_LIMIT := 1.6
const FIRE_TOWER_SILENCE := 60.0
const FIRE_DIVERT_DURATION := 30.0
const WEST_RAID_TIMES := [45.0, 100.0]
const SEND_SCOUT_FIRE := "daming_send_scout_fire"
const SEND_UNLOCK := "daming_send_rescuer"
const SELECT_INSIDERS := "daming_select_insiders"
const PRISON_DOOR := Vector2i(19, 20)
const PRISON_CHECK := Vector2i(19, 24)
const PRISON_INSIDE := Vector2i(18, 18)
const JAIL_ACTION := Vector2i(19, 15)
const JAIL_GUARD_RADIUS := 120.0
const FIRE_CELL := Vector2i(35, 16)
const TOWER_CELL := Vector2i(37, 15)
const OUTPOST := Vector2i(13, 46)
const CITY_POST := Vector2i(37, 27)
const ENEMY_HQ := Vector2i(44, 8)
const EXIT_CELL := Vector2i(30, 49)
const EXIT_RADIUS := 155.0
const EXIT_MIN_ROW := 45
const SPY_KEYS := ["shi_qian", "chai_jin", "yue_he"]
const PATROL_ROUTES := [
	[Vector2i(30, 32), Vector2i(30, 25)],
	[Vector2i(32, 23), Vector2i(39, 24)],
	[Vector2i(25, 18), Vector2i(35, 18)],
]
const SPY_EXPOSED_NOTICE := {
	"shi_qian": "时迁被元宵巡兵识破！甩开追兵后退回蔡福家停留3秒即可重整乔装（已完成阶段不会重置）。",
	"chai_jin": "柴进被元宵巡兵识破！甩开追兵后退回蔡福家停留3秒即可重整乔装（已完成阶段不会重置）。",
	"yue_he": "乐和被元宵巡兵识破！甩开追兵后退回蔡福家停留3秒即可重整乔装（已完成阶段不会重置）。",
}
const SPY_RESTORED_NOTICE := {
	"shi_qian": "时迁已在蔡福家重新换好灯夫装束。",
	"chai_jin": "柴进已在蔡福家重新换好公人装束。",
	"yue_he": "乐和已在蔡福家重新换好公人装束。",
}
const SUPPLY_LOST_NOTICE := [
	"城西外营已毁！西路袭扰彻底断绝，西侧富金矿任由开采！",
	"城内巡防营已毁！城内官军停止补援。",
]
const FIELD_KEYS := ["wu_yong", "lu_zhishen", "wu_song", "hua_rong", "liang_dao", "liang_qiang", "liang_gong", "liang_ma"]
const RESCUERS := ["chai_jin", "yue_he", "shi_qian", "wu_yong", "lu_zhishen", "wu_song", "hua_rong", "liang_dao", "liang_qiang", "liang_gong", "liang_ma"]

var hall: SagaUnit
var strategist: SagaUnit
var scout: SagaUnit
var chai: SagaUnit
var yue: SagaUnit
var gate: SagaUnit
var lu: SagaUnit
var shi: SagaUnit
var enemy_hq: SagaUnit
var wen_da: SagaUnit
var posts: Array[SagaUnit] = []
var towers: Array[SagaUnit] = []
var spies: Array[SagaUnit] = []
var workers: Array[SagaUnit] = []
var enemy_workers: Array[SagaUnit] = []
var reserve: Array[SagaUnit] = []
var pursuit: Array[SagaUnit] = []
var escorts: Array[SagaUnit] = []
var patrols: Array[SagaUnit] = []
var gate_open := false
var prison_open := false
var rescued := false
var signaled := false
var signal_left := 0.0
var tower_silence_left := 0.0
var reserve_returned := false
var elapsed := 0.0
var strategy_t := 0.0
var train_t := 90.0
var ai_trained := 0
var ai_spent_gold := 0
var ai_spent_wood := 0
var west_raids_sent := 0
var west_raid_t := 45.0
var pursuit_warned := false
var pursuit_sent := false
var pursuit_t := 9.0
var victory := false
var phase_title := ""

func id() -> String: return "level8"
func title() -> String: return "智取大名府"
func subtitle() -> String: return "双线协同·翠云举火·决战闻达"
func economy_enabled() -> bool: return true
func start_gold() -> int: return 320
func start_wood() -> int: return 220
func base_pop_cap() -> int: return 24
func start_age() -> int: return 3
func hero_start_rank() -> int: return 1
func hero_cap() -> int: return 7
func fog_enabled() -> bool: return true
func auto_start_after_intro() -> bool: return true
func compact_mission_panel() -> bool: return true
func map_w() -> int: return 60
func map_h() -> int: return 66
func map_theme() -> String: return "town"
func map_base() -> int: return T.GRASS
func camera_start_cell() -> Vector2i: return CAMP
func story_contract_version() -> int: return 2

func allows_checkpoint_save(b) -> bool:
	if victory or b == null or b.phase != b.Phase.FIGHT:
		return false
	return alive(hall) and (alive(lu) or b.mission.has_event("daming_lu_safe")) and (alive(shi) or b.mission.has_event("daming_shi_safe"))

func campaign_core_goal() -> String:
	return "守住梁山前营，打开南门与大牢救出卢俊义、石秀，并护送二人撤出南门接应地即可凯旋。"

func campaign_story_goals() -> Array:
	return [
		{"id": "daming_infiltration", "label": "柴进、乐和乔装入牢，时迁按分工举火", "required_events": ["daming_prison_admitted", "daming_inner_ready", "daming_fire_lit"], "forbidden_events": ["daming_gate_breached", "daming_prison_breached"]},
		{"id": "daming_signal", "label": "翠云火号瘫痪城防，里应外合夺门", "required_events": ["daming_fire_lit", "daming_gate_opened"], "forbidden_events": ["daming_gate_breached"]},
		{"id": "daming_response", "label": "鲁智深或武松夺门，牢中内应开枷", "required_events": ["daming_response_arrived", "daming_inner_unlock"], "forbidden_events": ["daming_early_unlock", "daming_prison_breached"]},
	]

func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "wu_yong",
		"partner_key": "lu_zhishen",
		"role_tag": "双线协同 · 元宵潜入 · 举火破防",
		"core_goal": campaign_core_goal(),
		"threat": "城外西营将于45秒、100秒发动两波有限袭扰，可拔西营夺富矿；城内3组元宵巡兵96像素盘查（1.6秒疑心宽限，暴露可回蔡福家重整）；翠云楼举火永久瘫痪南门设防、沉默箭楼60秒并调开巡防30秒！解枷9秒后大刀闻达将沿主街截杀退路！",
		"fail_condition": "梁山前营被毁，或卢俊义、石秀任一人遇害。",
		"skills": ["wu_yong_q", "wu_yong_w", "wu_yong_e", "wu_yong_r"],
	}

func deploy_hint() -> String:
	return "城外鲁智深、武松已列稳守阵线，放心切换城内微操！避开3组元宵灯巡让柴进乐和入牢、时迁举火（永久破南门设防+沉默箭楼60秒）；解枷后警惕9秒预警的闻达截杀，卢俊义石秀会自动跟随护卫冲出南门！"

func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "元宵灯夜，大名府三路灯巡穿梭街巷。吴用、鲁智深、武松扎营城外稳守待机，时迁潜于翠云楼畔，柴进、乐和已换好公人旧衣伺机入牢。"},
		{"who": "吴用", "key": "wu_yong", "text": "城外已布稳守防线，西外营45秒后会来试探，拔除即可独占富金矿。城内避开灯巡，一旦时迁举火，南门设防便永久失效、箭楼熄火60秒，正是夺门劫牢良机！"},
		{"who": "时迁", "key": "shi_qian", "text": "柴进、乐和先入牢院就位，我便火烧翠云楼！即便中途露馅，甩开巡兵退回蔡福家3秒便可重整乔装，且大军亦可随时强攻接应。"},
	]

func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	for key in ["zhu_gate", "arrow_tower"]:
		defs[key]["fortification_damage_mult"] = 0.25
		defs[key]["fortification_faction"] = SagaUnit.FACTION_GUAN
	defs.hall.produces = ["lou_luo", "wu_yong", "lu_zhishen", "wu_song", "hua_rong"]
	for key in SPY_KEYS + ["lu_junyi", "shi_xiu"]:
		defs[key].hero_trainable = false
		defs[key].pop = 0
	# 校准本幕拦截大将闻达
	defs["wen_da"]["hp"] = 620
	defs["wen_da"]["atk"] = 26
	defs["wen_da"]["speed"] = 96

func paint_map(map: GameMap) -> void:
	load("res://chronicle/core/levels/level8_dongchangfu.gd").new().paint_map(map)
	map.fill_rect(3, 45, 54, 21, T.GRASS)
	map.paint_path([Vector2(CAMP), Vector2(EXIT_CELL), Vector2(GATE_APPROACH)], 2, T.ROAD)
	map.paint_path([Vector2(26, 55), Vector2(18, 51), Vector2(OUTPOST)], 1, T.ROAD)
	map.fill_ellipse(Vector2(7, 57), 5, 5, T.FOREST)
	map.fill_ellipse(Vector2(51, 59), 5, 5, T.FOREST)
	map.set_meta("campaign_city_sign_cell", Vector2i(26, 43))
	map.set_meta("campaign_city_wicket_sealed", true)

func decorate(map: GameMap) -> void:
	load("res://chronicle/core/levels/level8_dongchangfu.gd").new().decorate(map)
	map.decor.append_array([["banner", CAMP + Vector2i(-3, 1), 90.0], ["story_sign", SAFEHOUSE, 66.0, "蔡福家"], ["story_sign", EXIT_CELL, 64.0, "接应地"]])

func alive(u) -> bool:
	return is_instance_valid(u) and u.hp > 0 and u.story_outcome == ""

func _effective(u) -> bool:
	return alive(u) and not u.is_captive and not u.garrisoned and u._stun_t <= 0 and u._disarm_t <= 0

func _near(b, u, cell: Vector2i, radius: float) -> bool:
	return alive(u) and u.position.distance_to(b.map.cell_to_world(cell)) <= radius

func _guard(b, key: String, cell: Vector2i) -> SagaUnit:
	var u: SagaUnit = b.spawn_at(key, 1, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.set_stance(SagaUnit.STANCE_DEFEND)
	return u

func _resource(b, key: String, cell: Vector2i, amount: float) -> SagaUnit:
	var u: SagaUnit = b.spawn_at(key, 0, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.res_left = amount
	return u

func _cover(u) -> void:
	u.apply_invis(99999, 0)
	u.modulate.a = 0.85
	u.set_meta("daming_covered", true)
	u.set_meta("daming_suspicion", 0.0)
	u.set_meta("daming_recover", 0.0)
	u.display_name = u.setup_def.name + "·乔装"
	u.set_stance(SagaUnit.STANCE_PASSIVE)

func deploy(b) -> void:
	hall = b.spawn_at("hall", 0, CAMP)
	if hall == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	hall.display_name = "梁山前营"
	var bar: SagaUnit = b.spawn_at("barracks", 0, Vector2i(24, 58))
	if bar == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	strategist = b.spawn_at("wu_yong", 0, Vector2i(29, 54))
	if strategist == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	strategist.set_stance(SagaUnit.STANCE_DEFEND)
	var plan := Support.selected(b.mission)
	var lz: SagaUnit = b.spawn_at("lu_zhishen", 0, Vector2i(28, 49) if plan=="lu_escort" else Vector2i(28, 52))
	if lz == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	lz.set_stance(SagaUnit.STANCE_DEFEND)
	var wu_start := Vector2i(32,52)
	if plan=="wu_advance": wu_start=Vector2i(31,48)
	if plan=="wu_intercept": wu_start=Vector2i(35,48)
	var ws: SagaUnit = b.spawn_at("wu_song", 0, wu_start)
	if ws == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	ws.set_stance(SagaUnit.STANCE_DEFEND)
	if wu_start!=Vector2i(32,52): ws.order_hold_position()
	if plan=="lu_escort": lz.order_hold_position()
	# 开局 6 兵稳守前营北沿，给足 15-25 秒安心微操城内双线窗口
	var open_troops := ["liang_dao", "liang_dao", "liang_qiang", "liang_qiang", "liang_gong", "liang_gong"]
	for i in range(open_troops.size()):
		var start := Vector2i(27 + i,51)
		if plan=="south_gate" and i<2: start=Vector2i(29+i*2,46)
		if plan=="wu_advance" and i in [2,3]: start=Vector2i(30+(i-2)*2,48)
		var tr: SagaUnit = b.spawn_at(open_troops[i], 0, start)
		if tr == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tr.set_stance(SagaUnit.STANCE_DEFEND)
		if start.y<51:
			tr.order_hold_position()
			if plan=="wu_advance": b.mission.events["daming_first_%d" % tr.entity_id]=true
	for i in range(6):
		var w: SagaUnit = b.spawn_at("lou_luo", 0, Vector2i(26 + i, 61))
		if w == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		workers.append(w)
	for c in [Vector2i(21, 63), Vector2i(37, 63)]:
		if _resource(b, "gold_mine", c, 2800) == null: return
	for c in [Vector2i(21, 54), Vector2i(20, 58), Vector2i(41, 58), Vector2i(39, 54)]:
		if _resource(b, "tree", c, 1600) == null: return
	if _resource(b, "gold_mine", Vector2i(8, 47), 4500) == null: return
	if _resource(b, "tree", Vector2i(8, 51), 2500) == null: return

	scout = b.spawn_at("shi_qian", 0, Vector2i(42, 27) if plan=="shi_scout" else Vector2i(46, 29))
	if scout == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	chai = b.spawn_at("chai_jin", 0, SAFEHOUSE + Vector2i(1, 0))
	if chai == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	yue = b.spawn_at("yue_he", 0, SAFEHOUSE + Vector2i(0, 1))
	if yue == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	scout.art_variant = "shi_qian_lantern"
	chai.art_variant = "chai_jin_officer"
	yue.art_variant = "yue_he_officer"
	spies = [scout, chai, yue]
	for u in spies:
		u.defeat_outcome="retreated"
		_cover(u)

	gate = b.spawn_at("zhu_gate", 1, SOUTH_GATE)
	if gate == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	gate.display_name = "大名府南门"
	gate.art_variant = "daming_south_gate"
	gate.set_meta("campaign_gate_wall_span", Vector2(-128, 0))
	gate.set_meta("campaign_gate_visual_height", 256.0)
	gate.set_meta("campaign_gate_source_left", Vector2(0.22, 0.822))
	gate.set_meta("campaign_gate_source_right", Vector2(0.943, 0.635))
	gate.set_meta("campaign_gate_closed_leaf", true)
	b.map.block_footprint(WICKET, 0, true)
	b.map.block_footprint(PRISON_DOOR, 0, true)

	lu = b.spawn_at("lu_junyi", 2, Vector2i(18, 16))
	if lu == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	shi = b.spawn_at("shi_xiu", 2, Vector2i(19, 16))
	if shi == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	for u in [lu, shi]:
		u.is_captive = true
		u.is_noncombat = true
		u.base_speed = 0
		u.atk = 0
		u.ability = ""
		u.ability_slots.clear()
		u.set_stance(SagaUnit.STANCE_PASSIVE)
		u.art_variant = "daming_bound_" + u.key

	for cell in [OUTPOST, CITY_POST]:
		var post: SagaUnit = b.spawn_at("barracks", 1, cell)
		if post == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		post.display_name = "城西外营" if cell == OUTPOST else "城内巡防营"
		posts.append(post)

	enemy_hq = b.spawn_at("hall", 1, ENEMY_HQ)
	if enemy_hq == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	enemy_hq.display_name = "留守大营"

	for i in range(2):
		var node := _resource(b, "gold_mine", Vector2i(47 + i * 3, 8), 2000)
		if node == null: return
		var worker: SagaUnit = b.spawn_at("lou_luo", 1, Vector2i(47 + i * 3, 11))
		if worker == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		worker.set_meta("daming_mine", node)
		enemy_workers.append(worker)

	for c in [Vector2i(26, 36), Vector2i(23, 19)]:
		var tower: SagaUnit = b.spawn_at("arrow_tower", 1, c)
		if tower == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tower.display_name = "南门箭楼" if c.y == 36 else "牢区箭楼"
		towers.append(tower)

	for c in [Vector2i(29, 42), Vector2i(31, 42), Vector2i(28, 34), Vector2i(31, 33), Vector2i(16, 23), Vector2i(22, 23), Vector2i(11, 44), Vector2i(15, 44)]:
		if _guard(b, "guan_dao", c) == null: return
	for c in [Vector2i(26, 33), Vector2i(24, 22), Vector2i(12, 43)]:
		if _guard(b, "guan_gong", c) == null: return

	# 城内 3 组元宵灯巡队（每组 2 刀盾兵，沿灯街巡逻，96px 盘查）
	for r_idx in range(PATROL_ROUTES.size()):
		var route: Array = PATROL_ROUTES[r_idx]
		for k in range(2):
			var p_u: SagaUnit = _guard(b, "guan_dao", route[0] + Vector2i(k, 0))
			if p_u == null: return
			p_u.display_name = "元宵灯巡"
			patrols.append(p_u)

	for i in range(6):
		var r_u: SagaUnit = _guard(b, "guan_dao" if i < 4 else "guan_gong", Vector2i(30 + i % 3, 26 + i / 3))
		if r_u == null: return
		reserve.append(r_u)

	# 截杀主将大刀闻达 + 6 名骑步追兵驻守北面留守大营
	wen_da = _guard(b, "wen_da", Vector2i(41, 10))
	if wen_da == null: return
	for i in range(6):
		var key: String = "guan_qi" if i < 2 else ("guan_dao" if i < 4 else "guan_gong")
		var pu: SagaUnit = _guard(b, key, Vector2i(40 + i % 3, 11 + i / 3))
		if pu == null: return
		pursuit.append(pu)

func on_start(b) -> void:
	b.faction_res[1] = {"gold": 180.0, "wood": 240.0}
	for i in range(workers.size()):
		var node = b.nearest_free_gold(workers[i].position, null, workers[i]) if i < 3 else null
		if node == null:
			node = b.nearest_resource(workers[i].position, "wood", workers[i])
		if node != null:
			workers[i].order_gather(node)
	for u in enemy_workers:
		u.order_gather(u.get_meta("daming_mine"))
	_start_city_patrols(b)
	phase_title = "双线筹备 · 稳守与元宵潜入"
	b.mission.begin("daming_rts", phase_title, "城外稳守可拔西营夺富矿；城内避开3组元宵灯巡，柴进乐和入牢后由时迁举火永久破除南门设防并沉默箭楼60秒！")
	b.mission.add_action("daming_admit", "柴进、乐和：牢前受验", PRISON_CHECK, ["chai_jin"], 1.5, 64)
	b.mission.add_actor_locator("daming_admit", "chai_jin")
	b.mission.add_action("daming_fire", "时迁：翠云楼举火", FIRE_CELL, ["shi_qian"], 2.0, 64)
	b.mission.add_actor_locator("daming_fire", "shi_qian")
	b.mission.add_map_locator("蔡福家 · 重整乔装", SAFEHOUSE)
	b.mission.add_map_locator("南门外 · 接应集结", GATE_APPROACH)
	_update_insiders_shortcut(b)
	_update_switch_button(b)
	b.lit_cells[OUTPOST] = 20.0
	b.lit_cells[EXIT_CELL] = 20.0
	b.msg("前营已列稳守阵线！西外营将在45秒与100秒各袭扰一次；城内避开元宵灯巡，举火即可永久瘫痪南门设防！", 9.0)

func _start_city_patrols(b) -> void:
	for idx in range(patrols.size()):
		var u: SagaUnit = patrols[idx]
		if not alive(u): continue
		var route: Array = PATROL_ROUTES[idx / 2]
		var turn: Vector2 = b.map.cell_to_world(route[1])
		# 翠云楼外两人同街迎面折返，同一直线会被彼此的碰撞体永久顶住。
		# 各取原折返点格内的一侧，保持两端格、巡速和盘查半径。
		if route[0].y == route[1].y:
			turn.y += -12.0 if idx % 2 == 0 else 12.0
		u.order_patrol(turn)

func _retry(b, action_id: String, text: String) -> void:
	if not b.mission.actions.has(action_id): return
	var a: Dictionary = b.mission.actions[action_id]
	a.done = false
	a.button.disabled = false
	if is_instance_valid(a.get("actor_button")): a.actor_button.disabled = false
	a.marker.show()
	b.mission.set_status(text)

func _hide_action(b, action_id: String) -> void:
	if not b.mission.actions.has(action_id): return
	var a: Dictionary = b.mission.actions[action_id]
	a.done = true
	a.marker.hide()
	a.button.hide()
	if is_instance_valid(a.get("actor_button")): a.actor_button.hide()

func _inside_prison(b, u) -> bool:
	if not _effective(u): return false
	var c: Vector2i = b.map.world_to_cell(u.position)
	return c.x > 15 and c.x < 21 and c.y > 13 and c.y < 20

func _gate_crew(b) -> Array:
	return b.units.filter(func(u): return _effective(u) and u.faction == 0 and not u.is_noncombat and u.key in FIELD_KEYS and _near(b, u, GATE_APPROACH, 180))

func coordination_state(b) -> Dictionary:
	var crew := _gate_crew(b)
	return {"inside": [chai, yue].filter(func(u): return _inside_prison(b, u)).size(),
		"crew": crew.size(), "leader": crew.any(func(u): return u.key in ["lu_zhishen", "wu_song"]),
		"agents_alive": [scout, chai, yue].all(func(u): return alive(u)),
		"safe": int(b.mission.has_event("daming_lu_safe")) + int(b.mission.has_event("daming_shi_safe"))}

func _gate_response_advice(b, state: Dictionary) -> String:
	if not state.leader:
		return "接应需鲁智深或武松亲自到南门外"
	if state.crew < 3:
		return "带至少两名战友到南门外集结"
	if _guarded(b, GATE_APPROACH, GATE_GUARD_RADIUS, true):
		return "接应人手已齐，清开南门前可见守军后即可夺门。"
	return "接应已齐！选鲁智深或武松夺门（或趁南门设防已破直接攻入）。"

func spy_cover_state(spy: SagaUnit) -> StringName:
	if signaled or gate_open or rescued or not _effective(spy) or not spies.has(spy) or spy.faction != 0:
		return &""
	if spy._invis_t <= 0.0:
		return &"recovering" if float(spy.get_meta("daming_recover", 0.0)) > 0.0 else &"exposed"
	return &"suspicious" if float(spy.get_meta("daming_suspicion", 0.0)) > 0.0 else &""


func retreat_spy_to_safehouse(b, spy: SagaUnit) -> bool:
	if b.phase != b.Phase.FIGHT or b.get_tree().paused or b._run_capture_input_closed() \
			or not b.gameplay_rng_fault().is_empty():
		return false
	if not spy_cover_state(spy) in [&"suspicious", &"exposed"]:
		return false
	var destination: Vector2 = b.map.cell_to_world(SAFEHOUSE)
	var path: PackedVector2Array = b.map.find_path(spy.position, destination, spy.faction, spy.movement_profile)
	if path.is_empty() or path[-1].distance_to(destination) > SAFEHOUSE_RADIUS:
		b.msg("暂时走不到旗标。请清开道路或手动改道。")
		return true
	b._stamp_manual([spy])
	spy.order_move(path[-1])
	Sfx.play("order")
	b.msg(Localize.format_text("已令%s退回蔡福家。", spy.setup_def.name))
	return true


func spy_cover_hint(b, spy: SagaUnit) -> String:
	if spy._invis_t > 0:
		if float(spy.get_meta("daming_suspicion", 0.0)) > 0.0:
			return Localize.text("灯巡生疑！速退开巡逻圈，切勿久留")
		return ""
	var recovering := float(spy.get_meta("daming_recover", 0.0))
	if recovering > 0.0:
		return Localize.format_text("蔡福家重整乔装 · 还需 %d 秒", ceili(COVER_RECOVERY - recovering))
	if _near(b, spy, SAFEHOUSE, SAFEHOUSE_RADIUS):
		return Localize.text("已到蔡福家 · 甩开附近巡兵即自动重整")
	return Localize.text("已暴露 · 甩开追兵退回蔡福家重整，或外军直接强攻")

func unit_tactical_hint(b, unit) -> String:
	if not alive(unit) or unit.faction != 0: return ""
	if unit in [lu, shi] and rescued:
		return Localize.text("脱枷伤员 · 待令会自动跟随就近护卫撤向南门（也可手控优先）")
	if unit not in spies and unit.key not in ["wu_yong", "lu_zhishen", "wu_song"]: return ""
	if not b.hud.touch_ui and not signaled and not gate_open and not rescued and unit in spies:
		var cover := spy_cover_hint(b, unit)
		if not cover.is_empty():
			return cover
	if gate_open:
		if prison_open and not rescued:
			if _guarded(b, JAIL_ACTION, JAIL_GUARD_RADIUS, true):
				return Localize.text("牢院已通，先清开枷锁旁守军再入牢救人。")
			return Localize.text("牢院已通！点「派人开枷」或让好汉入牢解救卢俊义、石秀。")
		return Localize.text("南门已开 · 护送卢俊义、石秀冲出南门，提防主街大刀闻达截杀！")
	var s := coordination_state(b)
	var heading := Localize.format_text("牢内%d/2 · 门外%d/3", [s.inside, s.crew])
	if signaled:
		return heading + "\n" + Localize.text(_gate_response_advice(b, s))
	var advice := "里外已就位，派时迁到翠云楼举火瘫痪南门与箭楼！"
	if not s.agents_alive: advice = "内应不齐，外军可直接强攻南门救人"
	elif not s.leader: advice = "接应需鲁智深或武松亲自到场"
	elif s.crew < 3: advice = "带至少两名战友到南门外"
	elif s.inside < 2: advice = "避开灯巡，让柴进、乐和进入牢内院"
	elif scout._invis_t <= 0: advice = "时迁退回蔡福家恢复乔装后即可举火"
	return heading + "\n" + Localize.text(advice)

func _briefing(b) -> Dictionary:
	var s := coordination_state(b)
	if rescued:
		var text := Localize.format_text("已撤出%d/2。", s.safe)
		text += "\n" + Localize.text("先打开南门，再护送二人撤到城外。" if not gate_open else "南门已通。让护卫带二人出城，也可直接下令撤离。")
		var pursuit_status := _pursuit_status()
		if not pursuit_status.is_empty():
			text += "\n" + pursuit_status
		return {"title": "突围 · 速破南门接应" if not gate_open else "突围 · 护二将冲出南门", "text": text}
	if gate_open:
		if prison_open:
			return {"title": "劫牢 · 入内开枷救二将", "text": "南门和牢院均已洞开！清开牢内守军后点「派人开枷」救出卢俊义、石秀，做好迎战闻达截杀准备。"}
		return {"title": "入城 · 清牢前救二将", "text": "南门已破！趁箭楼熄火或大军推进清开牢前守军，入牢开枷救人。"}
	if signaled:
		if tower_silence_left > 0.0:
			return {"title": "火起翠云 · 城门设防永久失效", "text": Localize.format_text("箭楼熄火剩%d秒！%s", [ceili(tower_silence_left), _gate_response_advice(b, s)])}
		return {"title": "南门设防已破 · 夺门入城", "text": Localize.format_text("南门设防已永久失效！%s", _gate_response_advice(b, s))}
	if not s.agents_alive:
		return {"title": "强攻 · 外军破门劫牢", "text": "内应受挫。外军可击破南门，清开牢前守军，救出卢俊义和石秀。"}
	if s.inside == 2:
		if scout._invis_t <= 0:
			return {"title": "潜入 · 时迁重整乔装", "text": "柴进、乐和已在牢内！时迁甩开灯巡退回蔡福家3秒即可恢复乔装再举火。"}
		return {"title": "待机 · 翠云楼举火破防", "text": "柴进、乐和已入牢院！随时派时迁在翠云楼举火——永久瘫痪南门设防、沉默箭楼60秒、调开巡兵30秒！"}
	if prison_open:
		return {"title": "入院 · 柴进乐和进牢就位", "text": "牢门已放行！带柴进、乐和走入内院，随后由时迁在翠云楼举火。"}
	if chai._invis_t <= 0 or yue._invis_t <= 0:
		return {"title": "潜入 · 蔡福家重整乔装", "text": "柴进或乐和已暴露！甩开灯巡回蔡福家停3秒即复装（不重置已完成进度）；外军也可随时强攻。"}
	return {"title": "双线筹备 · 稳守与元宵潜入", "text": "城外稳守可拔西营夺富矿；城内避开3组元宵灯巡，柴进乐和入牢后由时迁举火永久破除南门设防并沉默箭楼60秒！"}

func _fire_shortcut_available(b, action: Dictionary) -> bool:
	return not b.hud.touch_ui and not signaled and not gate_open and not rescued \
		and not action.is_empty() and not action.done and String(action.get("blocked_reason", "")).is_empty() \
		and _inside_prison(b, chai) and _inside_prison(b, yue) \
		and _effective(scout) and b.mission._valid_action_actor(scout, action) and scout._invis_t > 0.0

func _update_fire_shortcut(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_fire", {})
	var button: Button = b.mission.find_level_button(SEND_SCOUT_FIRE)
	if not _fire_shortcut_available(b, action):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(SEND_SCOUT_FIRE, "派时迁去举火",
			"派乔装时迁赴翠云楼举火：永久瘫痪南门设防、沉默城内箭楼60秒、调离巡防30秒！")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()

func _order_scout_fire(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_fire", {})
	if not b._gameplay_rng_issue.is_empty() or not _fire_shortcut_available(b, action):
		return
	if b.mission.active_action_id == "daming_fire" or ((scout.mission_order_active or scout.mission_order_arrival_t > 0.0) \
			and b.mission._nearest_clicked_action(scout.mission_order_target) == "daming_fire"):
		return
	var target: Vector2 = b.map.cell_to_world(action.cell)
	var path: PackedVector2Array = b.map.find_path(scout.position, target, scout.faction, scout.movement_profile)
	if path.is_empty() or path[-1].distance_to(target) > float(action.reach) \
			or not b.map._segment_open(path[-1], target, scout.movement_profile):
		b.mission.set_feedback("暂时走不到旗标。请清开道路或手动改道。")
		return
	var group := [scout]
	var move: Dictionary = b.mission.prepare_manual_move(group, target)
	if move.is_empty() or move.actor != scout:
		return
	b._stamp_manual(group)
	scout.order_move(move.target)
	b._stamp_mission_move(group, target)
	Sfx.play("order")

func _infiltration_pair(b) -> Array:
	var pair: Array = []
	for u in [chai, yue]:
		if _effective(u) and b.units.has(u) and u.faction == 0:
			pair.append(u)
	return pair

func _insiders_shortcut_available(b) -> bool:
	return b.phase == b.Phase.FIGHT and not b.hud.touch_ui and not rescued \
		and not (_inside_prison(b, chai) and _inside_prison(b, yue)) \
		and not _infiltration_pair(b).is_empty()

func _update_insiders_shortcut(b) -> void:
	var button: Button = b.mission.find_level_button(SELECT_INSIDERS)
	if not _insiders_shortcut_available(b):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		b.mission.add_level_button(SELECT_INSIDERS, "选中 · 柴进与乐和",
			"选中并定位柴进与乐和；避开灯巡同到牢前受验入内院。")

func _select_insiders(b) -> void:
	if not _insiders_shortcut_available(b): return
	var pair := _infiltration_pair(b)
	if pair.is_empty(): return
	var goal_cell: Vector2i = PRISON_INSIDE if prison_open else PRISON_CHECK
	var goal_pos: Vector2 = b.map.cell_to_world(goal_cell)
	pair.sort_custom(func(a, z): return a.position.distance_squared_to(goal_pos) > z.position.distance_squared_to(goal_pos))
	b.select_members(pair, false)
	b.center_camera_cell(b.map.world_to_cell(pair[0].position))

func _update_switch_button(b) -> void:
	# 先前存档的任务面板可能未登记这项桌面指令。
	if DesktopHost.supported and not b.hud.touch_ui and b.mission.find_level_button(SWAP)==null:
		b.mission.add_level_button(SWAP,"切换 · 内应与外军","在城内与城外兵组间切换，保留上次选择和现有命令。")

func _update_briefing(b) -> void:
	_update_switch_button(b)
	_update_fire_shortcut(b)
	_update_unlock_shortcut(b)
	_update_insiders_shortcut(b)
	if rescued and gate_open and not b.hud.touch_ui:
		_update_evacuation_button(b)
	var next := _briefing(b)
	if next.title != phase_title:
		phase_title = next.title
		b.mission.set_title(phase_title)
	if next.text != b.mission.objective:
		b.mission.set_objective(next.text)

func _guarded(b, cell: Vector2i, radius: float, visible_only := false) -> bool:
	var target: Vector2 = b.map.cell_to_world(cell)
	return b.units.any(func(u): return _effective(u) and u.faction == 1 and not u.is_resource and not u.is_building and _near(b, u, cell, radius) \
		and (not visible_only or (u._invis_t <= 0.0 and b.is_visible_world(u.position))) and b.map._segment_open(u.position, target))

func _unlock_shortcut_available(b, action: Dictionary) -> bool:
	return b.phase == b.Phase.FIGHT and not b.hud.touch_ui and gate_open and prison_open and not rescued \
		and not action.is_empty() and not action.done and String(action.get("blocked_reason", "")).is_empty()

func _update_unlock_shortcut(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_rescue", {})
	var button: Button = b.mission.find_level_button(SEND_UNLOCK)
	if not _unlock_shortcut_available(b, action):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(SEND_UNLOCK, "派人开枷",
			"派牢内待令内应或就近友军开枷救出卢俊义、石秀。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()

func _order_unlock(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_rescue", {})
	if not _unlock_shortcut_available(b, action) or not b._gameplay_rng_issue.is_empty(): return
	if b.mission.active_action_id == "daming_rescue":
		b.mission.set_feedback("已有友军正在开枷。")
		return
	if _guarded(b, JAIL_ACTION, JAIL_GUARD_RADIUS, true):
		b.mission.set_feedback("开枷处还有可见守军。先清开，再派人开枷。")
		return
	var target: Vector2 = b.map.cell_to_world(action.cell)
	if b.mission._nearest_clicked_action(target) != "daming_rescue": return
	var inner_team := _inside_prison(b, chai) and _inside_prison(b, yue)
	var waiting: Array[SagaUnit] = []
	for actor: SagaUnit in b.units:
		if not _effective(actor) or not b.mission._valid_action_actor(actor, action): continue
		if actor.mission_order_active or actor.mission_order_arrival_t > 0.0:
			if b.mission._nearest_clicked_action(actor.mission_order_target) == "daming_rescue":
				b.mission.set_feedback("已有友军前往开枷旗标。")
				return
			continue
		if inner_team and actor not in [chai, yue]: continue
		if actor == b.mission._actor or actor._state != SagaUnit.ST_IDLE or actor._hold_order_active \
				or actor._patrolling or actor._target != null or not actor._queue.is_empty() or actor._action_queue_busy():
			continue
		waiting.append(actor)
	waiting.sort_custom(func(a: SagaUnit, other: SagaUnit) -> bool:
		var left := a.position.distance_squared_to(target)
		var right := other.position.distance_squared_to(target)
		return a.entity_id < other.entity_id if left == right else left < right)
	for actor in waiting:
		var path: PackedVector2Array = b.map.find_path(actor.position, target, actor.faction, actor.movement_profile)
		if path.is_empty() or path[-1].distance_to(target) > float(action.reach) or not b.map._segment_open(path[-1], target, actor.movement_profile):
			continue
		var group := [actor]
		b._stamp_manual(group)
		actor.order_move(target)
		b._stamp_mission_move(group, target)
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%s前往开枷旗标。", Localize.text(actor.display_name)))
		return
	b.mission.set_feedback("当前没有可立即前往的待令友军，请手动指派。")

func _add_rescue(b) -> void:
	b.mission.add_action("daming_rescue", "牢内：开枷救出二人", JAIL_ACTION, RESCUERS, 2.0, 64)

func _open_prison(b, breached: bool) -> void:
	if prison_open: return
	prison_open = true
	b.map.block_footprint(PRISON_DOOR, 0, false)
	if breached: b.mission.mark("daming_prison_breached", "外军打通牢前，强开牢院；核心营救继续进行")
	else: b.mission.mark("daming_prison_admitted", "蔡福安排的公人身份受验通过，柴进与乐和已入牢就位")
	_hide_action(b, "daming_admit")
	_add_rescue(b)
	_update_briefing(b)

func _open_gate(b, breached: bool) -> void:
	if gate_open: return
	gate_open = true
	if alive(gate):
		b.unregister_building_footprint(gate)
		gate.resolve_story("retreated")
	if breached: b.mission.mark("daming_gate_breached", "梁山直接攻破南门，仍可入城劫牢救人")
	else: b.mission.mark("daming_response_arrived", "鲁智深或武松率众夺下南门，里应外合接通！")
	b.mission.mark("daming_gate_opened", "南门洞开，大军可长驱入城救人！")
	_hide_action(b, "daming_gate")
	_update_briefing(b)

func _shatter_south_gate_permanently() -> void:
	if not alive(gate):
		return
	gate.setup_def = gate.setup_def.duplicate(true)
	gate.setup_def["fortification_damage_mult"] = 1.0
	gate.max_hp = minf(gate.max_hp, 700.0)
	gate.hp = minf(gate.hp, 700.0)

func arrival_wait(b, key: String, actor) -> String:
	match key:
		"daming_admit":
			if not _effective(chai) or not _effective(yue) or chai._invis_t <= 0.0 or yue._invis_t <= 0.0:
				return "回蔡福家重整乔装"
			if not _near(b, yue, PRISON_CHECK, 128):
				return "等乐和到牢门"
		"daming_gate":
			var crew := _gate_crew(b)
			if actor not in crew or crew.size() < 3:
				return "等两名战友到齐"
			if _guarded(b, GATE_APPROACH, GATE_GUARD_RADIUS):
				return "先清退门前守军"
		"daming_rescue":
			if not prison_open or _guarded(b, JAIL_ACTION, JAIL_GUARD_RADIUS):
				return "先清开牢院"
	return ""


func on_mission_action(b, action_id: String, actor) -> void:
	match action_id:
		"daming_admit":
			if not _effective(chai) or not _effective(yue) or chai._invis_t <= 0 or yue._invis_t <= 0 or not _near(b, yue, PRISON_CHECK, 128):
				_retry(b, action_id, "柴进、乐和须同时保持乔装到牢前受验；暴露者可回蔡福家停3秒重整。")
				return
			_open_prison(b, false)
			b.mission.set_status("牢门放行！带柴进、乐和步入内院，随后由时迁到翠云楼举火。")
		"daming_fire":
			if not _inside_prison(b, chai) or not _inside_prison(b, yue) or scout._invis_t <= 0:
				_retry(b, action_id, "举火前须让柴进、乐和留在牢内院，且时迁保持乔装。")
				return
			signaled = true
			signal_left = FIRE_DIVERT_DURATION
			tower_silence_left = FIRE_TOWER_SILENCE
			_shatter_south_gate_permanently()
			b.mission.mark("daming_inner_ready", "柴进、乐和在牢内接应就位")
			b.mission.mark("daming_fire_lit", "时迁火烧翠云楼！南门设防永久失效、城内箭楼熄火60秒、灯巡与预备队调离30秒！")
			if b.map.sample_scenery != null:
				b.map.sample_scenery.set_story_object_state("cuiyun_tower", "signal")
			var fire_rally: Vector2 = b.map.cell_to_world(TOWER_CELL + Vector2i(1, 4))
			for u in reserve + patrols:
				if alive(u):
					u.order_move(fire_rally)
			for tw in towers:
				if alive(tw):
					tw.apply_disarm(2.0)
			# 主动举火即已完成灯夫的任务。与巡逻盘查失败区分，避免下一次
			# 逻辑步或恢复存档后又催时迁撤回蔡福家，打断南门接应提示。
			scout._break_invis()
			b.mission.events.erase(SCOUT_GRACE)
			scout.set_meta("daming_covered", false)
			scout.display_name = scout.setup_def.name
			_hide_action(b, "daming_fire")
			if not gate_open:
				b.mission.add_action("daming_gate", "鲁智深或武松：带军夺门", GATE_APPROACH, ["lu_zhishen", "wu_song"], 2.0, 64)
			_update_briefing(b)
			b.mission.set_status("")
			b.msg("翠云楼大火冲天！南门设防已永久失效、箭楼熄火60秒、灯巡与机动军北去救火30秒！速夺南门！", 9.0)
		"daming_gate":
			var crew := _gate_crew(b)
			if actor not in crew:
				_retry(b, action_id, "鲁智深或武松须亲自到南门外夺门。")
				return
			if crew.size() < 3:
				_retry(b, action_id, "鲁智深或武松须带至少两名有效战友到南门外。")
				return
			if _guarded(b, GATE_APPROACH, GATE_GUARD_RADIUS):
				_retry(b, action_id, "门前仍有守军抵抗，清开后再夺门。")
				return
			_open_gate(b, false)
		"daming_rescue":
			if not prison_open or _guarded(b, JAIL_ACTION, JAIL_GUARD_RADIUS):
				_retry(b, action_id, "牢院未通或开枷处仍有守军，先清开再开枷。")
				return
			if rescued: return
			rescued = true
			if not signaled:
				b.mission.mark("daming_early_unlock", "先开枷后举火，核心营救仍可继续")
			if actor in [chai, yue] and _inside_prison(b, chai) and _inside_prison(b, yue):
				b.mission.mark("daming_inner_unlock", "柴进、乐和在牢内开枷救出卢俊义与石秀！")
			for u in [lu, shi]:
				u.faction = 0
				u.is_captive = false
				u.is_hero = false
				u.base_speed = 68.0
				u.art_variant = "daming_rescued_" + u.key
				u.queue_redraw()
			if b.map.sample_scenery != null:
				b.map.sample_scenery.set_story_object_state("prison_gate", "open")
			b.mission.mark("daming_prisoners_freed", "卢俊义、石秀已脱枷！二人待令时会自动跟随就近护卫撤往南门！")
			_hide_action(b, "daming_rescue")
			b.mission.add_level_button("daming_select_wounded", "选中 · 卢俊义石秀", "选中待撤的卢俊义与石秀，方便手动调整路线。")
			b.mission.add_map_locator("城外接应地 · 冲出即胜", EXIT_CELL)
			# 解枷即触发 9 秒大刀闻达主街截杀预警（绝不刷在牢门口）
			if not pursuit_warned and (alive(wen_da) or pursuit.any(alive)):
				pursuit_warned = true
				pursuit_t = 9.0
				b.lit_cells[ENEMY_HQ] = 20.0
				b.msg("急报！大刀闻达率骑步留守精锐正在北门集结，9秒后沿主街南下截杀！速护卢俊义、石秀冲出南门！", 8.0)
			_update_briefing(b)

func _wounded_group(b) -> Array:
	if not rescued: return []
	return [lu, shi].filter(func(u): return alive(u) and b.units.has(u) and u.faction == 0 and not u.is_captive and not u.garrisoned)

func _update_evacuation_button(b) -> void:
	var available := not _wounded_group(b).is_empty()
	var button: Button = b.mission.find_level_button("daming_evac_wounded")
	if button == null and available:
		button = b.mission.add_level_button("daming_evac_wounded", "送伤员出城",
			"一键令待令的卢俊义、石秀前往南门外接应地。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()
	if button != null:
		button.disabled = not available

func _in_exit_zone(b, point: Vector2) -> bool:
	return point.distance_to(b.map.cell_to_world(EXIT_CELL)) <= EXIT_RADIUS \
		and b.map.world_to_cell(point).y >= EXIT_MIN_ROW

func _order_wounded_evacuation(b) -> void:
	if not rescued or not gate_open or not alive(hall) or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty(): return
	var wounded := _wounded_group(b).filter(func(u: SagaUnit) -> bool: return not _in_exit_zone(b, u.position))
	if wounded.is_empty(): return
	var exit_pos: Vector2 = b.map.cell_to_world(EXIT_CELL)
	var targets: Array = b._formation_targets(wounded, exit_pos)
	var ordered := 0
	for i in range(wounded.size()):
		var u: SagaUnit = wounded[i]
		var target: Vector2 = targets[i]
		if not _in_exit_zone(b, target): target = exit_pos
		var path: PackedVector2Array = b.map.find_path(u.position, target, u.faction, u.movement_profile)
		if path.is_empty() or not _in_exit_zone(b, path[-1]):
			path = b.map.find_path(u.position, exit_pos, u.faction, u.movement_profile)
		if path.is_empty() or not _in_exit_zone(b, path[-1]): continue
		b._stamp_manual([u])
		u.order_move(path[-1])
		ordered += 1
	if ordered > 0:
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%d名伤员直奔城外接应地。", ordered))
	else:
		b.mission.set_feedback("退路受阻，请先清开南门通道。")

func activate_mission_button(b, button_id: String) -> void:
	if b.phase != b.Phase.FIGHT: return
	if button_id == SWAP:
		_switch_group(b)
		return
	if button_id == SEND_SCOUT_FIRE:
		_order_scout_fire(b)
		return
	if button_id == SEND_UNLOCK:
		_order_unlock(b)
		return
	if button_id == SELECT_INSIDERS:
		_select_insiders(b)
		return
	if not rescued: return
	if button_id == "daming_evac_wounded":
		_order_wounded_evacuation(b)
		return
	if button_id != "daming_select_wounded": return
	var members := _wounded_group(b)
	if members.is_empty(): return
	var exit_pos: Vector2 = b.map.cell_to_world(EXIT_CELL)
	members.sort_custom(func(a, z): return a.position.distance_squared_to(exit_pos) > z.position.distance_squared_to(exit_pos))
	b.select_members(members, false)
	b.center_camera_cell(b.map.world_to_cell(members[0].position))

func _switch_group(b) -> void:
	# Explicit recall only. Never change player-created control groups, move
	# units, issue commands or follow the camera after the switch.
	var inner: bool=b.selection.any(func(u):return alive(u) and u in spies)
	var leaving := "group_in_" if inner else "group_out_"
	var seeking := "group_out_" if inner else "group_in_"
	var picked: Array=b.selection.filter(func(u):return alive(u) and u.faction==0 and not u.is_building and not u.garrisoned and ((u in spies)==inner))
	if not picked.is_empty():
		for event: String in b.mission.events.keys():
			if event.begins_with(leaving): b.mission.events.erase(event)
		for u in picked: b.mission.events[leaving+str(u.entity_id)]=true
	var eligible: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and not u.garrisoned and not u.is_building and ((u in spies)!=inner))
	var team: Array=eligible.filter(func(u):return b.mission.has_event(seeking+str(u.entity_id)))
	if team.is_empty():
		team=eligible.filter(func(u):return u.key in ["wu_song","lu_zhishen"] if inner else u in [chai,yue])
	if team.is_empty(): team=eligible.filter(func(u):return u.key in FIELD_KEYS or u in spies)
	if team.is_empty():
		b.mission.set_feedback("这组人马已无法行动。")
		return
	b.select_members(team,false)
	b.center_camera_cell(b.map.world_to_cell(team.front().position))


func _cover_tick(b, delta: float) -> void:
	for u in spies:
		if not alive(u): continue
		var close: bool = b.units.any(func(e): return _effective(e) and e.faction == 1 and not e.is_building and not e.is_worker and u.position.distance_to(e.position) < PATROL_DETECT_RADIUS and b.map._segment_open(u.position, e.position))
		if bool(u.get_meta("daming_covered")):
			var rate:=delta
			if u==scout and b.mission.has_event(Support.PREFIX+"shi_scout"):
				if close and not b.mission.has_event(Support.SPENT):
					b.mission.events[Support.SPENT]=true
					b.mission.events[SCOUT_GRACE]=true
					b.msg("时迁：上回兄弟们救我出祝家庄，今日我来探路！",4.0)
				if b.mission.has_event(SCOUT_GRACE):
					if not close: b.mission.events.erase(SCOUT_GRACE)
					else: rate*=0.55
			var suspicion: float = clampf(float(u.get_meta("daming_suspicion")) + (rate if close else -delta), 0.0, SUSPICION_LIMIT)
			u.set_meta("daming_suspicion", suspicion)
			if suspicion >= SUSPICION_LIMIT:
				u._break_invis()
			if u._invis_t <= 0:
				if u==scout: b.mission.events.erase(SCOUT_GRACE)
				u.set_meta("daming_covered", false)
				if signaled and u==scout:
					u.display_name = u.setup_def.name
				else:
					u.display_name = u.setup_def.name + "·暴露"
					if not signaled and not gate_open and not rescued:
						b.msg(SPY_EXPOSED_NOTICE[u.key], 5.5)
		elif _near(b, u, SAFEHOUSE, SAFEHOUSE_RADIUS) and not _guarded(b, SAFEHOUSE, 160.0):
			u.set_meta("daming_recover", clampf(float(u.get_meta("daming_recover")) + delta, 0.0, COVER_RECOVERY))
			if float(u.get_meta("daming_recover")) >= COVER_RECOVERY:
				_cover(u)
				b.msg(SPY_RESTORED_NOTICE[u.key], 4.0)
		else:
			u.set_meta("daming_recover", 0.0)

func _west_raid_tick(b) -> void:
	if west_raids_sent >= WEST_RAID_TIMES.size() or not alive(posts[0]):
		return
	if elapsed < WEST_RAID_TIMES[west_raids_sent]:
		return
	west_raids_sent += 1
	escorts = escorts.filter(func(u): return alive(u))
	var wave_keys := ["guan_dao", "guan_dao", "guan_gong", "guan_qi"]
	for i in range(wave_keys.size()):
		var u: SagaUnit = _guard(b, wave_keys[i], OUTPOST + Vector2i(2 + i % 2, 1 + i / 2))
		if u == null: return
		u.set_meta("source_lane", 0)
		u.order_amove(hall.position)
		escorts.append(u)
	b.lit_cells[OUTPOST] = 16.0
	b.msg(Localize.format_text("城西外营发动第%d波有限袭扰（共2波）！稳守前营并可顺势拔营夺取西侧富金矿！", west_raids_sent), 6.5)

func _support_tick(b, delta: float) -> void:
	if not alive(enemy_hq): return
	train_t -= delta
	if train_t > 0.0: return
	train_t = 44.0
	escorts = escorts.filter(func(u): return alive(u))
	if escorts.size() >= 10 or not alive(posts[1]) or tower_silence_left > 0.0:
		return
	var key: String = "guan_gong" if ai_trained % 3 == 2 else "guan_dao"
	var cost: Dictionary = b._defs.liang_gong if key == "guan_gong" else b._defs.liang_dao
	if not b.faction_spend(1, int(cost.cost_gold), int(cost.cost_wood)):
		return
	var u := _guard(b, key, CITY_POST + Vector2i(-3, 1))
	if u == null:
		b.add_resources(int(cost.cost_gold), int(cost.cost_wood), 1)
		return
	u.set_meta("source_lane", 1)
	u.order_amove(b.map.cell_to_world(PRISON_CHECK))
	escorts.append(u)
	ai_trained += 1
	ai_spent_gold += int(cost.cost_gold)
	ai_spent_wood += int(cost.cost_wood)

func _update_pursuit(b, delta := 0.25) -> void:
	if pursuit_sent or (not alive(wen_da) and not pursuit.any(alive)): return
	if not pursuit_warned:
		if [lu, shi].any(func(u): return alive(u) and b.map.world_to_cell(u.position).y >= 24):
			pursuit_warned = true
			pursuit_t = 9.0
			b.lit_cells[ENEMY_HQ] = 20.0
			b.msg("大刀闻达率骑步追兵集结中，9秒后沿主街截杀南门退路！", 7.0)
		return
	pursuit_t = maxf(0.0, pursuit_t - delta)
	if pursuit_t > 0.0: return
	pursuit_sent = true
	var main_mid: Vector2 = b.map.cell_to_world(Vector2i(30, 22))
	var south_choke: Vector2 = b.map.cell_to_world(Vector2i(30, 36))
	var exit_w: Vector2 = b.map.cell_to_world(EXIT_CELL)
	var strikers: Array = []
	if alive(wen_da): strikers.append(wen_da)
	for u in pursuit:
		if alive(u): strikers.append(u)
	for u in strikers:
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u.order_amove(main_mid)
		u.order_amove(south_choke, true)
		u.order_amove(exit_w, true)
	b.mission.mark("daming_pursuit", "大刀闻达率留守骑步沿主街南下截杀！")
	b.msg("大刀闻达杀出北街，正沿主街扑向南门！迎击拦截并护送卢俊义、石秀出城！", 7.0)

func _tick_rescued_autofollow(b) -> void:
	if not rescued: return
	var exit_w: Vector2 = b.map.cell_to_world(EXIT_CELL)
	for wounded in [lu, shi]:
		if not alive(wounded) or wounded._state != SagaUnit.ST_IDLE or wounded._hold_order_active or not wounded._queue.is_empty():
			continue
		if gate_open and wounded.position.distance_to(exit_w) <= 320.0:
			wounded.order_move(exit_w)
			continue
		var best_escort: SagaUnit = null
		var best_d := 240.0 * 240.0
		for ally in b.units:
			if not _effective(ally) or ally.faction != 0 or ally.is_building or ally.is_worker or ally.is_noncombat:
				continue
			if ally in [lu, shi]: continue
			var d2: float = ally.position.distance_squared_to(wounded.position)
			if d2 < best_d and d2 > 64.0 * 64.0:
				best_d = d2
				best_escort = ally
		if best_escort != null:
			wounded.order_move(best_escort.position)

func _deploy_relief(b) -> void:
	if b.mission.has_event(Support.SPENT): return
	if b.mission.has_event(Support.PREFIX+"wu_advance"):
		var leader=b.find_unit("wu_song")
		if not _effective(leader) or not leader.manual_order_active or leader._path_i>=leader._path.size(): return
		if b.map.world_to_cell(leader._path[-1]).y>45: return
		b.mission.events[Support.SPENT]=true
		for u in b.units:
			if _effective(u) and (u==leader or b.mission.has_event("daming_first_%d" % u.entity_id)):
				u.apply_move_boost(1.18,6.0)
		b.msg("武松：当日在快活林替施恩出头，今日我来打头阵！",4.5)
	elif rescued and b.mission.has_event(Support.PREFIX+"lu_escort"):
		var monk=b.find_unit("lu_zhishen")
		if not _effective(monk): return
		var party: Array=[lu,shi].filter(func(w):return alive(w) and w.position.distance_to(monk.position)<=212.0)
		if party.is_empty(): return
		var engaged: bool=party.any(func(w):return w._combat_cool>0.0) or b.units.any(func(e):return _effective(e) and e.faction==1 and not e.is_building and e.position.distance_to(monk.position)<154.0)
		if not engaged: return
		for u in party: u.apply_damage_reduction(0.30,6.0)
		b.mission.events[Support.SPENT]=true
		b.msg("鲁智深：当年洒家护林教头出林，今日也要护你们出城！",5.0)
	elif pursuit_sent and b.mission.has_event(Support.PREFIX+"wu_intercept"):
		var wu=b.find_unit("wu_song")
		if not _effective(wu) or wu._combat_cool<=0.0: return
		var targets: Array=([wen_da]+pursuit).filter(func(e):return _effective(e) and wu.position.distance_to(e.position)<145.0)
		if targets.is_empty(): return
		for e in targets: e.apply_slow(0.45,4.0)
		b.mission.events[Support.SPENT]=true
		b.msg("武松：快活林一战，靠的是让他扑空。你们先走，我来断后！",4.5)


func _stand_by(b) -> void:
	if not prison_open or rescued or signaled: return
	if not _inside_prison(b,chai) or not _inside_prison(b,yue): return
	if not b.mission.has_event("daming_waiting"):
		b.mission.mark("daming_waiting","柴进、乐和已在牢内待命，可以派时迁举火。")
	# _cover already leaves both on passive stance. Hold Position
	# would make Yue shoot at the nearby tower, reveal the pair and
	# also exclude them from the idle volunteer list for SEND_UNLOCK.
	# Keep the original stance and any explicit player order.


func process(b, delta: float) -> void:
	if victory or not alive(hall):
		return
	elapsed += delta
	_support_tick(b, delta)
	if not b._gameplay_rng_issue.is_empty(): return
	signal_left = maxf(0.0, signal_left - delta)
	tower_silence_left = maxf(0.0, tower_silence_left - delta)
	strategy_t -= delta
	if strategy_t > 0.0: return
	var step_dt: float = 0.25 - strategy_t
	strategy_t = 0.25
	_stand_by(b)
	_deploy_relief(b)
	_cover_tick(b, step_dt)
	_west_raid_tick(b)
	if not b._gameplay_rng_issue.is_empty(): return

	if tower_silence_left > 0.0:
		for tw in towers:
			if alive(tw):
				tw.apply_disarm(1.2)

	if signaled and signal_left <= 0.0 and not reserve_returned:
		reserve_returned = true
		for u in reserve:
			if alive(u):
				u.order_amove(b.map.cell_to_world(PRISON_CHECK))
		_start_city_patrols(b)
		b.msg("翠云楼救火调动结束，机动守军与灯巡正回防（南门设防仍永久失效）。", 6.0)

	if gate_open and not prison_open and not _guarded(b, PRISON_CHECK, 160.0):
		if b.units.any(func(u): return _effective(u) and u.faction == 0 and u.key in FIELD_KEYS and _near(b, u, PRISON_CHECK, 76.0)):
			_open_prison(b, true)
			b.msg("外军已控制牢前，牢院通道洞开！速入牢开枷救出卢俊义与石秀！", 6.0)

	if rescued:
		_update_pursuit(b, step_dt)
		_tick_rescued_autofollow(b)
		for record in [[lu, "daming_lu_safe", "卢俊义已活着冲出南门！"], [shi, "daming_shi_safe", "石秀已活着冲出南门！"]]:
			var u = record[0]
			if alive(u) and gate_open and _in_exit_zone(b, u.position):
				u.resolve_story("retreated")
				b.mission.mark(record[1], record[2])
		if b.mission.has_event("daming_lu_safe") and b.mission.has_event("daming_shi_safe"):
			victory = true
			b.mission.mark("daming_victory", "卢俊义、石秀双双冲出大名府，梁山前营稳守！")
			if signaled and b.mission.has_event("daming_response_arrived"):
				b.win("翠云楼火起，内外合力夺门，卢俊义、石秀双双脱险！")
			elif signaled:
				b.win("时迁举火后，大军攻破南门，卢俊义、石秀双双脱险！")
			else:
				b.win("大军攻破南门，卢俊义、石秀双双脱险！")
	_update_briefing(b)

func on_unit_resolved(b, u, outcome:String) -> void:
	if outcome=="retreated" and u in spies:
		_lost_agent(b,u)


func on_unit_died(b, u) -> void:
	if u == hall:
		b.lose("梁山前营失守，接应与退路被切断。可重开并留兵稳守北沿。")
	elif u == lu or u == shi:
		b.lose("卢俊义在突围中遇难；二人必须活着冲出南门。" if u == lu else "石秀在突围中遇难；二人必须活着冲出南门。")
	elif u == gate:
		_open_gate(b, true)
	elif u == wen_da:
		var notice := "大刀闻达被击退，南门退路彻底畅通！"
		if pursuit.any(alive):
			notice = "大刀闻达已退，北街留守骑步仍在。"
		b.mission.mark("daming_wenda_defeated", notice)
		b.msg(notice, 5.0)
	elif u in posts:
		var index: int = posts.find(u)
		b.mission.mark("daming_post_%d" % index, SUPPLY_LOST_NOTICE[index])
		b.msg(SUPPLY_LOST_NOTICE[index], 6.0)
	elif u == enemy_hq:
		b.mission.mark("daming_hq_fallen", "留守大营已毁，城内官军彻底断援！")
	elif u in spies:
		_lost_agent(b,u)


func _lost_agent(b,u) -> void:
	if u==scout: b.mission.events.erase(SCOUT_GRACE)
	if u in [chai,yue] and not prison_open:
		b.mission.block_action("daming_admit","牢中内应不齐，外军可直接清牢前强入。")
	if not signaled:
		var why:="时迁负伤，无法举火。可由外军强攻南门救人。" if u==scout else "牢中内应不齐，外军可直接攻门救人。"
		b.mission.block_action("daming_fire",why)
		if not gate_open: b.mission.set_feedback(why,6.0)
		_update_briefing(b)

func campaign_debrief(mission) -> Array[Dictionary]:
	var gate_route := "未打开"
	if gate_open:
		gate_route = "火号接应夺门" if mission.has_event("daming_response_arrived") else "强攻破门"
	var prison_route := "未打开"
	if prison_open:
		prison_route = "乔装受验入牢" if mission.has_event("daming_prison_admitted") else "外军强开牢院"
	var pursuit_status := "未出动"
	if not alive(wen_da) and not pursuit.any(alive):
		pursuit_status = "闻达追兵已被击溃"
	elif pursuit_sent:
		pursuit_status = "闻达沿主街截杀"
	return [
		{"source":"时迁点燃翠云楼，箭楼一度停射。" if mission.has_event("daming_fire_lit") else "本局未举火。"},
		{"source": "南门 · %s", "args": [gate_route]},
		{"source": "牢院 · %s", "args": [prison_route]},
		{"source": "闻达截杀 · %s", "args": [pursuit_status]},
		{"source": "撤离 · 卢俊义 %s · 石秀 %s", "args": [
			_evacuation_result(lu, mission.has_event("daming_lu_safe")),
			_evacuation_result(shi, mission.has_event("daming_shi_safe")),
		]},
	]

func _evacuation_result(wounded: SagaUnit, safe: bool) -> String:
	if safe: return "已脱险"
	if not is_instance_valid(wounded) or wounded.hp <= 0.0: return "阵亡"
	return "突围中" if rescued else "未解枷"

func _pursuit_status() -> String:
	if not alive(wen_da) and not pursuit.any(alive):
		return Localize.text("大刀闻达已退")
	if pursuit_sent:
		return Localize.text("闻达正沿主街截杀" if alive(wen_da) else "北街追兵仍在截杀")
	if pursuit_warned:
		var seconds := ceili(pursuit_t)
		if alive(wen_da):
			return Localize.format_text("闻达%d秒后截杀", seconds)
		return Localize.format_text("北街追兵%d秒后截杀", seconds)
	return ""


func top_status(b) -> String:
	var s := coordination_state(b)
	if rescued:
		var status := Localize.format_text("大名府 · 撤出%d/2 · %s", [s.safe, Localize.text("南门已通" if gate_open else "须开南门")])
		var pursuit_status := _pursuit_status()
		return status if pursuit_status.is_empty() else status + "\n" + pursuit_status
	var fire_s := Localize.format_text("箭楼熄火%d秒", ceili(tower_silence_left)) if tower_silence_left > 0.0 else Localize.text("设防已破" if signaled else "火号待起")
	return Localize.format_text("大名府 · 牢内%d/2 · 门外%d/3 · %s", [s.inside, s.crew, fire_s])
