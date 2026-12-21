extends LevelBase
## 江州劫法场（C3-4 重塑版）：有限补给、分路劫救、北门三波有限骑步追兵、单码头自动登船与自动凯旋。
const Support := preload("res://chronicle/core/campaign_support.gd")
const T := GameMap.T
const SquadOrders := preload("res://chronicle/core/campaign_squad_orders.gd")
const SCAFFOLD := Vector2i(30, 18)
const WEST_CAMP := Vector2i(8, 26)
const DOCK_CAMP := Vector2i(10, 46)
const DOCK := Vector2i(10, 50)
const DOCK_BOARDING_RADIUS := 160.0
const BAILONG := Vector2i(14, 43)
const BAILONG_RADIUS := 165.0
const BOARDING_THREAT_RADIUS := 115.0
const CITY_POST := Vector2i(44, 25)
const NORTH_WATCH := Vector2i(30, 10)
const NORTH_GATE := Vector2i(30, 6)
const REPORT_GUARD_SLOT := 1
const PURSUIT_WARNING := 20.0
const REPORT_DELAY := 12.0
const WAVE2_INTERVAL := 18.0
const WAVE3_INTERVAL := 22.0
const WAVE_WARN_LEAD := 6.0
const REPORT_RULE := "jiangzhou_report_rule"
const REPORT_SENT := "jiangzhou_report_sent"
const REPORT_CUT := "jiangzhou_report_cut"
const REPORT_DELIVERED := "jiangzhou_report_delivered"
const REPORT_CLOSED := "jiangzhou_report_closed"
const CACHE_CELLS := [Vector2i(10, 22), Vector2i(28, 41)]
const WEST_ROUTE := [Vector2i(22, 28), Vector2i(18, 34), Vector2i(14, 40), BAILONG]
const SOUTH_ROUTE := [Vector2i(29, 29), Vector2i(28, 36), Vector2i(24, 43), Vector2i(18, 46), DOCK]
const NAMED := ["chao_gai", "li_kui", "hua_rong", "yan_shun", "zhang_shun", "zhang_heng"]
const RESCUERS := ["chao_gai", "li_kui", "hua_rong", "yan_shun", "zhang_shun", "zhang_heng", "liang_dao", "liang_qiang", "liang_gong", "liang_ma"]
const RESCUE_ORDERS := {
	"jiang_rescue_song": ["free_song", "派人救宋江"],
	"jiang_rescue_dai": ["free_dai", "派人救戴宗"],
}
const SELECT_AMBUSH_BUTTON := "jiang_select_ambush"
const DEADLINE := 150.0
const ESCORT_FOLLOW_MIN := 96.0
const ESCORT_FOLLOW_MAX := 320.0

var camps: Array[SagaUnit] = []
var named_units: Dictionary = {}
var caches: Array[SagaUnit] = []
var cache_taken := [false, false]
var executioners: Array[SagaUnit] = []
var city_guards: Array[SagaUnit] = []
var pursuit: Array[SagaUnit] = []
var blockers: Array[SagaUnit] = []
var towers: Array[SagaUnit] = []
var reinforcements: Array[SagaUnit] = []
var post: SagaUnit
var scaffold: SagaUnit
var temple: SagaUnit
var song_bound: SagaUnit
var dai_bound: SagaUnit
var song_freed: SagaUnit
var dai_freed: SagaUnit
var alarm := false
var execution_halted := false
var exec_left := DEADLINE
var elapsed := 0.0
var strategy_t := 0.0
var train_left := 24.0
var enemy_produced := 0
var enemy_spent_gold := 0
var enemy_spent_wood := 0
var pursuit_left := -1.0
var pursuit_sent := false
var pursuit_wave := 0
var pursuit_wave_t := -1.0
var pursuit_wave_warned := false
var pursuit_steps := [0, 0]
var pursuit_contacts := [false, false]
var pursuit_west_goal := Vector2.ZERO
var pursuit_south_goal := Vector2.ZERO
var pursuit_think := 0.0
var first_rescued := false
var meeting := false
var rally := false
var depart_button: Button
var _shore_select_button: Button
var victory := false

func id() -> String: return "level2"
func title() -> String: return "江州劫法场"
func subtitle() -> String: return "有限补给·分路劫救·护送登船"
func economy_enabled() -> bool: return true
func start_gold() -> int: return 190
func start_wood() -> int: return 120
func base_pop_cap() -> int: return 36
func hero_start_rank() -> int: return 1
func fog_enabled() -> bool: return true
func auto_start_after_intro() -> bool: return true
func compact_mission_panel() -> bool: return true
func map_w() -> int: return 60
func map_h() -> int: return 58
func map_base() -> int: return T.TOWN
func map_theme() -> String: return "town"
func camera_start_cell() -> Vector2i: return Vector2i(18, 28)
func story_contract_version() -> int: return 2

func allows_checkpoint_save(b) -> bool:
	if victory or b == null or b.phase != b.Phase.FIGHT:
		return false
	if not (living(song_bound) or living(song_freed)):
		return false
	if not (living(dai_bound) or living(dai_freed)):
		return false
	return _can_continue_rescue(b)

func campaign_core_goal() -> String:
	return "限时内打倒两名刽子手，平行解缚宋江、戴宗，护送二人进入江边码头自动登船即可脱险。"

func campaign_story_goals() -> Array[Dictionary]:
	return [
		{"id": "li_kui_first", "label": "两路就位后，由李逵排头打断行刑", "required_events": ["jiangzhou_li_first"], "forbidden_events": ["jiangzhou_other_first"]},
		{"id": "free_both", "label": "在法场分别救下宋江、戴宗", "required_events": ["free_song", "free_dai"]},
		{"id": "bailong_meeting", "label": "护送二人到白龙庙，与水军相会", "required_events": ["bailong"]},
		{"id": "named_survive", "label": "六名具名好汉全部活着撤回码头", "required_events": ["jiangzhou_named_survive"], "forbidden_events": ["jiangzhou_named_lost"]},
	]

func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "li_kui",
		"partner_key": "chao_gai",
		"role_tag": "有限补给 · 分路劫救 · 断后护送",
		"core_goal": campaign_core_goal(),
		"threat": "北门三波有限骑步追兵直插西巷（拦下报信官差可多赚12秒）；南巷有官军骑弓与箭台但可避开北门主力。",
		"fail_condition": "行刑限时归零、宋江或戴宗任一遇害，或我方失去全部营救兵力且无法补兵。",
		"skills": ["li_axes", "li_charge", "li_brawn", "li_fury"],
	}

func deploy_hint() -> String:
	return "本关不采矿升代，西街与江边两座接应营共用金木，两处补给棚各含100金60木。西巷近但承受北门主力骑兵追击，南巷宽且可避开北门重压。宋江、戴宗获救后会自动跟随护卫，抵达江边码头安全区即自动登船。"

func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "宋江、戴宗被押赴江州十字街口，晁盖、花荣、李逵、燕顺分伏西街与南巷，张顺、张横驾快船守在白龙庙江边。"},
		{"who": "晁盖", "key": "chao_gai", "text": "两座接应营共用钱粮，西街补给棚触手可及。西巷近却迎北门追兵，南巷宽但有马军阻道；救下二人后各路照应，直奔码头登船！"},
		{"who": "李逵", "key": "li_kui", "text": "哥哥休慌！俺从西街抢先杀上刑台，燕顺兄弟南巷接应，砍翻刽子手便救人！"},
	]

func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	# 保留原价补兵与朴实武技，剥离燕顺/张顺/张横的魔幻召唤与时停技能。
	defs["barracks"]["researches"] = []
	defs["scaffold"]["captive"] = true
	defs["tavern"]["captive"] = true
	defs["chao_gai"]["ability"] = "chao_rally"
	defs["chao_gai"]["abilities"] = ["chao_rally"]
	defs["li_kui"]["ability"] = "li_axes"
	defs["li_kui"]["abilities"] = ["li_axes", "li_charge", "li_brawn", "li_fury"]
	defs["hua_rong"]["ability"] = "hua_rain"
	defs["hua_rong"]["abilities"] = ["hua_blink", "hua_rain", "hua_pin", "hua_blade"]
	defs["yan_shun"]["ability"] = "yan_shun_w"
	defs["yan_shun"]["abilities"] = ["liu_tang_q", "liu_tang_w", "yan_shun_w", "liu_tang_e"]
	defs["zhang_shun"]["ability"] = "zhang_shun_w"
	defs["zhang_shun"]["abilities"] = ["zhang_shun_w", "ruan_xiaoqi_q", "ruan_xiaoqi_w", "ruan_xiaoqi_e"]
	defs["zhang_heng"]["ability"] = "zhang_heng_w"
	defs["zhang_heng"]["abilities"] = ["zhang_heng_w", "ruan_xiaowu_q", "ruan_xiaowu_w", "ruan_xiaowu_e"]
	for key in ["song_jiang", "dai_zong"]:
		defs[key]["hero"] = false
		defs[key]["hero_trainable"] = false
		defs[key]["noncombat"] = true
		defs[key]["pop"] = 0
		defs[key]["atk"] = 0
		defs[key]["abilities"] = []
		defs[key]["ability"] = ""
		defs[key]["aura"] = ""
		defs[key]["speed"] = 64

