extends "res://scripts/levels/level1_huangnigang.gd"
## 第 2 幕《智取生辰纲》重塑版：
## 零死等开局、三级疑心（40起疑/80盘查临界+吴用话术消疑）、并行酒计、
## 一键并行装运 + 38秒药效渐退杨志醒转追击、强夺线朴实兵器主动技。
const Transport = preload("res://scripts/huangnigang_transport.gd")
const LOAD_REST_CELLS: Array[Vector2i] = [
	Vector2i(25, 18), Vector2i(27, 18), Vector2i(29, 18), Vector2i(31, 18),
	Vector2i(25, 20), Vector2i(27, 20), Vector2i(29, 20), Vector2i(25, 19),
	Vector2i(27, 17), Vector2i(29, 17), Vector2i(31, 17),
]
# 全部 7 车交付点紧贴西冈口 (6,20)，最大距约 101px，彻底消除旧版第 7 车落在撤离圈外的偏差。
const CART_EXIT_CELLS: Array[Vector2i] = [
	Vector2i(5, 17), Vector2i(7, 18), Vector2i(5, 19), Vector2i(7, 20),
	Vector2i(5, 21), Vector2i(7, 22), Vector2i(5, 23),
]
const BAI_SHORT_ENTRY := Vector2i(35, 26)
const WU_STATION := Vector2i(23, 23)
const BAI_STATION := Vector2i(24, 24)
const TRIBUTE_ART := "tribute_load_alpha_20260906"
const LOADED_RELAY_REACH := 84.0
const TAKE_MARKER_REACH := 32.0
const AUTO_PICKUP_R := 88.0
const AUTO_LOAD_R := 112.0
const AUTO_DELIVER_R := 96.0
const WAKE_DURATION := 38.0
const INSPECT_GRACE := 4.5
const DECOY_COOLDOWN := 10.0
const DECOY_REDUCE := 30.0
const REST_LIMIT := 120.0
const WUYONG_DECOY := "hg_wuyong_decoy"
const WINE_PAIR := "hg_wine_pair"
const AUTO_HAUL_BTN := "hg_auto_haul"
const SEND_EMPTY_CARTS := "hg_send_empty_carts"
const SEND_LOADED_CARTS := "hg_send_loaded_carts"
const SEND_NORTH_CARTS := "hg_send_north_carts"
const NORTH_CART_TURN := Vector2i(14, 10)
const VIEW_NORTH_CART_TURN := "hg_view_north_carts"
const RALLY_WAITING := "hg_rally_waiting"
const EARLY_WITHDRAW := GATE_W + Vector2i(-3, 0)
const WITHDRAW_RADIUS := 215.0
const WITHDRAW_OBJECTIVE := "七车十一担已经运出！让幸存同伴到西冈口集合即可全身凯旋；若要先行收队，可右键西冈口西侧收队旗标。"

static var _transport_phrase_names: Dictionary[String, String] = {}
static var _transport_phrase_catalog := 0

var team_t := 0.0
var distraction_serial := -1
var controls_generation := -1
var victory := false
var depart_requested := false
var empty_cargo: Dictionary = {} # Cart index -> actor moving the original, still empty cart.
var inspect_left := 0.0
var decoy_cd := 0.0
var wake_left := 0.0
var stuck_check_t := 0.0
var wake_warned := false
var wake_triggered := false
var auto_haul := false


func subtitle() -> String:
	return "黄泥冈 · 巧施酒计或破局强夺"


func auto_start_after_intro() -> bool:
	return true


func compact_mission_panel() -> bool:
	return true


func hero_start_rank() -> int:
	return 1


func allows_checkpoint_save(b) -> bool:
	if victory or b.phase != b.Phase.FIGHT:
		return false
	if _living_companions().is_empty():
		return false
	for bundle in bundles:
		if not is_instance_valid(bundle) or bundle.hp <= 0.0:
			return false
	return true


func story_contract_version() -> int:
	return 3


func campaign_core_goal() -> String:
	return "巧施酒计或破局强夺，将七车十一担生辰纲推出西冈口并收拢同行好汉。"


func campaign_story_goals() -> Array:
	var goals := super.campaign_story_goals()
	goals[1].label = "白胜卖酒，刘唐试酒引目，吴用与白胜配合下药"
	return goals


func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "chao_gai",
		"partner_key": "wu_yong",
		"role_tag": "智取潜伏 · 巧施酒计 / 破局强夺",
		"core_goal": campaign_core_goal(),
		"threat": "杨志戒心极重，商客逼近押队将逐级触发疑心（40起疑 / 80盘查临界）；可退回松阴或以吴用话术消疑。酒计得手后药效约持续 38 秒，杨志将挣扎醒转追击，须并行装车抢运并择机断后。",
		"fail_condition": "纲担被毁，或七星全部负伤离队，无法再运走剩余财物。",
		"skills": ["chao_rally", "liu_tang_w", "ruan_xiaowu_q", "ruan_xiaoqi_q"],
	}


func apply_overrides(defs: Dictionary, abilities: Dictionary) -> void:
	super.apply_overrides(defs, abilities)
	# 校准阮氏三雄数值（消除旧版阮小五 300/30/110 超标），恢复朴实近战兵器主动技与光环，绝无仙侠召唤。
	defs["chao_gai"]["hp"] = 340
	defs["chao_gai"]["atk"] = 22
	defs["chao_gai"]["aura"] = "atk"
	defs["chao_gai"]["aura_r"] = 185
	defs["chao_gai"]["aura_p"] = 1.24
	defs["chao_gai"]["ability"] = "chao_rally"
	defs["chao_gai"]["abilities"] = ["chao_rally"]

	defs["wu_yong"]["hp"] = 195
	defs["wu_yong"]["atk"] = 15
	defs["wu_yong"]["range"] = 26
	defs["wu_yong"]["ranged"] = false
	defs["wu_yong"]["aura"] = "speed"
	defs["wu_yong"]["aura_r"] = 190
	defs["wu_yong"]["aura_p"] = 1.15
	defs["wu_yong"]["ability"] = "wu_yong_e"
	defs["wu_yong"]["abilities"] = ["wu_yong_e"]

	defs["gongsun_sheng"]["hp"] = 205
	defs["gongsun_sheng"]["atk"] = 15
	defs["gongsun_sheng"]["range"] = 26
	defs["gongsun_sheng"]["ranged"] = false
	defs["gongsun_sheng"]["aura"] = "speed"
	defs["gongsun_sheng"]["aura_r"] = 175
	defs["gongsun_sheng"]["aura_p"] = 1.12
	defs["gongsun_sheng"]["ability"] = "ruan_xiaowu_w"
	defs["gongsun_sheng"]["abilities"] = ["ruan_xiaowu_w"]

	defs["liu_tang"]["hp"] = 260
	defs["liu_tang"]["atk"] = 24
	defs["liu_tang"]["ability"] = "liu_tang_q"
	defs["liu_tang"]["abilities"] = ["liu_tang_q", "liu_tang_w", "liu_tang_e", "liu_tang_r"]

	defs["ruan_xiaoer"]["hp"] = 225
	defs["ruan_xiaoer"]["atk"] = 19
	defs["ruan_xiaoer"]["cd"] = 0.88
	defs["ruan_xiaoer"]["speed"] = 88
	defs["ruan_xiaoer"]["hero"] = true
	defs["ruan_xiaoer"]["ability"] = "ruan_xiaowu_q"
	defs["ruan_xiaoer"]["abilities"] = ["ruan_xiaowu_q", "ruan_xiaowu_w"]

	defs["ruan_xiaowu"]["hp"] = 235
	defs["ruan_xiaowu"]["atk"] = 20
	defs["ruan_xiaowu"]["cd"] = 0.86
	defs["ruan_xiaowu"]["speed"] = 90
	defs["ruan_xiaowu"]["hero"] = true
	defs["ruan_xiaowu"]["ability"] = "ruan_xiaowu_q"
	defs["ruan_xiaowu"]["abilities"] = ["ruan_xiaowu_q", "ruan_xiaowu_w", "ruan_xiaowu_e"]

	defs["ruan_xiaoqi"]["hp"] = 230
	defs["ruan_xiaoqi"]["atk"] = 19
	defs["ruan_xiaoqi"]["cd"] = 0.90
	defs["ruan_xiaoqi"]["speed"] = 88
	defs["ruan_xiaoqi"]["hero"] = true
	defs["ruan_xiaoqi"]["ability"] = "ruan_xiaoqi_q"
	defs["ruan_xiaoqi"]["abilities"] = ["ruan_xiaoqi_q", "ruan_xiaoqi_w", "ruan_xiaoqi_e"]

	defs["bai_sheng"]["hp"] = 135
	defs["bai_sheng"]["atk"] = 11
	defs["bai_sheng"]["speed"] = 98
	defs["bai_sheng"]["ability"] = "bai_sheng_e"
	defs["bai_sheng"]["abilities"] = ["bai_sheng_e"]

	# 强夺线保持杨志硬实力与押队压迫感，让“智取”真正划算、“强夺”考验技能与集火。
	defs["yang_zhi"]["hp"] = 380
	defs["yang_zhi"]["atk"] = 22
	defs["yang_zhi"]["cd"] = 0.84
	defs["yang_zhi"]["speed"] = 88
	defs["yang_zhi"]["ability"] = "yang_zhi_q"
	defs["yang_zhi"]["abilities"] = ["yang_zhi_q", "yang_zhi_e"]
	defs["yu_hou"]["hp"] = 92
	defs["yu_hou"]["atk"] = 11
	defs["jun_han"]["hp"] = 68
	defs["jun_han"]["atk"] = 8
	defs["lao_duguan"]["hp"] = 65
	defs["lao_duguan"]["atk"] = 4

	defs["treasure_cart"]["campaign_object"] = TRIBUTE_ART
	var merchants := SEVEN + ["bai_sheng"]
	for key in merchants:
		defs[key]["campaign_tribute_object"] = TRIBUTE_ART

	_register_transport_phrases(_transport_names(defs))


## The loading view can prepare the same canonical phrases before attaching
## the battle. Runtime overrides still use the resolved unit names.
static func prepare_entry_transport_phrases(launch_active: Callable) -> bool:
	var defs := Defs.UNITS.duplicate(true)
	Defs.apply_content_pack(defs, {})
	var names := _transport_names(defs)
	if _transport_phrases_ready(names):
		return launch_active.call()
	if not await Localize.prepare_fixed_phrase_languages(launch_active):
		return false
	var registered := true
	for group in _transport_phrase_groups(names):
		await RenderingServer.frame_post_draw
		if not launch_active.call():
			return false
		if not _register_transport_phrase_group(group):
			registered = false
	if registered:
		_remember_transport_phrases(names)
	return launch_active.call()


static func _transport_names(defs: Dictionary) -> Dictionary[String, String]:
	var names: Dictionary[String, String] = {}
	for key: String in SEVEN + ["bai_sheng"]:
		names[key] = "阮小二" if key == "ruan_xiaoer" and not defs.has(key) else String(defs[key].name)
	return names


static func _transport_phrases_ready(names: Dictionary[String, String]) -> bool:
	return _transport_phrase_catalog == Localize.get_instance_id() and _transport_phrase_names == names


static func _remember_transport_phrases(names: Dictionary[String, String]) -> void:
	_transport_phrase_catalog = Localize.get_instance_id()
	_transport_phrase_names = names


static func _register_transport_phrases(names: Dictionary[String, String]) -> void:
	if _transport_phrases_ready(names):
		return
	var registered := true
	for group in _transport_phrase_groups(names):
		if not _register_transport_phrase_group(group):
			registered = false
	if registered:
		_remember_transport_phrases(names)


static func _register_transport_phrase_group(group: Dictionary) -> bool:
	var result := Localize.register_fixed_phrases(group.rows)
	if not result.ok:
		push_error(String(group.error_prefix) + String(result.code))
	return result.ok


static func _transport_phrase_groups(names: Dictionary[String, String]) -> Array[Dictionary]:
	var phrases: Array = []
	var report_phrases: Array = []
	var relay_reports: Array = []
	for key: String in names:
		relay_reports.append({"source": "%s负伤离队，其余七星可接手推车。", "args": [names[key]]})
	for key: String in ["chao_gai", "liu_tang", "wu_yong", "bai_sheng"]:
		phrases.append({"source": "选中 · %s", "args": [names[key]]})
	for index in range(Transport.CART_COUNT):
		report_phrases.append({"source": "第%d车弃枣，装入%d担财物并遮盖。", "args": [index + 1, Transport.weight(index)]})
		for name: String in [names[Transport.owner(index)], "幸存七星"]:
			for verb: String in ["取车", "接手"]:
				phrases.append({"source": "%s · 第%d车（%d担）%s", "args": [name, index + 1, Transport.weight(index), verb]})
		for key: String in SEVEN:
			var actor_name: String = names[key]
			var args: Array = [actor_name, index + 1, Transport.weight(index)]
			phrases.append({"source": "%s · 推第%d车装入%d担", "args": args})
			phrases.append({"source": "%s · 推第%d车（%d担）出冈", "args": args})
			report_phrases.append({"source": "%s接过第%d辆枣车，等你下令推到财物旁。", "args": [actor_name, index + 1]})
			report_phrases.append({"source": "%s推起第%d车，载%d担财物。", "args": args})
			report_phrases.append({"source": "第%d车由%s推出黄泥冈，共载%d担。", "args": [index + 1, actor_name, Transport.weight(index)]})
			relay_reports.append({"source": "%s负伤，第%d辆空车留在原地，其他人可以接手。", "args": [actor_name, index + 1]})
			relay_reports.append({"source": "%s负伤，第%d车（%d担）留在原地，其他人可以接手。", "args": args})
	return [
		{"rows": phrases, "error_prefix": "HG_TRANSPORT_TRANSLATION_"},
		{"rows": report_phrases, "error_prefix": "HG_TRANSPORT_REPORT_TRANSLATION_"},
		{"rows": relay_reports, "error_prefix": "HG_TRANSPORT_RELAY_TRANSLATION_"},
	]


func deploy(b) -> void:
	super.deploy(b)
	if not b._gameplay_rng_issue.is_empty():
		return
	for i in range(bundles.size()):
		var bundle: Unit = bundles[i]
		bundle.remove_meta("campaign_environment_route")
		bundle.art_variant = TRIBUTE_ART
		# 押队已近冈顶东侧，省去旧版 40 秒空等上坡。
		var approach_cell := Vector2i(33 + (i % 4) * 2, 17 + (i / 4) * 2)
		bundle.position = b.map.cell_to_world(approach_cell)
		b.map.sync_render_position(bundle)


func deploy_hint() -> String:
	return "七星已在松阴扮作贩枣客，押队即将歇脚；可智取下药后趁 38 秒药效并行抢运，亦可随时动武破局强夺。"


func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "六月赤日炎炎，黄泥冈松林里，晁盖等七星扮作贩枣客歇脚。东侧山坡上，杨志催着十一名军汉挑着十一担生辰纲喘息上冈。"},
		{"who": "吴用", "key": "wu_yong", "text": "待押队歇下，刘唐应答并试好酒、借争酒引目，我与白胜趁机下药；药倒后立即弃枣装车抢出西冈口，莫等杨志挣扎醒转！"},
	]


func on_start(b) -> void:
	super.on_start(b)
	if not b._gameplay_rng_issue.is_empty():
		return
	preload("res://scripts/campaign_cart_captions.gd").ensure(b)
	for actor in actors:
		if is_instance_valid(actor): actor.defeat_outcome = "retreated"
	team_t = 0.0
	distraction_serial = -1
	controls_generation = -1
	victory = false
	depart_requested = false
	empty_cargo.clear()
	inspect_left = 0.0
	decoy_cd = 0.0
	wake_left = 0.0
	stuck_check_t = 0.0
	wake_warned = false
	wake_triggered = false
	auto_haul = false
	b.mission.mark("place_dates", "七星早已把七辆枣车歇在松阴，分散作乘凉商客。")
	_start_convoy(b)
	b.mission.set_objective("押队正步入松阴歇脚，杨志片刻便来盘问。七星可提前站位，勿逼近押队惹疑；也可随时主动动武强夺。")
	b.mission.enable_scrolling()
	_sync_controls(b)


func _start_convoy(b) -> void:
	st = MARCH
	b.mission.begin("convoy", "押队上冈 · 松阴歇脚", "杨志和押担人正踏上冈顶歇凉，片刻便会前来盘问。人物可随时预走位，逼近押队会累积疑心。")
	convoy_entry_t = 0.0
	for i in range(15):
		_spawn_convoy_member_at_crest(b, i)
		if not b._gameplay_rng_issue.is_empty():
			return
	b.mission.mark("convoy_entered", "杨志、十一名军汉、两个虞候和老都管已全部踏上冈顶东侧。")
	b.msg("赤日当空，军汉们喘息着走近松阴，即将放下纲担歇脚。", 4.0)