func paint_map(map: GameMap) -> void:
	load("res://chronicle/core/levels/level2_jiangzhou.gd").new().paint_map(map)
	for cell in [WEST_CAMP, DOCK_CAMP, CITY_POST] + CACHE_CELLS:
		map.fill_rect(cell.x - 2, cell.y - 2, 5, 5, T.TOWN)
	map.paint_path([Vector2(WEST_CAMP), Vector2(10, 22)], 1, T.ROAD)
	map.paint_path([Vector2(WEST_CAMP), Vector2(14, 28), Vector2(22, 25)], 1, T.ROAD)
	map.paint_path([Vector2(30, 27), Vector2(28, 36), Vector2(24, 43), Vector2(18, 46), Vector2(DOCK)], 1, T.ROAD)

func decorate(map: GameMap) -> void:
	load("res://chronicle/core/levels/level2_jiangzhou.gd").new().decorate(map)
	for record in [[WEST_CAMP, "西街接应营"], [DOCK_CAMP, "江边接应营"], [CITY_POST, "巡防营"], [Vector2i(18, 34), "西巷"], [Vector2i(27, 36), "南巷"]]:
		map.decor.append(["story_sign", record[0] + Vector2i(2, 2), 56.0, record[1]])

# A fallen hero can be freed between AI ticks while the role key remains
# available for save/restore. Do not cast a stale object to SagaUnit first.
func _named_hero(key: String) -> SagaUnit:
	var member: Variant = named_units.get(key)
	return member if is_instance_valid(member) else null

func living(u) -> bool:
	return is_instance_valid(u) and u.hp > 0

func active(u) -> bool:
	return living(u) and u.story_outcome == ""

func _near(b, u, cell: Vector2i, radius: float) -> bool:
	return active(u) and u.position.distance_to(b.map.cell_to_world(cell)) < radius

func _enemy_near(b, p: Vector2, radius: float, visible_only := false) -> bool:
	return b.units.any(func(u): return active(u) and u.faction == 1 and not u.is_building and u.position.distance_to(p) < radius \
		and (not visible_only or (u._invis_t <= 0.0 and b.is_visible_world(u.position))))

func _guard(b, key: String, cell: Vector2i) -> SagaUnit:
	var u: SagaUnit = b.spawn_at(key, 1, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.set_stance(SagaUnit.STANCE_DEFEND)
	u.passive = true
	return u

func on_unit_trained(_b, u, building) -> void:
	if not alarm and building in camps and u.faction == 0:
		u.set_stance(SagaUnit.STANCE_PASSIVE)

func deploy(b) -> void:
	# 保持严格 53 槽部署顺序与 run_unit_state.gd 的 LEVEL2 角色契约逐一对齐。
	for cell in [WEST_CAMP, DOCK_CAMP]:
		var camp: SagaUnit = b.spawn_at("barracks", 0, cell)
		if camp == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		camp.display_name = "西街接应营" if cell == WEST_CAMP else "江边接应营"
		camps.append(camp)
	for cell in CACHE_CELLS:
		var cache: SagaUnit = b.spawn_at("depot", 2, cell)
		if cache == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		cache.display_name = "补给棚 · 100金60木"
		caches.append(cache)
	scaffold = b.spawn_at("scaffold", 0, SCAFFOLD)
	if scaffold == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	scaffold.art_variant = "jiangzhou_scaffold"
	song_bound = b.spawn_at("song_jiang_bound", 0, SCAFFOLD + Vector2i(-1, 0))
	if song_bound == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	dai_bound = b.spawn_at("dai_zong_bound", 0, SCAFFOLD + Vector2i(1, 0))
	if dai_bound == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	for off in [Vector2i(-1, 2), Vector2i(1, 2)]:
		var ex: SagaUnit = _guard(b, "guan_zhanzi", SCAFFOLD + off)
		if ex == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		executioners.append(ex)
	var watch_offset := Vector2i(5, -2)
	for off in [Vector2i(-3, 1), watch_offset, Vector2i(-3, 3), Vector2i(3, 3), Vector2i(-2, 4), Vector2i(2, 4), Vector2i(0, 5), Vector2i(-4, 2)]:
		var g: SagaUnit = _guard(b, "guan_laozi", SCAFFOLD + off)
		if g == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		city_guards.append(g)
	for record in [["chao_gai", Vector2i(11, 28)], ["li_kui", Vector2i(13, 28)], ["hua_rong", Vector2i(10, 29)], ["yan_shun", Vector2i(24, 38)], ["zhang_shun", Vector2i(9, 48)], ["zhang_heng", Vector2i(12, 48)]]:
		var u: SagaUnit = b.spawn_at(record[0], 0, record[1])
		if u == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		named_units[u.key] = u
		u.defeat_outcome = "retreated"
		if u.key == "li_kui":
			u.art_variant = "li_kui_jiangzhou"
		u.set_stance(SagaUnit.STANCE_PASSIVE)
	var relief := [["liang_qiang", Vector2i(25, 39)], ["liang_dao", Vector2i(23, 39)], ["liang_gong", Vector2i(24, 40)]]
	var choice := Support.selected(b.mission)
	match choice:
		"dock_guard":
			relief = [["liang_qiang", Vector2i(14, 46)], ["liang_dao", Vector2i(15, 46)], ["liang_gong", Vector2i(14, 47)]]
		"chao_rally":
			relief = [["liang_qiang", Vector2i(14, 28)], ["liang_dao", Vector2i(14, 29)], ["liang_gong", Vector2i(24, 40)]]
		"disguise":
			relief = [["liang_qiang", Vector2i(21, 31)], ["liang_dao", Vector2i(22, 31)], ["liang_gong", Vector2i(21, 32)]]
	for record in [["liang_dao", Vector2i(12, 29)], ["liang_dao", Vector2i(12, 30)], ["liang_gong", Vector2i(10, 30)]] + relief:
		var u: SagaUnit = b.spawn_at(record[0], 0, record[1])
		if u == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		u.set_stance(SagaUnit.STANCE_PASSIVE)
		if choice == "disguise" and record in relief:
			b.mission.events["jiang_porter_%d" % u.entity_id] = true
		elif choice == "chao_rally" and record in relief and record[1].x <= 14:
			b.mission.events["jiang_west_%d" % u.entity_id] = true
	for i in range(4):
		var g2: SagaUnit = _guard(b, "guan_dao" if i < 2 else "guan_gong", Vector2i(18 + i % 2, 24 + i / 2))
		if g2 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		city_guards.append(g2)
	for i in range(5):
		var blk1: SagaUnit = _guard(b, "guan_qi" if i < 2 else "guan_gong", Vector2i(28 + i % 2, 35 + i / 2))
		if blk1 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		blockers.append(blk1)
	for i in range(4):
		var blk2: SagaUnit = _guard(b, "guan_dao" if i < 3 else "guan_gong", Vector2i(23 + i % 2, 44 + i / 2))
		if blk2 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		blockers.append(blk2)
	# 北门第一波追兵（2骑2刀2弓）：首波即含官军骑兵，救人后直压西巷。
	for i in range(6):
		var p_key := "guan_qi" if i < 2 else ("guan_dao" if i < 4 else "guan_gong")
		var pu: SagaUnit = _guard(b, p_key, Vector2i(32 + i % 3, 9 + i / 3))
		if pu == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		pursuit.append(pu)
	var cai: SagaUnit = _guard(b, "cai_jiu", Vector2i(30, 8))
	if cai == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	city_guards.append(cai)
	for cell in [Vector2i(34, 23), Vector2i(31, 35)]:
		var tower: SagaUnit = _guard(b, "arrow_tower", cell)
		if tower == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tower.display_name = "法场箭台" if cell.y == 23 else "南巷箭台"
		tower.set_physics_process(false)
		towers.append(tower)
	post = b.spawn_at("barracks", 1, CITY_POST)
	if post == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	post.display_name = "东街巡防营"
	temple = b.spawn_at("tavern", 0, BAILONG + Vector2i(1, -1))
	if temple == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	temple.display_name = "白龙庙"
	temple.art_variant = "bailong_temple"

func on_start(b) -> void:
	var diff: String = Campaign.campaign_difficulty if Campaign != null else "normal"
	exec_left = 165.0 if diff == "easy" else (135.0 if diff == "hard" else DEADLINE)
	b.faction_res[1] = {"gold": 160.0, "wood": 100.0}
	b.mission.begin("jiangzhou_rts", "分路劫场 · 抢占先机", "限时内打倒两名刽子手并救出宋江、戴宗。李逵与燕顺可同步就位，或直接强攻刑台。")
	b.mission.events[REPORT_RULE] = true
	Support.announce(b.mission)
	b.mission.enable_scrolling()
	for cell in [WEST_CAMP, DOCK_CAMP, SCAFFOLD, CITY_POST, DOCK]:
		b.lit_cells[cell] = 9999.0
	b.mission.add_map_locator("西街接应营 · 刀枪弓骑", WEST_CAMP)
	b.mission.add_map_locator("江边接应营 · 码头撤离", DOCK_CAMP)
	b.mission.add_map_locator("东街巡防营 · 拆除断援", CITY_POST)
	for i in range(2):
		b.mission.add_action("cache_%d" % i, Localize.text("夺取补给 · 100金60木"), CACHE_CELLS[i] + Vector2i(0, 2), RESCUERS, 1.4, 72)
		b.mission.set_action_parallel("cache_%d" % i, true)
	b.mission.add_action("west_street", "李逵 · 西街就位", Vector2i(22, 25), ["li_kui"], 0.5, 76)
	b.mission.add_action("south_lane", "燕顺 · 南巷接应", Vector2i(27, 29), ["yan_shun"], 0.5, 76)
	b.mission.set_action_parallel("west_street", true)
	b.mission.set_action_parallel("south_lane", true)
	_update_ambush_button(b)
	b.msg("西街补给棚已无官军封锁，可顺手抢粮补兵。两路同时就位后由李逵排头劈斩刽子手，或直接带兵强劫！", 8)

func _retry(b, key: String, text: String) -> void:
	if not b.mission.actions.has(key):
		return
	var a: Dictionary = b.mission.actions[key]
	a.done = false
	if is_instance_valid(a.button):
		a.button.disabled = false
	if is_instance_valid(a.get("actor_button")):
		a.actor_button.disabled = false
	a.marker.show()
	b.mission._refresh_marker_captions()
	b.mission.set_status(text)
	b.msg(text, 4)

func _uprising(b, actor) -> void:
	if alarm:
		return
	alarm = true
	var li: SagaUnit = _named_hero("li_kui")
	var yan: SagaUnit = _named_hero("yan_shun")
	var li_first: bool = actor == li and b.mission.has_event("west_street") and b.mission.has_event("south_lane") and _near(b, yan, Vector2i(27, 29), 240.0)
	b.mission.mark("jiangzhou_li_first" if li_first else "jiangzhou_other_first",
		"李逵双斧排头杀上刑台，两路好汉齐声响应！" if li_first else "救援队提前发动，先打倒刽子手；核心营救不受影响。")
	if li_first and active(li):
		li.temp_atk = maxf(li.temp_atk, 1.25)
		li._temp_atk_t = maxf(li._temp_atk_t, 5.0)
		li.temp_speed = maxf(li.temp_speed, 1.20)
		li._temp_speed_t = maxf(li._temp_speed_t, 5.0)
		b.msg("李逵大喝一声「哥哥休慌，铁牛来也！」，双斧威势大涨！", 5)
	for u in b.units:
		if active(u) and u.faction in [0, 1] and (not u.is_building or u.atk > 0) and not u.is_noncombat:
			if u in pursuit:
				continue
			if u in towers:
				u.set_physics_process(true)
			u.passive = false
			u.set_stance(SagaUnit.STANCE_DEFEND)
	if b.mission.has_event(Support.PREFIX + "disguise") and not b.mission.has_event(Support.SPENT):
		b.mission.events[Support.SPENT] = true
		for porter in b.units:
			if not active(porter) or not b.mission.has_event("jiang_porter_%d" % porter.entity_id): continue
			if porter == actor or porter._combat_cool > 0.0 or is_instance_valid(porter._target): continue
			porter.set_stance(SagaUnit.STANCE_PASSIVE)
			porter.apply_invis(8.0, 0.0)
		b.msg("晁盖：还记得黄泥冈的枣客么？脚夫趁乱穿街，交手便会露馅。", 5.0)
	b.mission.set_title("劫场 · 斩杀刽子手")
	b.mission.set_objective("先集火两名刽子手停止行刑，随后可并行解缚宋江、戴宗。东街巡防营24秒后开始补兵，拆营可断援。")
	for key in ["west_street", "south_lane", "first_axes"]:
		b.mission.block_action(key, "已经起事，直接攻击刽子手并救人。")
	_update_ambush_button(b)

func _ambush_pair() -> Array[SagaUnit]:
	var pair: Array[SagaUnit] = []
	for key in ["li_kui", "yan_shun"]:
		var u: Variant = _named_hero(key)
		if active(u):
			pair.append(u)
	return pair

func _update_ambush_button(b) -> void:
	if b.mission == null:
		return
	var button: Button = b.mission.find_level_button(SELECT_AMBUSH_BUTTON)
	var should_show: bool = b.phase == b.Phase.FIGHT and not alarm and not _ambush_pair().is_empty()
	if not should_show:
		if is_instance_valid(button):
			button.visible = false
		return
	if not is_instance_valid(button):
		b.mission.add_level_button(SELECT_AMBUSH_BUTTON, "选中 · 李逵与燕顺",
			"选中并定位李逵与燕顺，便于分路并行就位。")
	else:
		button.visible = true

func _select_ambush_pair(b) -> void:
	if alarm:
		_update_ambush_button(b)
		b.mission.set_feedback("已经起事，直接攻击刽子手并救人。")
		return
	var pair := _ambush_pair()
	if pair.is_empty():
		_update_ambush_button(b)
		b.mission.set_feedback("李逵与燕顺均不在场。")
		return
	b.select_members(pair, false)
	var li: SagaUnit = _named_hero("li_kui")
	var yan: SagaUnit = _named_hero("yan_shun")
	var west_done: bool = b.mission.has_event("west_street")
	var south_done: bool = b.mission.has_event("south_lane")
	var focus_unit: SagaUnit = pair[0]
	if active(li) and not west_done:
		focus_unit = li
	elif active(yan) and not south_done:
		focus_unit = yan
	b.center_camera_cell(b.map.world_to_cell(focus_unit.position))
	if west_done and south_done:
		b.mission.set_feedback("两路已就位，令李逵点击起事旗标或直接劈向刽子手即可！")
	elif west_done:
		b.mission.set_feedback("李逵已在西街就位，请带燕顺前往南巷接应。")
	elif south_done:
		b.mission.set_feedback("燕顺已在南巷就位，请带李逵前往西街就位。")
	else:
		b.mission.set_feedback("已选中李逵与燕顺，可分别带往西街与南巷并行就位。")

func _bailong_party() -> Array[SagaUnit]:
	var members: Array[SagaUnit] = []
	for unit in [song_freed, dai_freed, _named_hero("zhang_shun"), _named_hero("zhang_heng")]:
		members.append(unit if is_instance_valid(unit) else null)
	return members

func _direct_to_dock(b, member: SagaUnit) -> bool:
	# The southern approach skims the temple circle. A dock-bound actor is
	# passing through, not waiting to meet the boatmen. Use the saved movement
	# order itself so a new destination or a stop takes effect immediately.
	return active(member) and member.manual_order_active and member._state in [SagaUnit.ST_MOVE, SagaUnit.ST_AMOVE] \
		and member._path_i < member._path.size() \
		and member._path[-1].distance_to(b.map.cell_to_world(DOCK)) < DOCK_BOARDING_RADIUS


func _at_bailong(b, member: SagaUnit) -> bool:
	return _near(b, member, BAILONG, BAILONG_RADIUS) and not _direct_to_dock(b, member)

func _view_bailong(b) -> void:
	b.center_camera_cell(BAILONG)
	if meeting:
		b.mission.set_feedback("白龙庙会合已完成，护送二人进入码头安全区即自动登船。")
		return
	var members := _bailong_party()
	if not active(members[2]) or not active(members[3]) \
			or members.slice(0, 2).any(func(u): return living(u) and not active(u)):
		b.mission.set_feedback("白龙庙会合条件已失，可直接护送二人进码头自动登船。")
		return
	if not living(song_freed) or not living(dai_freed):
		b.mission.set_feedback("先解救宋江、戴宗，再带二人经白龙庙与张顺、张横汇合。")
		return
	var missing := PackedStringArray()
	for member in members:
		if not _at_bailong(b, member):
			missing.append(Localize.text(member.display_name))
	if missing.is_empty():
		b.mission.set_feedback("四人已到齐，正触发白龙庙会合。")
	else:
		b.mission.set_feedback(Localize.format_text("白龙庙已到%d/4，仍需到场：%s。", [members.size() - missing.size(), ", ".join(missing)]))

func _escort_objective(_touch_ui: bool) -> String:
	if not first_rescued:
		return ""
	var song_rescued := living(song_freed)
	var dai_rescued := living(dai_freed)
	if not song_rescued and not dai_rescued:
		return ""
	if song_rescued != dai_rescued:
		var first := song_freed if song_rescued else dai_freed
		if first.story_outcome == "embarked":
			return "已有一人登船，速回刑台救出另一人并护送至码头。"
		return "宋江已解缚并会自动跟随护卫，请同步解缚戴宗，防备北门追兵。" if song_rescued else "戴宗已解缚并会自动跟随护卫，请同步解缚宋江，防备北门追兵。"
	if _rescued_pair_aboard():
		return ""
	if not meeting and _bailong_party().all(active):
		return "二人已获救并会跟随护卫。西巷近但迎北门骑兵追击，南巷宽可破敌避锋；经白龙庙汇合后进码头即自动登船。"
	return "护送宋江、戴宗进入江边码头安全区即自动登船，无需逐一点击登船旗标。"

func _update_escort_objective(b) -> void:
	if b.phase != b.Phase.FIGHT:
		return
	_update_boarding_button(b)
	_update_bailong_order(b)
	_update_rescue_controls(b)
	var objective := _escort_objective(b.hud.touch_ui)
	if objective.is_empty():
		return
	var heading := "护送 · 断后或绕南" if living(song_freed) and living(dai_freed) else "分兵 · 并行解缚"
	if b.mission.stage_title != heading:
		b.mission.set_title(heading)
	if b.mission.objective != objective:
		b.mission.set_objective(objective)

func _free(b, is_song: bool) -> void:
	var bound: SagaUnit = song_bound if is_song else dai_bound
	if not active(bound):
		return
	var pos: Vector2 = bound.position
	var remaining: float = bound.hp
	var combat_cool: float = bound._combat_cool
	var key: String = "song_jiang" if is_song else "dai_zong"
	var rescued: SagaUnit = b.spawn_unit(key, 0, pos)
	if rescued == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_REPLACEMENT")
		return
	b.units.erase(bound)
	bound.queue_free()
	rescued.art_variant = key + "_rescued"
	rescued.max_hp = 200 if is_song else 150
	rescued.hp = minf(remaining, rescued.max_hp)
	rescued._combat_cool = combat_cool
	rescued.set_stance(SagaUnit.STANCE_PASSIVE)
	if is_song:
		song_bound = null
		song_freed = rescued
	else:
		dai_bound = null
		dai_freed = rescued
	b.mission.mark("free_song" if is_song else "free_dai",
		"宋江已解缚！他会自动跟随附近护卫，进入码头安全区即自动登船。" if is_song else "戴宗已解缚！他会自动跟随附近护卫，进入码头安全区即自动登船。")
	if not first_rescued:
		first_rescued = true
		pursuit_left = PURSUIT_WARNING
		if not _send_pursuit_report(b):
			b.msg("北门首波骑步追兵20秒后直插西巷！可留精锐断后，或破南巷马军改道撤离。", 8)
		b.mission.add_map_locator("西巷近路 · 迎追兵", Vector2i(18, 34))
		b.mission.add_map_locator("南巷宽路 · 避追兵", Vector2i(27, 36))
		b.mission.add_level_button("jiang_bailong_meeting", "查看 · 白龙庙", "定位白龙庙并查看会合人手。")
	_update_escort_objective(b)

func _report_guard() -> SagaUnit:
	if city_guards.size() <= REPORT_GUARD_SLOT:
		return null
	var courier: Variant = city_guards[REPORT_GUARD_SLOT]
	return courier if is_instance_valid(courier) else null

func _report_open(mission) -> bool:
	return pursuit_left > 0.0 and not pursuit_sent and mission.has_event(REPORT_SENT) and not _report_resolved(mission)

func _report_resolved(mission) -> bool:
	return mission.has_event(REPORT_CUT) or mission.has_event(REPORT_DELIVERED) or mission.has_event(REPORT_CLOSED)

func _send_pursuit_report(b) -> bool:
	var courier := _report_guard()
	if not b.mission.has_event(REPORT_RULE) or not active(courier):
		return false
	var destination: Vector2 = b.map.cell_to_world(NORTH_WATCH)
	courier.order_move(destination)
	courier.set_stance(SagaUnit.STANCE_PASSIVE)
	return b.mission.mark(REPORT_SENT, "报信官差正奔向北哨！拦下他可令北门追兵推迟12秒出动。")

func _update_pursuit_report(b) -> void:
	if not b.mission.has_event(REPORT_SENT) or _report_resolved(b.mission):
		return
	var courier := _report_guard()
	if active(courier) and pursuit_left > 0.0 and not _near(b, courier, NORTH_WATCH, 54.0):
		return
	if active(courier):
		courier.order_stop()
		courier.set_stance(SagaUnit.STANCE_DEFEND)
	if active(courier) and pursuit_left > 0.0:
		b.mission.mark(REPORT_DELIVERED, "报信人赶到北哨，追兵主力将沿西巷追来！")
	else:
		b.mission.mark(REPORT_CLOSED, "拦截时机已过，准备迎战北门追兵。")

func draw_tactical_overlay(b, canvas: Node2D) -> void:
	if b.phase != b.Phase.FIGHT or b.mission == null:
		return
	# 标出江边宽敞自动登船区，救人后玩家一眼可见。
	if first_rescued:
		var dock_pos: Vector2 = b.to_screen(b.map.cell_to_world(DOCK))
		var safe: bool = not _enemy_near(b, b.map.cell_to_world(DOCK), BOARDING_THREAT_RADIUS)
		var ring_col := Color(0.42, 0.92, 0.62, 0.72) if safe else Color(0.95, 0.42, 0.32, 0.78)
		canvas.draw_arc(dock_pos, 46.0, 0.0, TAU, 28, ring_col, 2.5, true)
	if not _report_open(b.mission):
		return
	var courier := _report_guard()
	if not active(courier) or not b.is_visible_world(courier.position):
		return
	var point: Vector2 = b.to_screen(courier.position)
	var signal_color := Color(1.0, 0.73, 0.28, 0.95)
	canvas.draw_arc(point, 14.0, 0.0, TAU, 24, Color(0.18, 0.09, 0.04, 0.9), 4.0, true)
	canvas.draw_arc(point, 14.0, 0.0, TAU, 24, signal_color, 2.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([point + Vector2(-5, -28), point + Vector2(5, -28),
		point + Vector2(0, -19)]), signal_color)

func on_mission_action(b, key: String, actor) -> void:
	if key.begins_with("cache_"):
		var index: int = int(key.trim_prefix("cache_"))
		if index < 0 or index >= 2 or cache_taken[index]:
			return
		if not active(caches[index]) or _enemy_near(b, caches[index].position, 170.0):
			_retry(b, key, "先清开补给棚周围官军，再派人领取。")
			return
		cache_taken[index] = true
		caches[index].display_name = "补给棚 · 已领取"
		b.add_resources(100, 60)
		b.mission.mark(key, "夺得一处补给，100金60木已入账，可在任一接应营补军。")
		return
	match key:
		"west_street", "south_lane":
			if alarm:
				return
			b.mission.mark(key, "李逵已在西街就位！" if key == "west_street" else "燕顺已在南巷就位！")
			if b.mission.has_event("west_street") and b.mission.has_event("south_lane"):
				b.mission.add_action("first_axes", Localize.text("李逵 · 排头动手"), SCAFFOLD + Vector2i(-2, 3), ["li_kui"], 0.4, 80)
		"first_axes":
			_uprising(b, actor)
		"free_song":
			if execution_halted and song_freed == null:
				_free(b, true)
				if not b._gameplay_rng_issue.is_empty():
					return
		"free_dai":
			if execution_halted and dai_freed == null:
				_free(b, false)
				if not b._gameplay_rng_issue.is_empty():
					return

func _produce(b, delta: float) -> void:
	if not alarm or not active(post) or enemy_produced >= 8:
		return
	train_left -= delta
	if train_left > 0.0:
		return
	var key: String = "guan_gong" if enemy_produced % 3 == 2 else "guan_dao"
	var price: Dictionary = b._defs.liang_gong if key == "guan_gong" else b._defs.liang_dao
	if not b.faction_spend(1, int(price.cost_gold), int(price.cost_wood)):
		train_left = 1.0
		return
	var u: SagaUnit = _guard(b, key, CITY_POST + Vector2i(-2, 2))
	if u == null:
		b.add_resources(int(price.cost_gold), int(price.cost_wood), 1)
		return
	u.passive = false
	var destination: Vector2 = pursuit_west_goal if reinforcements.size() % 2 == 0 else pursuit_south_goal
	if not pursuit_sent or destination == Vector2.ZERO:
		destination = _pursuit_target(b, [u])
	u.order_amove(destination)
	reinforcements.append(u)
	enemy_produced += 1
	enemy_spent_gold += int(price.cost_gold)
	enemy_spent_wood += int(price.cost_wood)
	train_left = float(price.train_time)

func _spawn_pursuit_wave(b, wave_num: int) -> void:
	var spawned: Array[SagaUnit] = []
	for i in range(6):
		var p_key := "guan_qi" if i < 2 else ("guan_dao" if i < 4 else "guan_gong")
		var cell := NORTH_GATE + Vector2i((i % 3) - 1, i / 3)
		var pu: SagaUnit = _guard(b, p_key, cell)
		if pu == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		pu.passive = false
		pursuit.append(pu)
		spawned.append(pu)
	pursuit_wave = wave_num
	pursuit_wave_warned = false
	if wave_num == 2:
		pursuit_wave_t = WAVE3_INTERVAL
		b.mission.mark("jiangzhou_pursuit_wave2", "北门第二波骑步追兵杀出，主力直插西巷！可留精锐断后或改走南巷。")
		b.msg("北门第二波骑步追兵已压入西巷！", 6)
	else:
		pursuit_wave_t = -1.0
		b.mission.mark("jiangzhou_pursuit_wave3", "北门最后一波追兵杀出！挡下此波后江州城内再无追援。")
		b.msg("北门最后一波追兵已出动！", 6)
	# 新波次立即投入西巷主力/南巷侧翼
	for i in range(spawned.size()):
		var lane := _pursuit_slot_lane(i)
		var target := pursuit_west_goal if lane == 0 else pursuit_south_goal
		if target == Vector2.ZERO:
			target = b.map.cell_to_world(_search_route(lane)[0])
		spawned[i].order_amove(target)

func _pursuit_slot_lane(index: int) -> int:
	# 每 6 人追兵中 4 人（含全部 2 骑兵）猛攻西巷，2 人扫荡南巷，迫使西巷留精锐断后或改道南巷。
	var slot := index % 6
	return 0 if slot in [0, 1, 2, 4] else 1

func _seen_escapee(b, observers: Array):
	var found = null
	var nearest := INF
	for target in [song_freed, dai_freed]:
		if not active(target) or target.garrisoned:
			continue
		for observer in observers:
			if not active(observer) or observer.garrisoned:
				continue
			var distance: float = observer.position.distance_squared_to(target.position)
			var sight := float(observer.setup_def.get("sight", 8)) * GameMap.CELL
			if distance <= sight * sight and distance < nearest and b.target_visible_to(observer, target):
				found = target
				nearest = distance
	return found

func _pursuit_target(b, observers: Array = []) -> Vector2:
	var seen = _seen_escapee(b, observers)
	if seen != null:
		return seen.position
	return b.map.cell_to_world(SCAFFOLD + Vector2i(0, 5))

func _search_group(lane: int) -> Array:
	var group: Array = []
	for i in range(pursuit.size()):
		if _pursuit_slot_lane(i) == lane and active(pursuit[i]):
			group.append(pursuit[i])
	for i in range(reinforcements.size()):
		if i % 2 == lane and active(reinforcements[i]):
			group.append(reinforcements[i])
	return group

func _search_route(lane: int) -> Array:
	return [SCAFFOLD + Vector2i(0, 5)] + (WEST_ROUTE + [DOCK] if lane == 0 else SOUTH_ROUTE)

func _pursuit_tick(b, delta: float) -> void:
	if not pursuit_sent:
		return
	if pursuit_wave in [1, 2] and pursuit_wave_t > 0.0:
		pursuit_wave_t -= delta
		if not pursuit_wave_warned and pursuit_wave_t <= WAVE_WARN_LEAD:
			pursuit_wave_warned = true
			if pursuit_wave == 1:
				b.msg("急报：北门第二波骑步追兵6秒后直扑西巷！请留精锐断后或改走南巷。", 6)
			else:
				b.msg("急报：北门最后一波追兵6秒后压出，顶住便再无追援！", 6)
		if pursuit_wave_t <= 0.0:
			_spawn_pursuit_wave(b, pursuit_wave + 1)
			if not b._gameplay_rng_issue.is_empty():
				return
	pursuit_think -= delta
	if pursuit_think > 0.0:
		return
	pursuit_think = 2.0
	for lane in range(2):
		var group := _search_group(lane)
		if group.is_empty():
			continue
		var route := _search_route(lane)
		var goal: Vector2 = pursuit_west_goal if lane == 0 else pursuit_south_goal
		var next_goal := goal
		var seen = _seen_escapee(b, group)
		if seen != null:
			pursuit_contacts[lane] = true
			if goal == Vector2.ZERO or goal.distance_to(seen.position) > 64.0:
				next_goal = seen.position
		elif goal == Vector2.ZERO:
			next_goal = b.map.cell_to_world(route[pursuit_steps[lane]])
		elif (pursuit_contacts[lane] or pursuit_steps[lane] < route.size()) and SquadOrders.gathered(group, goal, 110.0):
			if pursuit_contacts[lane]:
				var nearest := INF
				var index := 0
				for i in range(route.size()):
					var distance: float = goal.distance_squared_to(b.map.cell_to_world(route[i]))
					if distance < nearest:
						nearest = distance
						index = i
				pursuit_steps[lane] = maxi(pursuit_steps[lane], index)
				pursuit_contacts[lane] = false
			else:
				pursuit_steps[lane] = mini(pursuit_steps[lane] + 1, route.size())
			if pursuit_steps[lane] >= route.size():
				SquadOrders.guard(group)
			else:
				next_goal = b.map.cell_to_world(route[pursuit_steps[lane]])
		if next_goal != goal:
			for u in group:
				u.passive = false
			SquadOrders.advance(group, next_goal)
			if lane == 0:
				pursuit_west_goal = next_goal
			else:
				pursuit_south_goal = next_goal

func _can_continue_rescue(b) -> bool:
	if living(song_freed) and living(dai_freed):
		return true
	if b.units.any(func(u): return active(u) and u.faction == 0 and u.key in RESCUERS):
		return true
	for camp in camps:
		if not active(camp):
			continue
		if not camp._train_queue.is_empty():
			return true
		for key in b._trainable_keys(camp):
			var d: Dictionary = b._defs[key]
			if b.can_afford(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))) and b.used_pop() + int(d.get("pop", 0)) <= b.pop_cap:
				return true
	return false