func _spawn_convoy_member_at_crest(b, index: int) -> void:
	if convoy.size() > index or b.phase == b.Phase.END:
		return
	var key: String = "yang_zhi" if index == 0 else ("jun_han" if index <= 11 else ("yu_hou" if index <= 13 else "lao_duguan"))
	var spawn_cell := Vector2i(33 + (index % 4) * 2, 16 + (index / 4) * 2)
	var u: Unit = b.spawn_at(key, Unit.FACTION_GUAN, spawn_cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	convoy.append(u)
	if index == 0:
		yang = u
	u.passive = not force_started
	u.stance = Unit.STANCE_AGGRO if force_started else Unit.STANCE_PASSIVE
	u.defeat_outcome = "subdued"
	if force_started:
		u.order_amove(b.map.cell_to_world(SHADE))
	else:
		u.order_move(b.map.cell_to_world(_convoy_rest_cell(index)), false, 78.0)


func _convoy_entry_tick(_b, _delta: float) -> void:
	# 15 名押队成员已在开局紧贴冈顶列阵入场，无需再按 0.85s 逐个生成空等。
	pass


func _march_tick(b, delta: float) -> void:
	if st != MARCH:
		return
	var cargo_arrived := _convoy_cargo_tick(b, delta)
	if not b.mission.has_event("convoy_rested"):
		var all_parked := convoy.size() == 15
		for i in range(convoy.size()):
			var guard: Variant = convoy[i]
			if not is_instance_valid(guard) or guard.hp <= 0.0 or guard.story_outcome != "":
				all_parked = false
				continue
			var destination: Vector2 = b.map.cell_to_world(_convoy_rest_cell(i))
			if _at(b, guard, _convoy_rest_cell(i), 20.0):
				if guard._state == Unit.ST_MOVE:
					guard.order_stop()
			else:
				all_parked = false
				if guard._state == Unit.ST_IDLE:
					guard.order_move(destination, false, 78.0)
		if not all_parked or not cargo_arrived:
			return
		b.mission.mark("convoy_rested", "押担人歇在松阴，老都管劝杨志暂缓赶路。")
		b.mission.set_title("松阴歇脚 · 杨志起疑查看")
		b.mission.set_objective("押队已歇担，杨志正走向枣车盘问。让刘唐在应答处从容答话，其余人守在松阴莫露破绽。")
		b.msg("军汉：热得实在走不动了！杨志忽见对面松阴七辆枣车，提朴刀走来盘问。", 4.5)
		convoy_entry_t = 0.6
		return
	convoy_entry_t = maxf(0.0, convoy_entry_t - delta)
	if convoy_entry_t > 0.0:
		return
	st = INQUIRY
	if is_instance_valid(yang):
		yang.order_move(b.map.cell_to_world(INSPECT))
	b.mission.set_title("杨志盘问 · 刘唐应对")
	b.mission.set_objective("杨志走近枣车盘问来历。让刘唐到应答标记从容答话；若疑心升高，可撤回松阴或点【吴用 · 借话消疑】。")
	b.mission.add_action("answer_yang", "刘唐 · 当面应答杨志", ANSWER, ["liu_tang"], 0.8, 52.0)


func on_mission_action(b, action_id: String, actor) -> void:
	if action_id.begins_with("force_load_"):
		var parts := action_id.split("_")
		if parts.size() == 4 and parts[2].is_valid_int():
			_load_tribute_cart(b, action_id, actor, int(parts[2]))
		_sync_controls(b)
		return
	match action_id:
		"place_dates":
			if st not in [MARCH, INQUIRY] or actor.key != "chao_gai":
				return
			_place_jujube_carts(b)
			b.mission.mark("dates_checked", "晁盖照看已有的枣车，仍作歇脚商客。")
		"answer_yang":
			if st != INQUIRY:
				return
			if not b.mission.has_event("yang_inquired") or not _at(b, yang, INSPECT, 72.0):
				_retry_action(b, action_id, "杨志正走向枣车，稍候片刻再当面答话。")
				return
			if not _identity_ready(b):
				_retry_action(b, action_id, "疑心已超过 40！先让露馅同伴回松阴或用吴用话术消疑，再应答杨志。")
				return
			b.mission.mark("merchant_identity_confirmed", "刘唐答说七人从濠州贩枣往东京，邀看枣货；杨志查过小车，退回歇凉。")
			st = ARRIVAL
			if is_instance_valid(yang):
				yang.order_move(b.map.cell_to_world(Vector2i(28, 21)))
			var bai: Unit = _ensure_bai_short(b, true)
			if bai == null or bai.hp <= 0.0 or bai.story_outcome != "":
				if not b._gameplay_rng_issue.is_empty():
					return
				_begin_force_route(b, "好汉已有伤亡，余众改以强夺接力完成核心目标", true)
				return
			bai.set_meta("carrying_wine", true)
			bai.queue_redraw()
			b.mission.mark("bai_arrived", "盘问已过，坡下响起山歌，白胜挑着两桶酒快步入松阴。")
			b.mission.begin("wine_arrival", "山歌近冈 · 白胜挑酒入场", "白胜正从东侧近坡快步挑酒入松阴落担；刘唐与吴用可趁隙就近走位，避开押队警戒。")
			b.mission.add_action("bring_wine", "白胜 · 挑酒落担", WINE_UNLOAD, ["bai_sheng"], 0.6, 48.0)
			bai.order_move(b.map.cell_to_world(WINE_UNLOAD), false)
			bai_arrival_serial = bai._order_serial
			bai_arrival_auto = true
			bai_unload_t = 0.0
		"taste_wine":
			if st != WINE or wine_step != "trial":
				return
			if not _identity_ready(b):
				_retry_action(b, action_id, "疑心超过 40，押队正盯着这边！先撤回松阴或用吴用话术消疑，再试甲桶好酒。")
				return
			clean_trial = true
			b.mission.mark("taste_wine", "刘唐领头饮甲桶好酒，押队见众商客安然无事，顿时口渴难耐。")
			_set_sign(good_sign, "甲桶 · 已试好酒")
			_begin_team_setup(b, false)
		"distract_yang":
			if st != WINE or wine_step != "attention" or not clean_trial:
				return
			if not _attention_valid(b) or not _identity_ready(b):
				_retry_action(b, action_id, "刘唐需站在押队看得见的争酒位，且疑心低于 40。")
				return
			wine_step = "cooperate"
			attention_left = 25.0
			team_t = 0.0
			distraction_serial = actor._order_serial
			if is_instance_valid(yang): yang._face_dir(actor.position-yang.position, true)
			b.mission.mark("distract_yang", "刘唐佯讨半瓢乙桶酒引住押队目光！快让吴用与白胜靠到乙桶旁完成下药。")
		"withdraw_now":
			if st == WITHDRAW and delivered == Transport.LOAD_COUNT and _delivered_cart_indices(b).size() == Transport.CART_COUNT \
					and _mission_action_done(b, action_id) and _at(b, actor, b.mission.actions[action_id].cell, 72.0):
				depart_requested = true
		_:
			super.on_mission_action(b, action_id, actor)
			if not b._gameplay_rng_issue.is_empty():
				return
	_sync_controls(b)


func _ensure_bai_short(b, keep_passive: bool) -> Unit:
	var bai: Unit = null
	for candidate in actors:
		if is_instance_valid(candidate) and candidate.key == "bai_sheng":
			bai = candidate
			break
	if not is_instance_valid(bai):
		bai = b.find_unit("bai_sheng")
	if not is_instance_valid(bai):
		if b.mission.has_event("bai_entered"):
			return null
		bai = b.spawn_at("bai_sheng", Unit.FACTION_LIANG, BAI_SHORT_ENTRY)
		if bai == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return null
		bai.defeat_outcome = "retreated"
		actors.append(bai)
		b.mission.mark("bai_entered", "白胜挑着两桶酒从东侧近坡走上黄泥冈。")
	if bai.hp <= 0.0 or bai.story_outcome != "":
		return bai
	bai.passive = keep_passive
	bai.stance = Unit.STANCE_PASSIVE if keep_passive else Unit.STANCE_AGGRO
	return bai


func _bai_arrival_tick(b, delta: float) -> void:
	if not bai_arrival_auto:
		return
	var bai: Unit = b.find_unit("bai_sheng")
	if not is_instance_valid(bai) or bai.hp <= 0.0 or bai.story_outcome != "" or bai.is_captive or bai.garrisoned:
		bai_arrival_auto = false
		bai_unload_t = 0.0
		return
	if bai.manual_order_active or bai.manual_order_t > 0.0 or bai._order_serial != bai_arrival_serial:
		bai_arrival_auto = false
		bai_unload_t = 0.0
		return
	if not _at(b, bai, WINE_UNLOAD, 48.0):
		bai_unload_t = 0.0
		return
	bai_unload_t += delta
	if bai_unload_t >= 0.5:
		_unload_wine(b, bai)


func _begin_wine_trial(b, _retry: bool) -> void:
	wine_step = "trial"
	clean_trial = false
	scoop_prepared = false
	attention_left = 0.0
	team_t = 0.0
	_set_sign(good_sign, "甲桶 · 先试好酒")
	_set_sign(sale_sign, "乙桶 · 吴用与白胜下药处")
	b.mission.begin("wine_trial", "酒计第一步 · 试饮甲桶好酒", "让刘唐先试甲桶好酒给押队看；同时可用【选中 · 吴用与白胜】提前把两人带到乙桶旁就位。")
	b.mission.add_action("taste_wine", "刘唐 · 试甲桶好酒", GOOD_WINE, ["liu_tang"], 0.8, 48.0)
	_restore_cover_actions(b)


func _begin_team_setup(b, retry: bool) -> void:
	wine_step = "attention"
	attention_left = 0.0
	team_t = 0.0
	scoop_prepared = false
	b.mission.begin("wine_team_retry" if retry else "wine_team", "重找争酒时机" if retry else "酒计第二步 · 争酒引目下药", "先让吴用与白胜站到乙桶旁，再令刘唐右键争酒旗标引住押队目光（25秒窗口）；两人在桶旁配合 2.2 秒即药倒押队！")
	b.mission.add_action("distract_yang", "刘唐 · 争酒引住目光", DISTRACT, ["liu_tang"], 0.6, 52.0)
	_restore_cover_actions(b)


func _restore_cover_actions(b) -> void:
	for u in actors:
		if is_instance_valid(u) and u.hp > 0.0 and not u.get_meta("merchant_disguise", true):
			b.mission.add_action("return_" + u.key, Localize.text(u.display_name) + Localize.text(" · 回枣车收敛"), _cover_cell(u.key), [u.key], 0.6, 48.0)


func _reset_wine_attempt(b, reason: String) -> void:
	if sale_drugged or drug_done:
		return
	attention_missed = true
	b.mission.mark("missed_attention", "配合中断，保留已试过的好酒，另找争酒时机。")
	_begin_team_setup(b, true)
	b.msg(reason + Localize.text(" 好酒不用重试，重新引目即可。"), 4.5)


func _team_ready(b) -> bool:
	return _at(b, b.find_unit("wu_yong"), SALE_WINE, 82.0) \
		and _at(b, b.find_unit("bai_sheng"), SALE_WINE, 82.0) \
		and _identity_ready(b)


func _find_suspicious(b) -> Array[String]:
	var found: Array[String] = super._find_suspicious(b)
	if st not in [INQUIRY, ARRIVAL, WINE]:
		return found
	# 允许执行正常剧情动线的人物在合规区域走动而不误判疑心。
	var routes := [["wu_yong", SHADE, WU_STATION], ["liu_tang", ANSWER, GOOD_WINE], ["liu_tang", GOOD_WINE, DISTRACT], ["bai_sheng", WINE_UNLOAD, BAI_STATION]]
	for route in routes:
		var u = b.find_unit(route[0])
		if not is_instance_valid(u):
			continue
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(u.position, b.map.cell_to_world(route[1]), b.map.cell_to_world(route[2]))
		if u.position.distance_to(nearest) <= 60.0:
			found.erase(route[0])
	return found


func _watch_direction(b) -> Vector2:
	var aim: Vector2 = b.map.cell_to_world(SHADE)
	if wine_step == "cooperate" and attention_left > 0.0:
		var liu = b.find_unit("liu_tang")
		if is_instance_valid(liu): aim = liu.position
	elif decoy_cd > DECOY_COOLDOWN - 3.0:
		var speaker = b.find_unit("wu_yong")
		if is_instance_valid(speaker): aim = speaker.position
	elif inspect_left > 0.0 and not suspicious_keys.is_empty():
		var subject = b.find_unit(suspicious_keys[0])
		if is_instance_valid(subject): aim = subject.position
	var look := yang.position.direction_to(aim)
	return Vector2.LEFT if look.is_zero_approx() else look


func _in_yang_view(b) -> bool:
	if not is_instance_valid(yang): return true
	var look := _watch_direction(b)
	for key in suspicious_keys:
		var actor = b.find_unit(key)
		if not is_instance_valid(actor): continue
		var distance: float = actor.position.distance_to(yang.position)
		if distance < 70.0: return true
		if distance < 176.0 and look.dot(yang.position.direction_to(actor.position)) > 0.5: return true
	return false


func draw_tactical_overlay(b, canvas: Node2D) -> void:
	if b.phase != b.Phase.FIGHT or not is_instance_valid(yang) or not b.is_visible_world(yang.position): return
	var origin: Vector2 = b.to_screen(yang.position)
	if st in [INQUIRY, ARRIVAL, WINE] and not force_started and not drug_done:
		var look := _watch_direction(b)
		var points := PackedVector2Array([origin])
		for i in 17:
			var dir := look.rotated(lerpf(-PI/3, PI/3, float(i)/16.0))
			points.append(b.to_screen(yang.position + dir*176.0))
		var tint := Color("ffd17d") if inspect_left <= 0.0 else Color("fd6540")
		canvas.draw_colored_polygon(points,Color(tint,0.11))
		var close := PackedVector2Array()
		for i in 33:
			close.append(b.to_screen(yang.position + Vector2.RIGHT.rotated(TAU*i/32.0)*70.0))
		canvas.draw_polyline(close,Color(tint,0.42),1.3,true)
		canvas.draw_polyline(points.slice(1),Color(tint,0.73),1.8,true)
		canvas.draw_line(origin, b.to_screen(yang.position+look*45.0), tint,2.0,true)
	elif drug_done and wake_warned and not wake_triggered and wake_left > 0.0:
		var tint := Color("ed9654") if wake_left>3 else Color("ff5b42")
		canvas.draw_arc(origin,33,-PI/2,-PI/2+TAU*wake_left/10.0,32,tint,3.0,true)
		var pulse := 3.0*sin(wake_left*7.0)
		var tip := origin+Vector2(0,-44+pulse)
		canvas.draw_polyline(PackedVector2Array([tip+Vector2(-6,6),tip,tip+Vector2(6,6)]),tint,2.0,true)


func _suspicion_tick(b, delta: float) -> void:
	decoy_cd = maxf(0.0, decoy_cd - delta)
	suspicious_keys = _find_suspicious(b)
	if suspicious_keys.is_empty():
		var returning_outside: bool = b.mission.active_action_id.begins_with("return_") \
			and is_instance_valid(b.mission._actor) \
			and b.mission._actor.position.distance_to(b.map.cell_to_world(SHADE)) > 152.0
		if not returning_outside:
			exposure = maxf(0.0, exposure - 28.0 * delta)
		# 人物回到松阴安全区后自动恢复伪装，减少机械点旗负担。
		for u in actors:
			if is_instance_valid(u) and u.hp > 0.0 and not u.get_meta("merchant_disguise", true):
				if u.position.distance_to(b.map.cell_to_world(SHADE)) <= 152.0 or _at(b, u, _cover_cell(u.key), 56.0):
					u.set_meta("merchant_disguise", true)
					cover_restored = true
					_retire_transport_action(b, "return_" + u.key, "")
		if suspicion_seen and cover_restored and exposure <= 0.0 and _identity_ready(b):
			b.mission.mark("suspicion_recovered", "露破绽的同伴已退回松阴，杨志疑心平复；酒计可以继续。")
	else:
		# A legitimate role interaction never enters suspicious_keys. The
		# escort still notices movement outside Yang's direct line of sight.
		exposure = minf(100.0, exposure + (20.0 if _in_yang_view(b) else 12.0) * delta)
		var names: Array[String] = []
		for key in suspicious_keys:
			var u = b.find_unit(key)
			if not is_instance_valid(u):
				continue
			u.set_meta("merchant_disguise", false)
			names.append(u.display_name)
			var action_id := "return_" + key
			if not b.mission.actions.has(action_id):
				b.mission.add_action(action_id, Localize.text(u.display_name) + Localize.text(" · 退回松阴收敛"), _cover_cell(key), [key], 0.6, 48.0)
			elif b.mission.actions[action_id].done:
				_retry_action(b, action_id, "")
		if not suspicion_seen:
			suspicion_seen = true
			b.mission.mark("suspicion_raised", "有人逼近押队，杨志起疑！撤回松阴或以吴用话术消疑。")
		if exposure >= 40.0 and exposure < 80.0:
			b.mission.set_objective(Localize.format_text("%s逼近押队，疑心 %d/100（起疑）！请撤回松阴或点击【吴用 · 借话消疑】。", ["、".join(names), ceili(exposure)]))

	# 三级疑心：80-100 盘查临界（4.5 秒补救窗，不瞬间强败！）
	if exposure >= 80.0:
		if inspect_left <= 0.0:
			inspect_left = INSPECT_GRACE
			b.msg("杨志已起疑盘查（剩 5 秒）！速将露馅同伴撤回松阴，或点【吴用 · 借话消疑】化解！", 4.5)
		else:
			inspect_left = maxf(0.0, inspect_left - delta)
		b.mission.set_objective(Localize.format_text("盘查临界（剩 %d 秒）！疑心 %d/100，速退回松阴或以吴用话术压低疑心，否则转为强夺！", [ceili(inspect_left), ceili(exposure)]))
		if inspect_left <= 0.0:
			b.mission.mark("exposed", "杨志盘查识破贩枣客破绽，挥刀喝止众人，拒酒迎战！")
			_begin_force_route(b, "盘查识破身份，押队迎战！七星拔刀强夺生辰纲！", false)
			return
	elif inspect_left > 0.0:
		inspect_left = 0.0
		b.msg("疑心压回 80 以下，杨志暂罢盘查。", 3.0)

	if is_instance_valid(suspicion_sign) and is_instance_valid(yang):
		suspicion_sign.show()
		suspicion_sign.position = yang.position
		b.map.sync_render_position(suspicion_sign)
		var tier_tag := "镇定"
		var tint := Color(0.74, 0.85, 0.50)
		if exposure >= 80.0:
			tier_tag = Localize.format_text("盘查 %d秒", ceili(inspect_left))
			tint = Color(0.98, 0.36, 0.28)
		elif exposure >= 40.0:
			tier_tag = "起疑"
			tint = Color(0.96, 0.72, 0.36)
		suspicion_sign.tint = tint
		_set_sign(suspicion_sign, Localize.format_text("杨志疑心 %d/100 · %s", [ceili(exposure), Localize.text(tier_tag)]))


func _trigger_wuyong_decoy(b) -> void:
	if st not in [INQUIRY, ARRIVAL, WINE] or force_started or drug_done:
		return
	var wu: Unit = b.find_unit("wu_yong")
	if not is_instance_valid(wu) or wu.hp <= 0.0 or wu.story_outcome != "":
		b.mission.set_feedback("吴用当前无法搭话消疑。")
		return
	if decoy_cd > 0.0:
		b.mission.set_feedback(Localize.format_text("吴用话术尚需 %d 秒冷却。", ceili(decoy_cd)))
		return
	if exposure <= 0.0 and suspicious_keys.is_empty():
		b.mission.set_feedback("杨志眼下并无起疑，无需话术遮掩。")
		return
	decoy_cd = DECOY_COOLDOWN
	exposure = maxf(0.0, exposure - DECOY_REDUCE)
	if exposure < 80.0:
		inspect_left = 0.0
	Sfx.play("order")
	b.mission.mark("wuyong_decoy_used", "吴用摇扇漫谈东京枣价，顺势替同伴打圆场，杨志疑心顿减。")
	b.msg(Localize.format_text("吴用巧言遮掩，杨志疑心降至 %d/100！", ceili(exposure)), 3.5)


func _wine_team_tick(b, delta: float) -> void:
	var liu = b.find_unit("liu_tang")
	if not _attention_valid(b) or liu._order_serial != distraction_serial or liu.manual_order_active:
		_reset_wine_attempt(b, "刘唐已停止争酒或离开位置。")
		return
	attention_left = maxf(0.0, attention_left - delta)
	if attention_left <= 0.0:
		_reset_wine_attempt(b, "争酒窗口已过。")
		return
	if not _team_ready(b):
		team_t = 0.0
		b.mission.set_status(Localize.format_text("引目还剩 %d 秒：吴用%s，白胜%s（需靠到乙桶旁、疑心低于40）。", [
			ceili(attention_left),
			"到位" if _at(b, b.find_unit("wu_yong"), SALE_WINE, 82.0) else "未到",
			"到位" if _at(b, b.find_unit("bai_sheng"), SALE_WINE, 82.0) else "未到",
		]))
		return
	team_t += delta
	b.mission.set_status(Localize.format_text("刘唐引目，吴用借瓢下药、白胜夺回 · %d%%", mini(100, int(team_t / 2.2 * 100))))
	if team_t < 2.2:
		return
	scoop_prepared = true
	sale_drugged = true
	drug_done = true
	attention_left = 0.0
	inspect_left = 0.0
	wine_step = "done"
	b.mission.mark("drug_scoop", "吴用在乙桶旁以藏药的瓢佯作舀酒。")
	b.mission.mark("reclaim_scoop", "白胜当场夺瓢倾回；押队看过试酒与争酒，彻底放下戒心。")
	for guard in convoy:
		if is_instance_valid(guard) and guard.hp > 0.0:
			guard.resolve_story("unconscious")
	b.mission.mark("drugged", "白胜售酒，十五名押送者饮下药酒，软倒松阴！")
	for sign_node in field_signs:
		if is_instance_valid(sign_node):
			sign_node.hide()
	wake_left = WAKE_DURATION
	wake_warned = false
	wake_triggered = false
	st = CARRY
	auto_haul = true
	_begin_cargo_choice(b)
	_dispatch_auto_haul(b)
	b.msg("十五名押送者麻倒松阴！七星立即并行弃枣装车，趁 38 秒药效推往西冈口！", 5.0)


func _begin_cargo_choice(b) -> void:
	cargo_plan = "free"
	b.mission.begin(
		"cargo",
		"药倒抢运 · 趁 38 秒药效出冈",
		"七星正并行取枣车、装十一担财物并推往西冈口！你可随时手动改道北坡，或在药力渐退时分人断后掩护。"
	)
	for index in range(Transport.CART_COUNT):
		_add_force_take(b, index)


func _wake_tick(b, delta: float) -> void:
	if not drug_done or wake_triggered or b.phase == b.Phase.END:
		return
	if st not in [CARRY, WITHDRAW]:
		return
	wake_left = maxf(0.0, wake_left - delta)
	if wake_left <= 10.0 and not wake_warned:
		wake_warned = true
		b.msg("药力将退（剩 10 秒）！杨志正在挣扎起身，加快推车出西冈口或备好断后！", 4.5)
	if wake_left > 0.0:
		return
	wake_triggered = true
	var woke := 0
	var woke_porters := 0
	for guard in convoy:
		if not is_instance_valid(guard) or guard.hp <= 0.0 or guard.story_outcome != "unconscious":
			continue
		# 原著杨志只喝半瓢最先挣扎起身，连同两名虞候与五名酒浅的军汉追赶；其余醉倒最深的军汉与老都管仍软卧松阴。
		var can_wake: bool = guard.key in ["yang_zhi", "yu_hou"]
		if not can_wake and guard.key == "jun_han" and woke_porters < 5:
			can_wake = true
			woke_porters += 1
		if not can_wake:
			continue
		guard.story_outcome = ""
		guard.passive = false
		guard.stance = Unit.STANCE_AGGRO
		guard.atk = maxf(2.0, roundf(guard.atk * 0.65))
		guard.apply_slow(0.65, 14.0)
		guard.queue_redraw()
		guard.order_amove(b.map.cell_to_world(GATE_W))
		woke += 1
	for actor in actors:
		if is_instance_valid(actor) and actor.hp > 0.0 and actor.story_outcome == "":
			actor.passive = false
			actor.stance = Unit.STANCE_AGGRO
	if woke > 0:
		b.mission.mark("convoy_woke", "药力渐退，杨志与残余押送者挣扎起身追向西冈口！")
		b.msg("杨志强撑药力挣扎起身追来！不交火直奔西冈口仍可保【无伤酒计】印，也可断后护车！", 5.5)


func _force_take_label(b, index: int) -> String:
	var responsible = b.find_unit(Transport.owner(index))
	var owner_alive: bool = is_instance_valid(responsible) and responsible.hp > 0.0 and responsible.story_outcome == ""
	var name: String = String(b._defs[Transport.owner(index)].name) if owner_alive else "幸存七星"
	var verb: String = "接手" if bool(cargo_ready.get(index, false)) else "取车"
	return Localize.format_text("%s · 第%d车（%d担）%s", [name, index + 1, Transport.weight(index), verb])


func _add_force_take(b, index: int) -> void:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or _cargo_was_delivered(b, index) or cargo.has(index) or empty_cargo.has(index):
		return
	if not is_instance_valid(bundles[index]) or not b.units.has(bundles[index]):
		return
	var allowed: Array = _transport_candidates(b, index)
	if allowed.is_empty():
		allowed.append(NO_FORCE_CARRIER)
	var loaded: bool = bool(cargo_ready.get(index, false))
	var cell: Vector2i = _bundle_claim_cell(b, index) if loaded else _empty_cart_claim_cell(b, index)
	b.mission.add_action("force_take_%d_%d" % [index, int(force_attempts.get(index, 0))], _force_take_label(b, index), cell, allowed, 0.4, TAKE_MARKER_REACH)


func _add_load_action(b, index: int, actor) -> void:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or not is_instance_valid(actor):
		return
	b.mission.add_action(
		"force_load_%d_%d" % [index, int(force_attempts.get(index, 0))],
		Localize.format_text("%s · 推第%d车装入%d担", [actor.display_name, index + 1, Transport.weight(index)]),
		_bundle_claim_cell(b, index),
		[actor.key],
		0.4,
		56.0
	)


func _add_force_deliver(b, index: int, actor) -> void:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or not is_instance_valid(actor):
		return
	b.mission.add_action(
		"force_deliver_%d_%d" % [index, int(force_attempts.get(index, 0))],
		Localize.format_text("%s · 推第%d车（%d担）出冈", [actor.display_name, index + 1, Transport.weight(index)]),
		_cart_destination(index),
		[actor.key],
		0.4,
		72.0
	)


func _transport_action_arrived(b, action_id: String, actor) -> bool:
	if not _mission_action_done(b, action_id):
		return false
	var action: Dictionary = b.mission.actions[action_id]
	var reach: float = float(action.reach) + clampf(float(action.get("settle_margin", 0.0)), 0.0, 16.0) + 12.0
	if _at(b, actor, action.cell, reach):
		return true
	_retry_action(b, action_id, Localize.format_text("%s离开办理范围；请重新下令到目标标记。", actor.display_name))
	return false


func _claim_empty_cart(b, index: int, actor) -> bool:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or _cargo_was_delivered(b, index) or cargo.has(index) or empty_cargo.has(index) or bool(cargo_ready.get(index, false)):
		return false
	if not is_instance_valid(actor) or b.phase == b.Phase.END or actor not in actors or not b.units.has(actor):
		return false
	if actor.hp <= 0.0 or actor.story_outcome != "" or actor.has_meta("carrying_tribute") or actor.has_meta("pushing_empty_tribute"):
		return false
	if actor.key not in _transport_candidates(b, index):
		return false
	if index >= jujube_carts.size() or not is_instance_valid(jujube_carts[index]):
		return false
	var attempt: int = int(force_attempts.get(index, 0))
	_retire_transport_action(b, "force_take_%d_%d" % [index, attempt], "")
	empty_cargo[index] = actor
	actor.set_meta("pushing_empty_tribute", index)
	actor.apply_slow(0.84, 999.0)
	actor.queue_redraw()
	_set_force_carrier_eligible(b, actor.key, false)
	b.mission.mark(
		"empty_cart_taken_%d_%d" % [index, attempt],
		Localize.format_text("%s接过第%d辆枣车，等你下令推到财物旁。", [actor.display_name, index + 1])
	)
	_add_load_action(b, index, actor)
	if auto_haul and not actor.manual_order_active and is_instance_valid(bundles[index]):
		actor.order_move(b.map.cell_to_world(b.map.nearest_open(b.map.world_to_cell(bundles[index].position), "land")))
	return true


func _claim_loaded_relay(b, index: int, actor) -> bool:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or _cargo_was_delivered(b, index) or cargo.has(index) or empty_cargo.has(index) or not bool(cargo_ready.get(index, false)):
		return false
	if not is_instance_valid(actor) or b.phase == b.Phase.END or actor not in actors or not b.units.has(actor):
		return false
	if actor.hp <= 0.0 or actor.story_outcome != "" or actor.has_meta("carrying_tribute") or actor.has_meta("pushing_empty_tribute"):
		return false
	if actor.key not in _transport_candidates(b, index):
		return false
	if index >= bundles.size() or not is_instance_valid(bundles[index]) or not b.units.has(bundles[index]):
		return false
	var attempt: int = int(force_attempts.get(index, 0))
	_retire_transport_action(b, "force_take_%d_%d" % [index, attempt], "")
	_pick_up_bundle(b, bundles[index])
	_assign_loaded_cart(b, index, actor)
	if auto_haul and not actor.manual_order_active:
		actor.order_move(b.map.cell_to_world(_cart_destination(index)))
	return true


func _complete_load_cart(b, index: int, actor) -> bool:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or not is_instance_valid(actor):
		return false
	if b.phase == b.Phase.END or not b.units.has(actor) or actor not in actors or actor.key not in SEVEN:
		return false
	if not empty_cargo.has(index) or empty_cargo[index] != actor or actor.get_meta("pushing_empty_tribute", -1) != index:
		return false
	if actor.has_meta("carrying_tribute") or cargo_ready.has(index) or cargo.has(index) or _cargo_was_delivered(b, index):
		return false
	if index >= jujube_carts.size() or not is_instance_valid(jujube_carts[index]):
		return false
	for load_index in Transport.loads(index):
		if load_index >= bundles.size() or not is_instance_valid(bundles[load_index]) or bundles[load_index].hp <= 0.0 or not b.units.has(bundles[load_index]):
			return false
	var attempt: int = int(force_attempts.get(index, 0))
	_retire_transport_action(b, "force_load_%d_%d" % [index, attempt], "")
	var date_cart = jujube_carts[index]
	var anchor := _empty_cart_anchor(actor)
	if actor.map.is_open_world(anchor, "land"):
		date_cart.position = anchor
		b.map.sync_render_position(date_cart)
	for load_index in Transport.loads(index):
		_pick_up_bundle(b, bundles[load_index])
	cargo_ready[index] = true
	empty_cargo.erase(index)
	actor.remove_meta("pushing_empty_tribute")
	date_cart.hide()
	b.show_campaign_environment_art(id(), "jujube_load", "jujube_load", date_cart.position, 54.0, -1.0)
	b.mission.mark("dates_discarded_%d" % index, Localize.format_text("第%d车弃枣，装入%d担财物并遮盖。", [index + 1, Transport.weight(index)]))
	_assign_loaded_cart(b, index, actor)
	if auto_haul and not actor.manual_order_active:
		actor.order_move(b.map.cell_to_world(_cart_destination(index)))
	return true


func _complete_deliver_cart(b, index: int, actor) -> bool:
	if st not in [CARRY, FORCE] or not Transport.is_cart(index) or _cargo_was_delivered(b, index):
		return false
	if b.phase == b.Phase.END or not is_instance_valid(actor) or actor not in actors or actor.key not in SEVEN:
		return false
	if not cargo.has(index) or cargo[index] != actor or actor.get_meta("carrying_tribute", -1) != index:
		return false
	if not bool(cargo_ready.get(index, false)) or index >= bundles.size() or not is_instance_valid(bundles[index]) or bundles[index].hp <= 0.0:
		return false
	var attempt: int = int(force_attempts.get(index, 0))
	_retire_transport_action(b, "force_deliver_%d_%d" % [index, attempt], "")
	var placed := preload("res://scripts/campaign_tribute_cart_visual.gd").place_from_carrier(bundles[index], actor)
	if not placed:
		bundles[index].position = b.map.cell_to_world(_cart_destination(index))
	actor.remove_meta("carrying_tribute")
	actor.queue_redraw()
	actor.apply_slow(1.0, 0.0)
	bundles[index].faction = Unit.FACTION_LIANG
	_put_down_bundle(b, bundles[index])
	cargo.erase(index)
	delivered += Transport.weight(index)
	_set_force_carrier_eligible(b, actor.key, true)
	b.mission.mark("force_delivered_%d" % index, Localize.format_text("第%d车由%s推出黄泥冈，共载%d担。", [index + 1, Localize.text(actor.display_name), Transport.weight(index)]))
	if delivered == Transport.LOAD_COUNT and _delivered_cart_indices(b).size() == Transport.CART_COUNT:
		_begin_free_withdraw(b)
	return true


func _force_take_cargo(b, action_id: String, actor, index: int) -> void:
	if action_id != "force_take_%d_%d" % [index, int(force_attempts.get(index, 0))]:
		return
	if not _transport_action_arrived(b, action_id, actor):
		return
	if actor.has_meta("carrying_tribute") or actor.has_meta("pushing_empty_tribute") or actor.key not in _transport_candidates(b, index):
		_retry_action(b, action_id, "请由此车的七星同伴接手；一人不能同时推两辆车。")
		return
	if not bool(cargo_ready.get(index, false)):
		if index >= jujube_carts.size() or not is_instance_valid(jujube_carts[index]):
			return
		if actor.position.distance_to(jujube_carts[index].position) > AUTO_PICKUP_R + 12.0:
			_retry_action(b, action_id, "先走到枣车旁，再接手推车。")
			return
		_claim_empty_cart(b, index, actor)
		return
	if index >= bundles.size() or not is_instance_valid(bundles[index]) or not b.units.has(bundles[index]):
		return
	if actor.position.distance_to(bundles[index].position) > LOADED_RELAY_REACH + 12.0 or not b.map._segment_open(actor.position, bundles[index].position, "land"):
		_retry_action(b, action_id, "")
		b.mission.set_feedback("前往掉落货车旁，从同一侧接手推车。")
		return
	_claim_loaded_relay(b, index, actor)


func _load_tribute_cart(b, action_id: String, actor, index: int) -> void:
	if action_id != "force_load_%d_%d" % [index, int(force_attempts.get(index, 0))]:
		return
	if not _transport_action_arrived(b, action_id, actor):
		return
	_complete_load_cart(b, index, actor)


func _assign_loaded_cart(b, index: int, actor) -> void:
	cargo[index] = actor
	actor.set_meta("carrying_tribute", index)
	preload("res://scripts/campaign_tribute_cart_visual.gd").receive_wheel_phase(bundles[index], actor)
	actor.queue_redraw()
	bundles[index].display_name = "第%d车·%d担" % [index + 1, Transport.weight(index)]
	_set_force_carrier_eligible(b, actor.key, false)
	actor.apply_slow(0.84, 999.0)
	b.mission.mark("force_taken_%d_%d" % [index, int(force_attempts.get(index, 0))], Localize.format_text("%s推起第%d车，载%d担财物。", [actor.display_name, index + 1, Transport.weight(index)]))
	_add_force_deliver(b, index, actor)


func _force_deliver_cargo(b, action_id: String, actor, index: int) -> void:
	if action_id != "force_deliver_%d_%d" % [index, int(force_attempts.get(index, 0))]:
		return
	if not _transport_action_arrived(b, action_id, actor):
		return
	_complete_deliver_cart(b, index, actor)


func _auto_transport_tick(b, delta: float) -> void:
	if st not in [CARRY, FORCE] or b.phase == b.Phase.END:
		return
	# 1. 近身自动衔接（无论玩家手操还是自动并行，靠拢即自动取车/装货/不可逆交付，消除 21 次串行点旗！）
	var exit_x: float = b.map.cell_to_world(Vector2i(8, 20)).x
	for index in range(Transport.CART_COUNT):
		if _cargo_was_delivered(b, index):
			continue
		if cargo.has(index):
			var carrier = cargo[index]
			if is_instance_valid(carrier) and carrier.hp > 0.0 and carrier.story_outcome == "":
				var dest: Vector2 = b.map.cell_to_world(_cart_destination(index))
				if carrier.position.distance_to(dest) <= AUTO_DELIVER_R or carrier.position.x <= exit_x:
					_complete_deliver_cart(b, index, carrier)
					if st == WITHDRAW or victory:
						return
			continue
		if empty_cargo.has(index):
			var pusher = empty_cargo[index]
			if is_instance_valid(pusher) and pusher.hp > 0.0 and pusher.story_outcome == "" and is_instance_valid(bundles[index]):
				if pusher.position.distance_to(bundles[index].position) <= AUTO_LOAD_R:
					_complete_load_cart(b, index, pusher)
			continue
		var candidates := _transport_candidates(b, index)
		var loaded: bool = bool(cargo_ready.get(index, false))
		var target_pos: Vector2 = bundles[index].position if (loaded and is_instance_valid(bundles[index])) else (jujube_carts[index].position if (index < jujube_carts.size() and is_instance_valid(jujube_carts[index])) else Vector2.ZERO)
		if target_pos == Vector2.ZERO:
			continue
		var reach := LOADED_RELAY_REACH if loaded else AUTO_PICKUP_R
		for key in candidates:
			var actor = b.find_unit(key)
			if is_instance_valid(actor) and actor.hp > 0.0 and actor.story_outcome == "" and not actor.has_meta("carrying_tribute") and not actor.has_meta("pushing_empty_tribute"):
				if actor.position.distance_to(target_pos) <= reach:
					if loaded:
						_claim_loaded_relay(b, index, actor)
					else:
						_claim_empty_cart(b, index, actor)
					break

	# 2. 并行自动调度（不覆盖玩家手动指令；每 1.2s 自检卡滞并重寻路）
	if not auto_haul:
		return
	stuck_check_t += delta
	if stuck_check_t < 1.0:
		return
	stuck_check_t = 0.0
	_dispatch_auto_haul(b)


func _dispatch_auto_haul(b) -> void:
	if st not in [CARRY, FORCE] or b.phase == b.Phase.END:
		return
	for index in range(Transport.CART_COUNT):
		if _cargo_was_delivered(b, index):
			continue
		if cargo.has(index):
			var carrier = cargo[index]
			if is_instance_valid(carrier) and _awaiting_transport_order(carrier):
				carrier.order_move(b.map.cell_to_world(_cart_destination(index)))
			continue
		if empty_cargo.has(index):
			var pusher = empty_cargo[index]
			if is_instance_valid(pusher) and _awaiting_transport_order(pusher) and is_instance_valid(bundles[index]):
				pusher.order_move(b.map.cell_to_world(b.map.nearest_open(b.map.world_to_cell(bundles[index].position), "land")))
			continue
		var candidates := _transport_candidates(b, index)
		for key in candidates:
			var actor = b.find_unit(key)
			if is_instance_valid(actor) and _awaiting_transport_order(actor):
				var cell: Vector2i = _bundle_claim_cell(b, index) if bool(cargo_ready.get(index, false)) else _empty_cart_claim_cell(b, index)
				actor.order_move(b.map.cell_to_world(cell))
				break
	# 白胜同行撤往西冈口（不占车位）
	var bai = b.find_unit("bai_sheng")
	if is_instance_valid(bai) and bai.hp > 0.0 and bai.story_outcome == "" and _awaiting_transport_order(bai):
		if bai.position.distance_to(b.map.cell_to_world(GATE_W)) > WITHDRAW_RADIUS * 0.85:
			bai.order_move(b.map.cell_to_world(GATE_W + Vector2i(1, 0)))


func _begin_free_withdraw(b) -> void:
	if st == WITHDRAW:
		return
	st = WITHDRAW
	b.mission.begin("withdraw", "七车十一担已到 · 收拢同行人", WITHDRAW_OBJECTIVE)
	b.mission.add_action("withdraw_now", "先行收队 · 未到者不计全员生还", EARLY_WITHDRAW, [], 0.6, 68.0)
	# 自动呼唤待令同伴汇向西冈口；若全员已在圈内则当帧即胜！
	var exit_point: Vector2 = b.map.cell_to_world(GATE_W)
	for actor in _waiting_companions(exit_point):
		if _awaiting_transport_order(actor):
			actor.order_move(exit_point)
	_withdraw_tick(b)


func refresh_restored_withdrawal(b) -> void:
	_add_north_route_locator(b)
	if st != WITHDRAW or not b.mission.actions.has("withdraw_now"):
		return
	var action: Dictionary = b.mission.actions.withdraw_now
	if action.cell != GATE_W or action.done or b.mission.active_action_id == "withdraw_now":
		return
	for actor in _living_companions():
		if actor.mission_order_token > 0 and (actor.mission_order_active or actor.mission_order_arrival_t > 0.0) \
				and b.mission._nearest_clicked_action(actor.mission_order_target) == "withdraw_now":
			return
	action.cell = EARLY_WITHDRAW
	action.marker.position = b.map.cell_to_world(EARLY_WITHDRAW)
	b.map.sync_render_position(action.marker)
	b.mission.set_objective(WITHDRAW_OBJECTIVE)
	if controls_generation == b.mission._generation:
		_add_waiting_button(b)
	else:
		_sync_controls(b)


func _add_waiting_button(b) -> void:
	b.mission.add_level_button("hg_waiting", "选中 · 未到西冈口", "选中尚未到西冈口的幸存同伴。右键西冈口集合。")


func _living_companions() -> Array:
	return actors.filter(func(u): return is_instance_valid(u) and u.hp > 0.0 and u.story_outcome == "")


func _companions_at_exit(b, living: Array) -> int:
	var exit_point: Vector2 = b.map.cell_to_world(GATE_W)
	var arrived := 0
	for actor in living:
		if _at_withdrawal(actor, exit_point):
			arrived += 1
	return arrived


func _waiting_companions(exit_point: Vector2) -> Array:
	return _living_companions().filter(func(actor): return not _at_withdrawal(actor, exit_point))


func _at_withdrawal(actor, exit_point: Vector2) -> bool:
	return actor.position.distance_to(exit_point) <= WITHDRAW_RADIUS


func _withdraw_tick(b) -> void:
	if victory or b.phase == b.Phase.END:
		return
	refresh_restored_withdrawal(b)
	if auto_haul:
		var exit_point: Vector2 = b.map.cell_to_world(GATE_W)
		for actor in _waiting_companions(exit_point):
			if _awaiting_transport_order(actor):
				actor.order_move(exit_point)
	var living := _living_companions()
	var all_out := not living.is_empty() and _companions_at_exit(b, living) == living.size()
	if delivered != Transport.LOAD_COUNT or _delivered_cart_indices(b).size() != Transport.CART_COUNT or living.is_empty() or not (all_out or depart_requested):
		return
	if all_out and living.size() == 8:
		b.mission.mark("huangnigang_all_safe", "七星推七辆江州车带走十一担财物，与白胜一同全身出冈。")
	else:
		_story_miss(b, "all_safe", "有同伴负伤离队。" if living.size() < 8 else "先行收队，未等全员到达西冈口。")
	victory = true
	b.mission.mark("escaped", "七辆江州车载十一担生辰纲出冈。")
	b.win("七星与白胜巧施酒计，智取七车十一担生辰纲出黄泥冈！" if drug_done else "好汉杀退押队，强夺七车十一担生辰纲出黄泥冈！")


func on_unit_resolved(b, u, outcome: String) -> void:
	if u in actors and outcome == "retreated":
		_leave_convoy(b, u)
		return
	super.on_unit_resolved(b, u, outcome)


func _leave_convoy(b, u) -> void:
	# Relinquish the original cart before recomputing eligible relays.
	# Neither loading nor losing its carrier changes the delivered weight.
	_drop_empty_cart(b, u)
	_drop_carried_bundle(b, u)
	if u.has_meta("carrying_wine"): u.remove_meta("carrying_wine")
	var why := Localize.format_text("%s负伤离队，其余七星可接手推车。", [u.display_name])
	b.mission.mark("huangnigang_actor_lost", why)
	_story_miss(b, "all_safe", "有同伴负伤离队。")
	if not drug_done and not force_started:
		_begin_force_route(b, why, true)
		if not b._gameplay_rng_issue.is_empty(): return
	_set_force_carrier_eligible(b, u.key, false)
	if _living_companions().is_empty() or (delivered < Transport.LOAD_COUNT and _available_force_carriers().is_empty() and cargo.is_empty() and empty_cargo.is_empty()):
		b.lose("已无人能接手推车。请留下七星中的一人运送财物。")


func on_unit_died(b, u) -> void:
	if u in bundles:
		b.lose("纲担被毁，十一担生辰纲已不可能全部带出冈。")
		return
	if u in convoy and drug_done:
		if not b.mission.has_event("huangnigang_convoy_hurt"):
			b.mission.mark("huangnigang_convoy_hurt", "醒转追击的押送者在交火中倒下。")
			_story_miss(b, "no_bloodshed", "押送者已有伤亡。")
		return
	if u in actors:
		# Compatibility with an in-progress battle from before retreat outcomes.
		_leave_convoy(b, u)
		return
	super.on_unit_died(b, u)


func process(b, delta: float) -> void:
	preload("res://scripts/campaign_cart_captions.gd").ensure(b)
	_update_empty_cart_positions(b, delta)
	for index in range(jujube_carts.size()):
		if is_instance_valid(jujube_carts[index]):
			jujube_carts[index].visible = not bool(cargo_ready.get(index, false))
	if st == WITHDRAW:
		_wake_tick(b, delta)
		_check_post_wake_hurt(b)
		_withdraw_tick(b)
	else:
		# 替代基类 rest_t > 100 限额，放宽至 120s
		if st in [ARRIVAL, WINE]:
			rest_t += delta
			if rest_t > REST_LIMIT:
				_begin_force_route(b, "歇脚太久，杨志拒绝再等；七星拔刀强夺纲担！", false)
				if not b._gameplay_rng_issue.is_empty():
					return
		var saved_rest := rest_t
		if st in [ARRIVAL, WINE]:
			rest_t = minf(rest_t, 99.0)
		super.process(b, delta)
		rest_t = saved_rest
		if not b._gameplay_rng_issue.is_empty():
			return
		if st == WINE and wine_step == "cooperate":
			_wine_team_tick(b, delta)
		elif st in [CARRY, FORCE]:
			_wake_tick(b, delta)
			_check_post_wake_hurt(b)
			_auto_transport_tick(b, delta)
	_sync_controls(b)


func _check_post_wake_hurt(b) -> void:
	if not drug_done or not wake_triggered or b.mission.has_event("huangnigang_convoy_hurt"):
		return
	for guard in convoy:
		if is_instance_valid(guard) and (guard.hp < guard.max_hp - 0.5 or guard.story_outcome == "subdued"):
			b.mission.mark("huangnigang_convoy_hurt", "醒转的押送者在追击交火中负伤。")
			_story_miss(b, "no_bloodshed", "押送者在醒转追击中负伤。")
			break


func _sync_controls(b) -> void:
	if st in [INQUIRY, ARRIVAL, WINE] and b.phase == b.Phase.FIGHT and not b.hud.touch_ui:
		var wu = b.find_unit("wu_yong")
		var can_decoy: bool = is_instance_valid(wu) and wu.hp > 0.0 and wu.story_outcome == "" and decoy_cd <= 0.0 and exposure > 0.0
		_update_transport_button(b, WUYONG_DECOY, can_decoy, "吴用 · 借话消疑", "吴用摇扇搭话替商客遮掩，立即降低 30 点疑心并化解盘查临界（冷却 10 秒）。")
	if st in [CARRY, FORCE] and b.phase == b.Phase.FIGHT and not b.hud.touch_ui:
		_update_transport_button(b, AUTO_HAUL_BTN, true, "全队 · 并行装车出冈", "立即让所有空闲七星并行取车、装货并推向西冈口；随时可手动改道或断后。")
		_update_transport_button(b, SEND_NORTH_CARTS, not cargo.is_empty(), "走北坡 · 货车绕行", "让待令货车绕走北坡避开追兵再去西冈口。途中随时可停下或改道。")
	if st == WITHDRAW and b.phase == b.Phase.FIGHT and not b.hud.touch_ui:
		_update_transport_button(b, RALLY_WAITING, true, "送待令同伴去西冈口", "让尚未到达的待令同伴去西冈口集合。已下令的同伴继续行动。")
	if controls_generation == b.mission._generation:
		return
	controls_generation = b.mission._generation
	var keys: Array = []
	if st in [MARCH, INQUIRY]:
		keys = ["liu_tang", "wu_yong"]
	elif st == ARRIVAL:
		keys = ["bai_sheng", "liu_tang"]
	elif st == WINE:
		keys = ["liu_tang"]
		b.mission.add_level_button(WINE_PAIR, "选中 · 吴用与白胜", "一键同时选中吴用与白胜，右键乙桶即可快速就位配合下药。")
		b.mission.add_map_locator("乙桶 · 下药配合处", SALE_WINE)
	for key in keys:
		var button_id: String = "hg_" + key
		var unit_name: String = String(b._defs[key].name)
		b.mission.add_level_button(button_id, Localize.format_text("选中 · %s", unit_name), Localize.text("只选中并定位人物；移动与交互由你下令。"))
	if st == WITHDRAW:
		_add_waiting_button(b)
	b.mission.add_map_locator("西冈口 · 推车退路", GATE_W)
	_add_north_route_locator(b)


func _add_north_route_locator(b) -> void:
	if b.hud.touch_ui or st == WITHDRAW or b.mission.find_level_button(VIEW_NORTH_CART_TURN) != null:
		return
	b.mission.add_level_button(VIEW_NORTH_CART_TURN, "查看 · 北坡绕行", "只定位地图；选人和移动仍由玩家指挥。")


func activate_mission_button(b, button_id: String) -> void:
	if b.phase != b.Phase.FIGHT:
		return
	if button_id == WUYONG_DECOY:
		_trigger_wuyong_decoy(b)
		return
	if button_id == WINE_PAIR:
		var pair: Array = []
		for key in ["wu_yong", "bai_sheng"]:
			var u = b.find_unit(key)
			if is_instance_valid(u) and u.hp > 0.0 and u.story_outcome == "":
				pair.append(u)
		if pair.is_empty():
			return
		b.select_members(pair, false)
		b.center_camera_cell(b.map.world_to_cell(pair[0].position))
		b.mission.set_status("已选中吴用与白胜；右键乙桶站位即可配合下药。")
		return
	if button_id == AUTO_HAUL_BTN:
		if st not in [CARRY, FORCE]:
			return
		auto_haul = true
		stuck_check_t = 0.0
		_dispatch_auto_haul(b)
		Sfx.play("order")
		b.mission.set_feedback("已下令七星并行取车、装货并推向西冈口！")
		return
	if button_id == VIEW_NORTH_CART_TURN:
		b.mission._activate_map_locator("北坡 · 绕行退路", NORTH_CART_TURN)
		return
	if button_id == SEND_EMPTY_CARTS:
		_send_empty_carts(b)
		return
	if button_id in [SEND_LOADED_CARTS, SEND_NORTH_CARTS]:
		_send_loaded_carts(b, button_id == SEND_NORTH_CARTS)
		return
	if button_id == RALLY_WAITING:
		_rally_waiting(b)
		return
	if button_id in ["hg_empty_carts", "hg_loaded_carts"]:
		if st not in [CARRY, FORCE]:
			return
		var members := _transport_group(b, button_id == "hg_loaded_carts")
		if members.is_empty():
			b.mission.set_status(Localize.text("当前没有这类推车同伴；原选区保留。"))
			return
		b.select_members(members, false)
		b.center_camera_cell(b.map.world_to_cell(members[0].position))
		b.mission.set_status(Localize.format_text("已选中%d位推车同伴。", members.size()))
		return
	if button_id == "hg_transport_next":
		if st not in [CARRY, FORCE]:
			return
		var action_id := _selected_transport_action(b)
		if action_id.is_empty():
			b.mission.set_status(Localize.text("请单独选中一位可推车的七星；白胜负责同行。"))
			return
		b.mission.focus_action(action_id)
		return
	if button_id == "hg_waiting":
		if st != WITHDRAW:
			return
		var exit_point: Vector2 = b.map.cell_to_world(GATE_W)
		var waiting := _waiting_companions(exit_point)
		if waiting.is_empty():
			return
		b.select_members(waiting, false)
		b.center_camera_cell(b.map.world_to_cell(waiting[0].position))
		b.mission.set_status("已选中未到同伴；请右键西冈口集合。")
		return
	if button_id == "hg_empty_hands":
		var members := actors.filter(func(u): return is_instance_valid(u) and u.hp > 0.0 and u.story_outcome == "" and (st == WITHDRAW or u.key in SEVEN) and not u.has_meta("carrying_tribute") and not u.has_meta("pushing_empty_tribute"))
		if members.is_empty():
			b.mission.set_status(Localize.text("当前没有可选的空手同伴。"))
			return
		b.select_members(members, false)
		b.center_camera_cell(b.map.world_to_cell(members[0].position))
		b.mission.set_status(Localize.text("已选中空手同伴；请右键下令。"))
		return
	if not button_id.begins_with("hg_"):
		return
	var key := button_id.substr(3)
	if key not in ["chao_gai", "liu_tang", "bai_sheng", "wu_yong"]:
		return
	var u = b.find_unit(key)
	if is_instance_valid(u) and u.hp > 0.0:
		b.select_single(u, false)
		b.center_camera_cell(b.map.world_to_cell(u.position))
		b.mission.set_status(Localize.format_text("已选中%s；请右键目标标记。", [Localize.text(u.display_name)]))
	else:
		b.mission.set_status(Localize.text("该人物当前无法行动。"))


func _rally_waiting(b) -> void:
	if st != WITHDRAW or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var center: Vector2 = b.map.cell_to_world(GATE_W)
	var waiting := _waiting_companions(center).filter(_awaiting_transport_order)
	if waiting.is_empty():
		b.mission.set_feedback("当前没有待令的未到同伴。")
		return
	var targets: Array = b._formation_targets(waiting, center)
	var move_cap: float = b._group_speed_cap(waiting)
	var sent := 0
	for i in range(waiting.size()):
		var actor: Unit = waiting[i]
		var target: Vector2 = targets[i]
		var path: PackedVector2Array = b.map.find_path(actor.position, target, actor.faction, actor.movement_profile)
		if path.is_empty() or path[-1].distance_to(center) > WITHDRAW_RADIUS:
			continue
		b._stamp_manual([actor])
		actor.order_move(target, false, move_cap)
		sent += 1
	if sent > 0:
		Sfx.play("order")
		var message := "已派%d位同伴去西冈口集合。" if sent == waiting.size() else "已派%d位同伴去西冈口集合。其余待令同伴暂时找不到通路。"
		b.mission.set_feedback(Localize.format_text(message, sent))
	else:
		b.mission.set_feedback("待令同伴暂时找不到通往西冈口的路。")


func _transport_group(b, loaded: bool) -> Array:
	var result: Array = []
	var assigned: Dictionary = cargo if loaded else empty_cargo
	var metadata := "carrying_tribute" if loaded else "pushing_empty_tribute"
	var indices: Array = assigned.keys()
	indices.sort()
	for index in indices:
		var actor = assigned[index]
		if is_instance_valid(actor) and actor in actors and actor in b.units and actor.key in SEVEN \
				and actor.hp > 0.0 and actor.story_outcome == "" and actor.get_meta(metadata, -1) == index and actor not in result:
			result.append(actor)
	return result


func _update_transport_button(b, id: String, available: bool, label: String, tooltip: String) -> void:
	var button: Button = b.mission.find_level_button(id)
	if button == null and available:
		button = b.mission.add_level_button(id, label, tooltip)
		var anchor: Button = b.mission.find_level_button(AUTO_HAUL_BTN) if id in [SEND_EMPTY_CARTS, SEND_NORTH_CARTS, SEND_LOADED_CARTS] else null
		var position := anchor.get_index() + 1 if anchor != null else 0
		button.get_parent().move_child(button, position)
		b.mission.reveal_primary_level_button()
	if button != null:
		button.disabled = not available


func _send_empty_carts(b) -> void:
	if st not in [CARRY, FORCE] or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var issued := 0
	for actor: Unit in _transport_group(b, false):
		if not _awaiting_transport_order(actor):
			continue
		var index: int = actor.get_meta("pushing_empty_tribute")
		actor.order_move(b.map.cell_to_world(_bundle_claim_cell(b, index)))
		issued += 1
	if issued > 0:
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%d辆空车去装货。", issued))


func _send_loaded_carts(b, north := false) -> void:
	if st not in [CARRY, FORCE] or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var carriers := _transport_group(b, true)
	if carriers.is_empty():
		b.mission.set_feedback("当前没有可出冈的已装货车辆。")
		return
	var issued := 0
	for actor: Unit in carriers:
		var index: int = actor.get_meta("carrying_tribute")
		var destination: Vector2 = b.map.cell_to_world(_cart_destination(index))
		b._stamp_manual([actor])
		if north and b.map.world_to_cell(actor.position).x > NORTH_CART_TURN.x:
			actor.order_move(b.map.cell_to_world(NORTH_CART_TURN))
			actor.queue_mission_move(destination)
		else:
			actor.order_move(destination)
		issued += 1
	if issued > 0:
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%d辆货车走北坡。" if north else "已派%d辆车前往各自的交付点。", issued))


func _awaiting_transport_order(actor: Unit) -> bool:
	return actor._state == Unit.ST_IDLE and not actor._hold_order_active and not actor._patrolling \
		and actor._target == null and actor._queue.is_empty() and not actor._action_queue_busy() \
		and not actor.mission_order_active and actor.mission_order_arrival_t <= 0.0


func _selected_transport_action(b) -> String:
	if b.selection.size() != 1:
		return ""
	return _transport_action_for(b, b.selection[0])


func _loaded_relay_actions(b) -> Array[String]:
	var pending: Array[String] = []
	for index in range(Transport.CART_COUNT):
		if not cargo_ready.get(index, false) or cargo.has(index) or _cargo_was_delivered(b, index):
			continue
		var action_id := "force_take_%d_%d" % [index, int(force_attempts.get(index, 0))]
		if b.mission.actions.has(action_id) and not b.mission.actions[action_id].done:
			pending.append(action_id)
	return pending


func is_loaded_relay_click(b, cart, target: Vector2) -> bool:
	if st not in [CARRY, FORCE]:
		return false
	var index := bundles.find(cart)
	if not Transport.is_cart(index) or not cargo_ready.get(index, false) or cargo.has(index) or _cargo_was_delivered(b, index):
		return false
	var action_id := "force_take_%d_%d" % [index, int(force_attempts.get(index, 0))]
	return b.mission._nearest_clicked_action(target) == action_id


func _transport_action_for(b, actor) -> String:
	if st not in [CARRY, FORCE] or not is_instance_valid(actor) or actor not in actors or not b.units.has(actor) \
			or actor.key not in SEVEN or actor.hp <= 0.0 or actor.story_outcome != "":
		return ""
	var prefix := "force_deliver_" if actor.has_meta("carrying_tribute") else ("force_load_" if actor.has_meta("pushing_empty_tribute") else "force_take_")
	var nearest := ""
	var distance := INF
	for action_id in b.mission.actions:
		var name := String(action_id)
		if not name.begins_with(prefix):
			continue
		var action: Dictionary = b.mission.actions[action_id]
		if action.done or not String(action.get("blocked_reason", "")).is_empty() or actor.key not in action.actors:
			continue
		var candidate: float = actor.position.distance_squared_to(b.map.cell_to_world(action.cell))
		if candidate < distance:
			nearest = name
			distance = candidate
	return nearest


func unit_tactical_hint(b, actor) -> String:
	if st not in [CARRY, FORCE] or not is_instance_valid(actor) or actor not in actors:
		return ""
	if actor in _transport_group(b, false):
		return Localize.format_text("第%d车 · 空枣车，靠近财物即自动弃枣装车。", int(actor.get_meta("pushing_empty_tribute")) + 1)
	if actor in _transport_group(b, true):
		var index: int = int(actor.get_meta("carrying_tribute"))
		return Localize.format_text("第%d车 · 已载%d担，推抵西冈口即不可逆交付。", [index + 1, Transport.weight(index)])
	return ""


func campaign_debrief(mission) -> Array[Dictionary]:
	var b = mission.battle
	var route := "酒计尚未完成"
	if drug_done:
		route = "酒计得手"
		if wake_triggered:
			route = "酒计得手，断后交锋" if mission.has_event("huangnigang_convoy_hurt") else "酒计得手，押队醒转"
	elif force_started:
		route = "破局强夺"
	return [
		{"source": "夺纲 · %s", "args": [route]},
		{"source": "运出车货 · %d/7 车 · %d/11 担", "args": [_delivered_cart_indices(b).size(), delivered]},
		{"source": "西冈口 · %d/8 人到达", "args": [_companions_at_exit(b, _living_companions())]},
	]


func top_status(b) -> String:
	if st == WITHDRAW:
		var living := _living_companions()
		var text := Localize.format_text("西冈口集合 · %d/%d 名幸存同伴已到", [_companions_at_exit(b, living), living.size()])
		if drug_done and not wake_triggered:
			text += Localize.format_text(" · 药效剩%d秒", ceili(wake_left))
		elif wake_triggered:
			text += " · " + Localize.text("杨志已醒转追击")
		return text
	var title: String = {PREPARE: "商客歇脚", MARCH: "押队上冈", INQUIRY: "杨志盘问", ARRIVAL: "白胜挑酒", WINE: "配合酒计", CARRY: "药倒抢运", FORCE: "破局强夺"}.get(st, "")
	var text: String = Localize.format_text("智取生辰纲 | %s | 推车%d/7 · 财物%d/11担", [Localize.text(title), _delivered_cart_indices(b).size(), delivered])
	if st in [INQUIRY, ARRIVAL, WINE]:
		text += Localize.format_text(" | 疑心%d/100", ceili(exposure))
		if inspect_left > 0.0:
			text += Localize.format_text(" · 盘查剩%d秒", ceili(inspect_left))
	if st in [ARRIVAL, WINE]:
		text += Localize.format_text(" · 歇脚剩%d秒", ceili(maxf(0.0, REST_LIMIT - rest_t)))
	if st == WINE and wine_step == "cooperate":
		text += Localize.format_text(" · 引目%d秒 · 配合%d%%", [ceili(attention_left), mini(100, int(team_t / 2.2 * 100))])
	if st == CARRY and drug_done:
		if not wake_triggered:
			text += Localize.format_text(" · 药效剩%d秒", ceili(wake_left))
		else:
			text += " · " + Localize.text("杨志已醒转追击")
	return text


func _tribute_load_count() -> int:
	return Transport.LOAD_COUNT


func _tribute_load_name(index: int) -> String:
	return "生辰纲·第%d担" % (index + 1)


func _convoy_cargo_tick(b, delta: float) -> bool:
	var arrived := true
	for index in range(bundles.size()):
		if not is_instance_valid(bundles[index]):
			return false
		var destination: Vector2 = b.map.cell_to_world(LOAD_REST_CELLS[index])
		bundles[index].position = bundles[index].position.move_toward(destination, 82.0 * delta)
		arrived = arrived and bundles[index].position.distance_to(destination) < 2.0
	return arrived


func _cart_destination(index: int) -> Vector2i:
	return CART_EXIT_CELLS[index]


func _transport_candidates(b, index: int) -> Array:
	if not Transport.is_cart(index):
		return []
	var responsible = b.find_unit(Transport.owner(index))
	if is_instance_valid(responsible) and responsible.hp > 0.0 and responsible.story_outcome == "":
		return [responsible.key] if not responsible.has_meta("carrying_tribute") and not responsible.has_meta("pushing_empty_tribute") else []
	return _available_force_carriers()


func _available_force_carriers() -> Array:
	var result: Array = []
	for actor in actors:
		if is_instance_valid(actor) and actor.key in SEVEN and actor.hp > 0.0 and actor.story_outcome == "" \
				and not actor.has_meta("carrying_tribute") and not actor.has_meta("pushing_empty_tribute"):
			result.append(actor.key)
	return result


func _bundle_claim_cell(b, index: int) -> Vector2i:
	var action_id: String = ("force_load_%d_%d" if empty_cargo.has(index) else "force_take_%d_%d") % [index, int(force_attempts.get(index, 0))]
	if b.mission.actions.has(action_id):
		return b.mission.actions[action_id].cell
	var cart_u = bundles[index]
	var origin: Vector2i = b.map.world_to_cell(cart_u.position)
	var relay: bool = bool(cargo_ready.get(index, false))
	var offsets := [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)] if relay else [
		Vector2i(-2, 0), Vector2i(0, -2), Vector2i(2, 0), Vector2i(0, 2), Vector2i(-3, 0), Vector2i(0, -3), Vector2i(3, 0), Vector2i(0, 3)
	]
	for offset in offsets:
		var cell: Vector2i = origin + offset if relay else b.map.nearest_open(origin + offset, "land")
		var point: Vector2 = b.map.cell_to_world(cell)
		if relay:
			var distance: float = point.distance_to(cart_u.position)
			if distance < 20.0 or distance > LOADED_RELAY_REACH - 10.0 or not b.map._segment_open(cart_u.position, point, "land"):
				continue
		if b.units.any(func(u): return is_instance_valid(u) and (not relay or u != cart_u) and u.position.distance_to(point) < 32.0):
			continue
		return cell
	if relay:
		return origin
	return super._bundle_claim_cell(b, index)


func _empty_cart_claim_cell(b, index: int) -> Vector2i:
	var action_id := "force_take_%d_%d" % [index, int(force_attempts.get(index, 0))]
	if b.mission.actions.has(action_id):
		return b.mission.actions[action_id].cell
	if index >= jujube_carts.size() or not is_instance_valid(jujube_carts[index]):
		return _cover_cell(Transport.owner(index))
	return b.map.nearest_open(b.map.world_to_cell(jujube_carts[index].position), "land")


func _empty_cart_anchor(actor) -> Vector2:
	var direction: Vector2 = {"se": Vector2.RIGHT, "sw": Vector2.DOWN, "ne": Vector2.UP, "nw": Vector2.LEFT}.get(actor.animation_direction, Vector2.RIGHT)
	return actor.map.limit_displacement(actor.position, actor.position + direction * 24.0, "land")


func _empty_cart_step(actor, origin: Vector2, delta: float) -> Vector2:
	if not is_finite(delta) or delta <= 0.0:
		return origin
	var anchor := _empty_cart_anchor(actor)
	if not actor.map.is_open_world(anchor, "land"):
		return origin
	var start := origin
	if not actor.map.is_open_world(start, "land"):
		start = actor.map.limit_displacement(actor.position, start, "land")
		if not actor.map.is_open_world(start, "land"):
			return origin
	var target := anchor
	if not actor.map._segment_open(start, anchor, "land"):
		var path: PackedVector2Array = actor.map.find_path(start, anchor, 0, "land")
		if path.is_empty():
			return start
		target = path[0]
	return actor.map.limit_displacement(start, start.move_toward(target, delta * 132.0), "land")