func _dock_roster(b) -> Dictionary:
	var dock: Vector2 = b.map.cell_to_world(DOCK)
	var aboard := 0
	var lost := 0
	var ashore: Array[SagaUnit] = []
	var farthest: SagaUnit
	var farthest_distance := -1.0
	for key in NAMED:
		var ally = _named_hero(key)
		if not living(ally) or ally.story_outcome == "retreated":
			lost += 1
		elif ally.story_outcome == "embarked":
			aboard += 1
		elif active(ally):
			ashore.append(ally)
			var distance: float = ally.position.distance_squared_to(dock)
			if distance > farthest_distance:
				farthest = ally
				farthest_distance = distance
	return {"aboard": aboard, "lost": lost, "ashore": ashore, "farthest": farthest}

func _selectable_shore_party(ashore: Array) -> Array:
	return ashore.filter(func(ally): return ally.faction == SagaUnit.FACTION_LIANG and not ally.garrisoned)

func _rescued_pair_aboard() -> bool:
	return living(song_freed) and living(dai_freed) and song_freed.story_outcome == "embarked" and dai_freed.story_outcome == "embarked"

func _tick_escort_follow(b) -> void:
	# 获救的宋江、戴宗若处于待令状态，自动跟随就近护卫前行；玩家手控指令始终优先。
	var dock_w: Vector2 = b.map.cell_to_world(DOCK)
	var temple_w: Vector2 = b.map.cell_to_world(BAILONG)
	for prisoner: SagaUnit in [song_freed, dai_freed]:
		if not active(prisoner) or prisoner.garrisoned or not _awaiting_player_order(b, prisoner):
			continue
		# S 会让单位进入空闲态，但保留玩家的待命指令，直到下一项指令自然结束。
		if prisoner.manual_order_active or prisoner.manual_order_t > 0.0:
			continue
		var prisoner_dock_distance: float = prisoner.position.distance_squared_to(dock_w)
		# 若已在码头安全区附近，直接进码头登船
		if prisoner_dock_distance <= 220.0 * 220.0 and not _enemy_near(b, dock_w, BOARDING_THREAT_RADIUS):
			prisoner.order_move(dock_w)
			continue
		var leader: SagaUnit = null
		var best_score := INF
		for u in b.units:
			if not active(u) or u.faction != SagaUnit.FACTION_LIANG or u.is_building or u.is_noncombat \
					or u.is_worker or u.is_summon or u.is_captive or u.garrisoned:
				continue
			var d: float = prisoner.position.distance_to(u.position)
			if d < ESCORT_FOLLOW_MIN or d > ESCORT_FOLLOW_MAX:
				continue
			var dock_distance: float = u.position.distance_squared_to(dock_w)
			var score: float = d - (50.0 if u.is_hero else 0.0) - (40.0 if dock_distance < prisoner_dock_distance else 0.0)
			if u.manual_order_active and (u._state == SagaUnit.ST_MOVE or u._state == SagaUnit.ST_AMOVE) and not u._path.is_empty():
				var destination: Vector2 = u._path[-1]
				if destination.distance_squared_to(dock_w) < dock_distance or (not meeting \
						and destination.distance_squared_to(temple_w) < u.position.distance_squared_to(temple_w)):
					score -= ESCORT_FOLLOW_MAX
			if score < best_score:
				best_score = score
				leader = u
		if leader != null:
			var toward := (prisoner.position - leader.position).normalized()
			if toward.length_squared() < 0.01:
				toward = Vector2(0, 1)
			var dest: Vector2 = b.map.limit_displacement(leader.position, leader.position + toward * 48.0, prisoner.movement_profile)
			prisoner.order_move(dest)