func _update_empty_cart_positions(b, delta: float) -> void:
	for index in empty_cargo:
		var actor = empty_cargo[index]
		if not is_instance_valid(actor) or actor.hp <= 0.0 or actor.story_outcome != "":
			continue
		if actor.map != b.map or actor.get_meta("pushing_empty_tribute", -1) != index:
			continue
		if index >= jujube_carts.size() or not is_instance_valid(jujube_carts[index]):
			continue
		var date_cart = jujube_carts[index]
		date_cart.position = _empty_cart_step(actor, date_cart.position, delta)
		b.map.sync_render_position(date_cart)
		date_cart.z_index = clampi(1 + int(b.map.project(date_cart.position).y), 1, 3400)


func _drop_empty_cart(b, actor) -> void:
	var index: int = int(actor.get_meta("pushing_empty_tribute", -1))
	if not Transport.is_cart(index) or not empty_cargo.has(index) or empty_cargo[index] != actor:
		return
	if index < jujube_carts.size() and is_instance_valid(jujube_carts[index]):
		b.map.sync_render_position(jujube_carts[index])
	empty_cargo.erase(index)
	actor.remove_meta("pushing_empty_tribute")
	actor.apply_slow(1.0, 0.0)
	actor.queue_redraw()
	var attempt: int = int(force_attempts.get(index, 0))
	var notice: String = Localize.format_text("%s负伤，第%d辆空车留在原地，其他人可以接手。", [actor.display_name, index + 1])
	_retire_transport_action(b, "force_load_%d_%d" % [index, attempt], notice)
	force_attempts[index] = attempt + 1
	b.mission.mark("empty_cart_drop_%d_%d" % [index, int(force_attempts[index])], notice)
	if st in [CARRY, FORCE]:
		_add_force_take(b, index)


func _retire_transport_action(b, action_id: String, reason: String) -> void:
	if not b.mission.actions.has(action_id):
		return
	if b.mission.active_action_id == action_id:
		b.mission.active_action_id = ""
		b.mission._actor = null
		b.mission._progress = 0.0
	var action: Dictionary = b.mission.actions[action_id]
	if not reason.is_empty():
		b.mission.block_action(action_id, reason)
	b.mission.actions.erase(action_id)
	for key in ["marker", "button", "actor_button"]:
		var node = action.get(key)
		if not is_instance_valid(node):
			continue
		if key == "marker":
			b.mission._markers.erase(node)
		node.hide()
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
	var number := 1
	for remaining_id in b.mission.actions:
		b.mission.actions[remaining_id].marker.number = number
		number += 1
	b.mission._refresh_marker_captions()


func _set_force_carrier_eligible(b, _actor_key: String, _eligible: bool) -> void:
	var labels_changed := false
	for action_id in b.mission.actions:
		if not String(action_id).begins_with("force_take_") or b.mission.actions[action_id].done:
			continue
		var pieces: PackedStringArray = String(action_id).split("_")
		if pieces.size() != 4:
			continue
		var index := int(pieces[2])
		var allowed: Array = _transport_candidates(b, index)
		if allowed.is_empty():
			allowed.append(NO_FORCE_CARRIER)
		b.mission.update_action_actors(String(action_id), allowed)
		var action: Dictionary = b.mission.actions[action_id]
		var label := _force_take_label(b, index)
		if action.label == label:
			continue
		action.label = label
		if is_instance_valid(action.marker):
			action.marker.label = label
		labels_changed = true
	if labels_changed:
		b.mission._on_language_changed(Localize.locale)