func _tick_bailong_greeting(b) -> void:
	if meeting or not active(song_freed) or not active(dai_freed):
		return
	if _direct_to_dock(b,song_freed) or _direct_to_dock(b,dai_freed):
		return
	var temple_w: Vector2 = b.map.cell_to_world(BAILONG)
	if song_freed.position.distance_to(temple_w) > 260.0 and dai_freed.position.distance_to(temple_w) > 260.0:
		return
	for key in ["zhang_shun", "zhang_heng"]:
		var brother: SagaUnit = _named_hero(key)
		if active(brother) and not _at_bailong(b, brother) and _awaiting_player_order(b, brother):
			var offset := Vector2i(-1, 1) if key == "zhang_shun" else Vector2i(1, 1)
			brother.order_move(b.map.cell_to_world(BAILONG + offset))

func _tick_auto_embark(b) -> void:
	if not first_rescued:
		return
	for pair in [[song_freed, "board_song", "宋江已自动登船脱险。"], [dai_freed, "board_dai", "戴宗已自动登船脱险。"]]:
		var p: SagaUnit = pair[0]
		if active(p) and _near(b, p, DOCK, DOCK_BOARDING_RADIUS) and not _enemy_near(b, p.position, BOARDING_THREAT_RADIUS):
			p.resolve_story("embarked")
			b.mission.mark(pair[1], pair[2])
			_update_escort_objective(b)
	if _rescued_pair_aboard():
		if not rally:
			rally = true
			b.mission.mark("rally_dock", "宋江、戴宗均已登船！进入码头安全区的好汉会自动登船，收齐在队好汉即自动凯旋。")
		for key in NAMED:
			var u: SagaUnit = _named_hero(key)
			if active(u) and _near(b, u, DOCK, DOCK_BOARDING_RADIUS) and not _enemy_near(b, u.position, BOARDING_THREAT_RADIUS):
				u.resolve_story("embarked")
		var roster := _dock_roster(b)
		if roster.ashore.is_empty():
			_finish(b)
			return
		_update_dock_guidance(b)
		if not is_instance_valid(depart_button):
			b.mission.set_title("二人已登船 · 收队或立刻开船")
			depart_button = b.mission.add_level_button("jiang_depart", "立刻开船通关 · 宋江戴宗已登船")
			if b.mission.find_level_button("jiang_find_rearguard") == null:
				b.mission.add_level_button("jiang_find_rearguard", "查看 · 岸上好汉", "移镜头到离码头最远的在队好汉。")