func _delivered_cart_indices(b) -> Array:
	var result: Array = []
	for index in range(Transport.CART_COUNT):
		if _cargo_was_delivered(b, index):
			result.append(index)
	return result


func _drop_carried_bundle(b, actor) -> void:
	var index: int = int(actor.get_meta("carrying_tribute", -1))
	if not Transport.is_cart(index) or not cargo.has(index) or cargo[index] != actor:
		return
	if not preload("res://scripts/campaign_tribute_cart_visual.gd").place_from_carrier(bundles[index], actor):
		bundles[index].position = b.map.cell_to_world(b.map.nearest_open(b.map.world_to_cell(actor.position), "land"))
	_put_down_bundle(b, bundles[index])
	cargo.erase(index)
	actor.remove_meta("carrying_tribute")
	actor.queue_redraw()
	var notice: String = Localize.format_text("%s负伤，第%d车（%d担）留在原地，其他人可以接手。", [actor.display_name, index + 1, Transport.weight(index)])
	_retire_cargo_delivery(b, index, int(force_attempts.get(index, 0)), notice)
	force_attempts[index] = int(force_attempts.get(index, 0)) + 1
	b.mission.mark("force_drop_%d_%d" % [index, int(force_attempts[index])], notice)
	if st in [CARRY, FORCE]:
		_add_force_take(b, index)


func _begin_force_route(b, reason: String, violent: bool) -> void:
	if bai_arrival_auto:
		var entering_bai = b.find_unit("bai_sheng")
		if is_instance_valid(entering_bai) and entering_bai._order_serial == bai_arrival_serial \
				and not entering_bai.manual_order_active and entering_bai.manual_order_t <= 0.0:
			entering_bai.order_stop()
	bai_arrival_auto = false
	bai_unload_t = 0.0
	inspect_left = 0.0
	if force_started:
		if violent and not b.mission.has_event("huangnigang_convoy_hurt"):
			b.mission.mark("huangnigang_convoy_hurt", "押送队已经受袭，原著无伤酒计不可完成。")
			_story_miss(b, "no_bloodshed", "押送者已经受伤或遭到强攻。")
		return
	if convoy.is_empty():
		_start_convoy(b)
		if not b._gameplay_rng_issue.is_empty():
			return
	force_started = true
	auto_haul = false
	st = FORCE
	b.mission.mark("huangnigang_force", reason)
	_story_miss(b, "merchant_cover", "身份已经败露，转为破局强夺生辰纲。")
	_story_miss(b, "wine_scheme", "未能依原著完成卖酒用药。")
	if violent:
		b.mission.mark("huangnigang_convoy_hurt", "七星向押送队动武，双方在冈上交战。")
		_story_miss(b, "no_bloodshed", "押送者已经受伤或遭到强攻。")
	if is_instance_valid(suspicion_sign):
		suspicion_sign.hide()
	for sign_node in field_signs:
		if is_instance_valid(sign_node):
			sign_node.hide()
	var bai := _ensure_bai_short(b, false)
	if not b._gameplay_rng_issue.is_empty():
		return
	if is_instance_valid(bai) and bai.hp > 0.0 and bai.story_outcome == "":
		bai.remove_meta("carrying_wine")
		bai.queue_redraw()
	for actor in actors:
		if is_instance_valid(actor) and actor.hp > 0.0 and actor.story_outcome == "":
			actor.passive = false
			actor.stance = Unit.STANCE_AGGRO
	for guard in convoy:
		if is_instance_valid(guard) and guard.hp > 0.0 and guard.story_outcome == "":
			guard.passive = false
			guard.stance = Unit.STANCE_AGGRO
			guard.order_amove(b.map.cell_to_world(SHADE))
	b.mission.begin(
		"force_cargo",
		"身份败露 · 破局强夺",
		"押队挥刀迎战！先善用晁盖聚义、刘唐与阮氏三雄的近战技能击溃杨志，随后点击【全队 · 并行装车出冈】推走七车十一担！"
	)
	for i in range(Transport.CART_COUNT):
		if _cargo_was_delivered(b, i):
			continue
		if cargo.has(i) and is_instance_valid(cargo[i]) and cargo[i].hp > 0.0:
			_add_force_deliver(b, i, cargo[i])
		elif empty_cargo.has(i) and is_instance_valid(empty_cargo[i]) and empty_cargo[i].hp > 0.0:
			_add_load_action(b, i, empty_cargo[i])
		else:
			_add_force_take(b, i)
	if delivered == Transport.LOAD_COUNT and _delivered_cart_indices(b).size() == Transport.CART_COUNT:
		_begin_free_withdraw(b)


func _smoke_drive(b, delta: float) -> void:
	if b.mission.active_action_id != "":
		return
	smoke_t -= delta
	if smoke_t > 0.0:
		return
	smoke_t = 0.6
	if st == INQUIRY and b.mission.actions.has("answer_yang"):
		b.mission.request_action("answer_yang")
	elif st == WINE:
		if wine_step == "trial":
			b.mission.request_action("taste_wine")
		elif wine_step == "attention":
			var wu = b.find_unit("wu_yong")
			var bai = b.find_unit("bai_sheng")
			if is_instance_valid(wu) and not _at(b, wu, SALE_WINE, 68.0):
				wu.order_move(b.map.cell_to_world(WU_STATION))
			if is_instance_valid(bai) and not _at(b, bai, SALE_WINE, 68.0):
				bai.order_move(b.map.cell_to_world(BAI_STATION))
			if _at(b, wu, SALE_WINE, 76.0) and _at(b, bai, SALE_WINE, 76.0):
				b.mission.request_action("distract_yang")
	elif st == CARRY and not auto_haul:
		auto_haul = true
		_dispatch_auto_haul(b)
	elif st == WITHDRAW:
		var exit_world: Vector2 = b.map.cell_to_world(GATE_W)
		for actor in _waiting_companions(exit_world):
			actor.order_move(exit_world)