func _update_rescue_controls(b) -> void:
	var added := false
	var index := 0
	for button_id: String in RESCUE_ORDERS:
		var entry: Array = RESCUE_ORDERS[button_id]
		var action: Dictionary = b.mission.actions.get(entry[0], {})
		var available: bool = execution_halted and not b.hud.touch_ui and not action.is_empty() and not action.done
		var button: Button = b.mission.find_level_button(button_id)
		if not available:
			if button != null:
				button.get_parent().remove_child(button)
				button.queue_free()
			continue
		if button == null:
			button = b.mission.add_level_button(button_id, entry[1],
				"派就近待令的友军前往解缚旗标，可同时解缚二人。")
			button.get_parent().move_child(button, index)
			added = true
		index += 1
	if added:
		b.mission.reveal_primary_level_button()

func _order_rescue(b, action_id: String) -> void:
	if b.phase != b.Phase.FIGHT or not execution_halted or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var action: Dictionary = b.mission.actions.get(action_id, {})
	if action.is_empty() or action.done or not String(action.get("blocked_reason", "")).is_empty():
		return
	var destination: Vector2 = b.map.cell_to_world(action.cell)
	var waiting: Array[SagaUnit] = []
	for actor: SagaUnit in b.units:
		if not b.mission._valid_action_actor(actor, action):
			continue
		if actor.mission_order_active or actor.mission_order_arrival_t > 0.0:
			if b.mission._nearest_clicked_action(actor.mission_order_target) == action_id:
				b.mission.set_feedback("已有友军前往这个解缚旗标。")
				return
			continue
		if not _awaiting_player_order(b, actor):
			continue
		waiting.append(actor)
	waiting.sort_custom(func(a: SagaUnit, other: SagaUnit) -> bool:
		var left := a.position.distance_squared_to(destination)
		var right := other.position.distance_squared_to(destination)
		return a.entity_id < other.entity_id if left == right else left < right)
	for actor in waiting:
		var path: PackedVector2Array = b.map.find_path(actor.position, destination, actor.faction, actor.movement_profile)
		if path.is_empty() or path[-1].distance_to(destination) > float(action.reach) \
				or not b.map._segment_open(path[-1], destination, actor.movement_profile):
			continue
		var group := [actor]
		b._stamp_manual(group)
		actor.order_move(destination)
		b._stamp_mission_move(group, destination)
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%s前往解缚旗标。", Localize.text(actor.display_name)))
		return
	b.mission.set_feedback("当前没有待令友军。可停止一名友军，再下令解缚。" if waiting.is_empty() \
		else "暂时走不到解缚旗标。请清开道路或手动改道。")

func _can_order_bailong(b) -> bool:
	return not b.hud.touch_ui and not meeting and _bailong_party().all(active)

func _update_bailong_order(b) -> void:
	var button: Button = b.mission.find_level_button("jiang_send_bailong")
	if not _can_order_bailong(b):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
		return
	if button == null:
		button = b.mission.add_level_button("jiang_send_bailong", "送获救者去白龙庙",
			"派宋江、戴宗前往白龙庙与张顺、张横汇合。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()

func _order_bailong(b) -> void:
	if not _can_order_bailong(b) or not b._gameplay_rng_issue.is_empty():
		return
	var center: Vector2 = b.map.cell_to_world(BAILONG)
	if _enemy_near(b, center, BAILONG_RADIUS, true):
		b.mission.set_feedback("白龙庙附近有官军。请先清开会合处，或手动改道。")
		return
	var issued := 0
	for actor: SagaUnit in [song_freed, dai_freed]:
		if not active(actor) or actor.garrisoned or _at_bailong(b, actor):
			continue
		var cell := BAILONG + (Vector2i(-1, 0) if actor == song_freed else Vector2i(0, 1))
		var destination: Vector2 = b.map.cell_to_world(cell)
		var path: PackedVector2Array = b.map.find_path(actor.position, destination, actor.faction, actor.movement_profile)
		if path.is_empty() or path[-1].distance_to(center) >= BAILONG_RADIUS:
			continue
		b._stamp_manual([actor])
		actor.order_move(destination)
		issued += 1
	if issued == 0:
		b.mission.set_feedback("获救者已在白龙庙附近或暂不可达。")
		return
	Sfx.play("order")
	b.mission.set_feedback(Localize.format_text("已派%d名获救者前往白龙庙会合。", issued))

func _can_order_boarding(b) -> bool:
	return not b.hud.touch_ui and (active(song_freed) or active(dai_freed))

func _update_boarding_button(b) -> void:
	var button: Button = b.mission.find_level_button("jiang_board_rescued")
	if not _can_order_boarding(b):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
		return
	if button == null:
		button = b.mission.add_level_button("jiang_board_rescued", "送获救者直奔码头",
			"让仍在岸上的宋江、戴宗直行前往江边码头，入安全区即自动登船。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()

func _order_rescued_boarding(b) -> void:
	if not _can_order_boarding(b) or not b._gameplay_rng_issue.is_empty():
		return
	var dock_w: Vector2 = b.map.cell_to_world(DOCK)
	if _enemy_near(b, dock_w, BOARDING_THREAT_RADIUS, true):
		b.center_camera_cell(DOCK)
		b.mission.set_feedback("码头附近有官军，请先清开江岸再护送登船。")
		return
	var issued := 0
	for actor: SagaUnit in [song_freed, dai_freed]:
		if not active(actor):
			continue
		var offset := Vector2i(-1, 0) if actor == song_freed else Vector2i(1, 0)
		var destination: Vector2 = b.map.cell_to_world(DOCK + offset)
		var path: PackedVector2Array = b.map.find_path(actor.position, destination, actor.faction, actor.movement_profile)
		if path.is_empty():
			destination = dock_w
			path = b.map.find_path(actor.position, destination, actor.faction, actor.movement_profile)
		if path.is_empty():
			continue
		b._stamp_manual([actor])
		actor.order_move(destination)
		issued += 1
	if issued > 0:
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%d名获救者直奔码头，进入安全区即自动登船。", issued))
	else:
		b.mission.set_feedback("通往码头的道路暂被阻断，请先清开官军或手动改道。")

func _update_dock_guidance(b) -> void:
	var roster := _dock_roster(b)
	if not is_instance_valid(_shore_select_button):
		_shore_select_button = b.mission.find_level_button("jiang_select_rearguard")
		if _shore_select_button == null:
			_shore_select_button = b.mission.add_level_button("jiang_select_rearguard", "选中 · 岸上好汉",
				"选中仍在岸上的具名好汉，方便断后或撤回码头。")
	var members := _selectable_shore_party(roster.ashore)
	_shore_select_button.disabled = members.is_empty()
	if _rescued_pair_aboard() and not b.hud.touch_ui:
		var button: Button = b.mission.find_level_button("jiang_return_rearguard")
		if button == null and not members.is_empty():
			button = b.mission.add_level_button("jiang_return_rearguard", "一键收队 · 召回岸上好汉",
				"召回仍在岸上的全部好汉回码头自动登船，收齐即自动凯旋。")
			button.get_parent().move_child(button, 0)
			b.mission.reveal_primary_level_button()
		if button != null:
			button.disabled = members.is_empty()
		var objective := "宋江、戴宗已登船。可一键召回岸上好汉自动凯旋，或直接开船通关。"
		if b.mission.objective != objective:
			b.mission.set_objective(objective)
	var names := PackedStringArray()
	for ally in roster.ashore:
		names.append(Localize.text(ally.display_name))
	if names.is_empty():
		b.mission.set_guidance(Localize.format_text("码头收队 · 好汉已登船%d/6，离队%d。", [roster.aboard, roster.lost]))
	else:
		b.mission.set_guidance(Localize.format_text("码头收队 · 好汉已登船%d/6，离队%d。仍在岸上：%s。", [roster.aboard, roster.lost, ", ".join(names)]))

func _awaiting_player_order(b, actor: SagaUnit) -> bool:
	return actor != b.mission._actor and actor._state == SagaUnit.ST_IDLE and not actor._hold_order_active \
		and not actor._patrolling and actor._target == null and actor._queue.is_empty() and not actor._action_queue_busy() \
		and not actor.mission_order_active and actor.mission_order_arrival_t <= 0.0

func _order_shore_return(b) -> void:
	if not _rescued_pair_aboard() or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var dock: Vector2 = b.map.cell_to_world(DOCK)
	var pending: Array = _selectable_shore_party(_dock_roster(b).ashore)
	if pending.is_empty():
		b.mission.set_feedback("在队好汉均已登船。")
		return
	if _enemy_near(b, dock, BOARDING_THREAT_RADIUS, true):
		b.center_camera_cell(DOCK)
		b.mission.set_feedback("码头还有官军，先清开登船点再收队。")
		return
	var targets: Array = b._formation_targets(pending, dock, 28.0)
	b._stamp_manual(pending)
	for i in range(pending.size()):
		var target: Vector2 = targets[i]
		if target.distance_to(dock) >= DOCK_BOARDING_RADIUS:
			target = dock
		pending[i].order_move(target)
	b.select_members(pending, false)
	Sfx.play("order")
	b.mission.set_feedback(Localize.format_text("已召回%d名岸上好汉直奔码头自动登船。", [pending.size()]))

func _finish(b) -> void:
	if victory or b.phase != b.Phase.FIGHT:
		return
	if not _rescued_pair_aboard():
		return
	victory = true
	if _dock_roster(b).aboard == NAMED.size():
		b.mission.mark("jiangzhou_named_survive", "六名具名好汉均已活着登船脱险！")
	b.mission.mark("all_embarked", "宋江、戴宗活着登船，梁山救援队乘风离岸。")
	b.win("宋江、戴宗活着登船，众好汉护着二人扬帆离江州，往梁山而去。")

func recheck_mission_state(b) -> void:
	if b == null or b.phase != b.Phase.FIGHT or victory:
		return
	if not meeting and _bailong_party().all(func(u): return _at_bailong(b, u)):
		meeting = true
		b.mission.mark("bailong", "宋江、戴宗抵达白龙庙与张顺、张横汇合，快船接应就绪！")
	_tick_auto_embark(b)
	if not victory:
		_update_escort_objective(b)

func _first_rally(b) -> void:
	if not b.mission.has_event(Support.PREFIX + "chao_rally") or b.mission.has_event(Support.SPENT): return
	var west: Array[SagaUnit] = []
	var ordered := false
	for u in b.units:
		if not active(u) or not b.mission.has_event("jiang_west_%d" % u.entity_id): continue
		west.append(u)
		if u.manual_order_active or u.manual_order_t > 0.0: ordered = true
	if not ordered: return
	b.mission.events[Support.SPENT] = true
	for u in west: u.apply_move_boost(1.18, 7.0)
	b.msg("晁盖：还照黄泥冈那般分头行事，西街的人先跟我来！", 5.0)


func process(b, delta: float) -> void:
	elapsed += delta
	_produce(b, delta)
	if not b._gameplay_rng_issue.is_empty():
		return
	if first_rescued and not pursuit_sent:
		pursuit_left -= delta
		_update_pursuit_report(b)
	_pursuit_tick(b, delta)
	if not b._gameplay_rng_issue.is_empty():
		return
	if not execution_halted:
		exec_left = maxf(0.0, exec_left - delta)
		if executioners.all(func(u): return not active(u)):
			execution_halted = true
			b.mission.mark("execution_halted", "两名刽子手均已倒下，行刑中断！")
			b.mission.set_title("救人 · 并行解缚")
			var rescue_prompt := "行刑已停！可同时派两名友军并行解缚宋江与戴宗。"
			b.mission.set_objective(rescue_prompt)
			for rec in [["free_song", -1, "好汉 · 救下宋江"], ["free_dai", 1, "好汉 · 救下戴宗"]]:
				b.mission.add_action(rec[0], rec[2], SCAFFOLD + Vector2i(rec[1], 1), RESCUERS, 0.9, 136, 22)
				b.mission.set_action_parallel(rec[0], true)
			_update_rescue_controls(b)
		elif exec_left <= 0.0:
			b.lose("行刑限时已到，两名刽子手未被全部打倒。下次可抢先取西街补给补兵，并善用英雄1级主动技集火刽子手。")
			return
	strategy_t -= delta
	if strategy_t > 0.0:
		return
	strategy_t = 0.25
	_first_rally(b)
	if not _can_continue_rescue(b):
		b.lose("救援队已覆没，接应营也无法再补兵。下次请善用英雄技能并夺取补给棚钱粮。")
		return
	if not alarm:
		_update_ambush_button(b)
		for u in b.units:
			if active(u) and u.faction == 0 and not u.is_building and is_instance_valid(u._target) and u._target.faction == 1:
				_uprising(b, u)
				break
	if first_rescued and not pursuit_sent:
		if pursuit_left <= 0.0:
			pursuit_sent = true
			pursuit_wave = 1
			pursuit_wave_t = WAVE2_INTERVAL
			pursuit_wave_warned = false
			b.mission.mark("jiangzhou_rear_pursuit", "北门第一波骑步追兵已出动，主力直扑西巷！可留精锐断后或改道南巷。")
			_pursuit_tick(b, 0.0)
	if not meeting and _bailong_party().all(func(u): return _at_bailong(b, u)):
		meeting = true
		b.mission.mark("bailong", "宋江、戴宗抵达白龙庙与张顺、张横汇合，快船接应就绪！")
	_tick_escort_follow(b)
	_tick_bailong_greeting(b)
	_tick_auto_embark(b)
	if not victory:
		_update_escort_objective(b)

func activate_mission_button(b, button_id: String) -> void:
	if button_id == SELECT_AMBUSH_BUTTON:
		_select_ambush_pair(b)
		return
	if RESCUE_ORDERS.has(button_id):
		_order_rescue(b, RESCUE_ORDERS[button_id][0])
		return
	if button_id == "jiang_depart":
		_finish(b)
		return
	if button_id == "jiang_bailong_meeting":
		_view_bailong(b)
		return
	if button_id == "jiang_send_bailong":
		_order_bailong(b)
		return
	if button_id == "jiang_board_rescued":
		_order_rescued_boarding(b)
		return
	if not rally:
		return
	if button_id == "jiang_return_rearguard":
		_order_shore_return(b)
		return
	if button_id == "jiang_select_rearguard":
		var members := _selectable_shore_party(_dock_roster(b).ashore)
		if members.is_empty():
			b.mission.set_feedback("当前没有可选的岸上好汉。")
			return
		b.select_members(members, false)
		b.mission.set_feedback(Localize.format_text("已选中%d名岸上好汉。", [members.size()]))
		return
	if button_id != "jiang_find_rearguard":
		return
	var ally: SagaUnit = _dock_roster(b).farthest
	if not active(ally):
		b.center_camera_cell(DOCK)
		b.mission.set_feedback("在队好汉均已登船。")
		return
	b.center_camera_cell(b.map.world_to_cell(ally.position))
	b.mission.set_feedback(Localize.format_text("已定位岸上的%s，可召回码头自动登船。", Localize.text(ally.display_name)))

func on_unit_resolved(b, u, outcome: String) -> void:
	if outcome == "retreated" and u == _named_hero(u.key):
		_mark_absent(b, u)


func _mark_absent(b, u) -> void:
	b.mission.mark("jiangzhou_named_lost", Localize.text(u.display_name) + Localize.text("负伤离队，仍可护送宋江、戴宗撤离。"))
	b.mission.miss_story_goal("named_survive", "已有好汉负伤离队。")
	if u.key in ["zhang_shun", "zhang_heng"] and not meeting:
		b.mission.miss_story_goal("bailong_meeting", "接应人手不足，直接护送二人到码头。")
		_update_escort_objective(b)
		b.mission.set_feedback("接应人手不足，直接护送二人到码头。", 6.0)


func on_unit_died(b, u) -> void:
	if u == _report_guard() and _report_open(b.mission):
		if b.mission.mark(REPORT_CUT, "报信官差已被拦下！北门追兵推迟12秒出动，趁机护送撤离。"):
			pursuit_left += REPORT_DELAY
	if u == song_bound or u == song_freed or u == dai_bound or u == dai_freed:
		b.lose(Localize.text(u.display_name) + Localize.text("遇害，营救失败。下次请先清开追兵或留精锐断后。"))
		return
	if not alarm and u.faction == 1 and living(u._killer) and u._killer.faction == 0:
		_uprising(b, u._killer)
	if u == post:
		b.mission.mark("jiangzhou_post_destroyed", "东街巡防营已拆，敌方不再从东街增兵。")
	if u == _named_hero(u.key):
		_mark_absent(b, u)

func unit_tactical_hint(b, actor) -> String:
	if b.mission != null and active(actor) and actor == _report_guard() and _report_open(b.mission):
		return Localize.text("报信官差 · 拦下可推迟追兵12秒")
	if not active(actor) or actor not in [song_freed, dai_freed] or b.mission == null:
		return ""
	if _enemy_near(b, b.map.cell_to_world(DOCK), BOARDING_THREAT_RADIUS, true):
		return Localize.text("码头附近有官军，先清开江岸再护送进圈自动登船。")
	return Localize.text("无法作战，会自动跟随护卫；进入江边码头安全区即自动登船。")

func campaign_debrief(mission) -> Array[Dictionary]:
	var roster := _dock_roster(mission.battle)
	var rows: Array[Dictionary] = [
		{"source": "白龙庙 · %s · 取得补给 %d/2 · 北门追兵 %d/3波", "args": [
			"已会合" if meeting else "未会合", cache_taken.count(true), pursuit_wave]},
		{"source": "登船 · 宋江 %s · 戴宗 %s", "args": [
			_boarding_result(song_bound, song_freed, mission.has_event("free_song")),
			_boarding_result(dai_bound, dai_freed, mission.has_event("free_dai"))]},
		{"source": "同行好汉 · 登船 %d/6 · 离队 %d", "args": [roster.aboard, roster.lost]},
	]
	if mission.has_event(REPORT_CUT):
		rows.append({"source": "北哨报信 · 已拦截，推迟追兵12秒"})
	elif mission.has_event(REPORT_DELIVERED):
		rows.append({"source": "北哨报信 · 追兵主力往西巷"})
	elif mission.has_event(REPORT_CLOSED):
		rows.append({"source": "北哨报信 · 拦截时机已过"})
	return rows

func _boarding_result(bound: SagaUnit, freed: SagaUnit, is_freed: bool) -> String:
	var person := freed if is_freed else bound
	if not living(person):
		return "阵亡"
	if not is_freed:
		return "尚未解缚"
	return "已登船" if person.story_outcome == "embarked" else "尚未登船"

func top_status(_b) -> String:
	var situation := Localize.format_text("行刑剩余%d秒", ceili(exec_left))
	if execution_halted:
		situation = Localize.text("并行解缚，准备撤离")
	if first_rescued:
		if pursuit_sent:
			situation = Localize.format_text("追兵第%d/3波压进", pursuit_wave)
		else:
			situation = Localize.format_text("追兵%d秒后出动", maxi(0, ceili(pursuit_left)))
		if is_instance_valid(_b) and _b.mission != null and _report_open(_b.mission):
			situation = Localize.format_text("报信中 · 追兵%d秒", maxi(0, ceili(pursuit_left)))
	var boarded := 0
	for u in [song_freed, dai_freed]:
		if living(u) and u.story_outcome == "embarked":
			boarded += 1
	if boarded == 2:
		situation = Localize.text("二人已登船 · 收队即自动凯旋")
	return Localize.format_text("江州 · %s · 补给%d/2 · 登船%d/2", [situation, cache_taken.count(true), boarded])
