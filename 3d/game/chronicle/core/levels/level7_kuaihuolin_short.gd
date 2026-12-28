extends "res://chronicle/core/levels/level7_kuaihuolin.gd"
## 第 3 幕《醉打蒋门神》重塑版：
## 紧凑起步(<15s到店)、三种酒势按已饮酒望独立结算、
## 闹酒店打手混战(复现 defs.gd jiang_thug + 施恩外围助威)、
## 玉环步安全落点滑步 + 破绽鸳鸯脚强化反击 + 蒋门神4.0s节拍/半血二阶段连招 + 击败即胜。
const Street = preload("res://chronicle/core/mengzhou_street90.gd")
const START_NEAR := Vector2i(14, 19)
const HEAVY_RADIUS := 78.0
const RUSH_WIDTH := 92.0
const MIN_RUSH_TRAVEL := 0.01
const WINDUP_HEAVY := 0.85 / Defs.CIRCLE_SPEED
const WINDUP_RUSH := 0.80
const GUARD_STANCE_SOURCE := 7292 # 80109 及更早存档的缓酒来源
const ROAD_WINES := ["烈酒", "缓酒", "醒神酒"]
const WINE_RULES := "三种酒势可同时生效，持续至本关结束。每家回复50点生命，第四家只回血。"
const ROAD_TITLE := "无三不过望 · 赴快活林"
const ROAD_TIP := "烈酒加攻，缓酒减伤，醒神酒缩短冷却。可兼得三种酒势，也可直接赴店。先清打手，再用玉环步避开重拳，接鸳鸯脚反击。"
const STEADY_SECONDS := 6.0
const CHEER_SECONDS := 4.0
const ROAD_DRINK_BUTTON := "forest_road_drink"
const ROAD_DRINK_LABELS := {
	"drink_0": "去喝烈酒（攻击+20%）",
	"drink_1": "去喝缓酒（减伤20%）",
	"drink_2": "去喝醒神酒（冷却-20%）",
	"drink_3": "去第四家（回复50生命）",
}
const DRINK_ROW_HINT := "左键定位这家酒望，右键派武松前往饮酒。"
const NEXT_DRINK_HINT := "前往下一家酒望，保留已获得的酒势。"
const ROAD_PROVOKE_BUTTON := "forest_road_provoke"
const SHI_CHEER_BUTTON := "forest_shi_cheer"
const CHEER_COOLDOWN := 14.0
const DUEL_FOOTWORK_STATUS := "盯紧蒋门神起手预警：用玉环步滑步躲开后，趁破绽贴身使出鸳鸯脚重创破招！"

const THUG_SPAWN_CELLS: Array[Vector2i] = [
	Vector2i(49, 19), Vector2i(50, 21), Vector2i(51, 18), Vector2i(51, 20),
]

var controls_generation := -1
var charge_running := false
var opening_serial := -1
var step_serial := -1
var step_origin := Vector2.ZERO
var counter_hits := 0
var victory := false
var thugs: Array = []
var wine_stance := "" # 最近饮用的酒种，仅用于兼容旧存档和战役回放。
var phase2_triggered := false
var combo_pending := false
var step_travel := 0.0
var shi_cheer_cd := 0.0
var steady_atk_bonus := 0.0
var cheer_left := 0.0
var last_wu_pos := Vector2.ZERO


func auto_start_after_intro() -> bool:
	return true


func compact_mission_panel() -> bool:
	return true


func story_contract_version() -> int:
	return 2


func camera_start_cell() -> Vector2i:
	return Vector2i(22, 19)


func subtitle() -> String:
	return "快活林 · 三碗稳酒势，玉环步接鸳鸯脚"


func campaign_core_goal() -> String:
	return "闹酒店击溃蒋家打手，以拳脚制服蒋门神并当场逼其交还快活林酒店。"


func campaign_story_goals() -> Array:
	return [
		{"id": "three_bowls", "label": "依约无三不过望，沿路四处各饮三碗", "required_events": ["drink_0", "drink_1", "drink_2", "drink_3"], "forbidden_events": []},
		{"id": "drunken_provocation", "label": "到“河阳风月”店前佯醉寻衅，打翻蒋家打手引出蒋门神", "required_events": ["provoke", "brawl_cleared"], "forbidden_events": ["kuaihuolin_early_showdown"]},
		{"id": "signature_fists", "label": "趁蒋门神失势，以玉环步换位接鸳鸯脚破招", "required_events": ["mengzhou_signature"], "forbidden_events": []},
		{"id": "spare_and_restore", "label": "留蒋门神性命，逼其立誓退店还与施恩", "required_events": ["menshen_subdued", "terms", "restore_shop"], "forbidden_events": []},
	]


func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "wu_song",
		"partner_key": "shi_en",
		"role_tag": "近战连招 · 走位破招对决",
		"core_goal": campaign_core_goal(),
		"threat": ROAD_TIP,
		"fail_condition": "武松或施恩在快活林倒下。",
		"skills": ["mengzhou_punch", "mengzhou_step", "mengzhou_kick", "mengzhou_breath"],
	}


func allows_checkpoint_save(b) -> bool:
	if victory or b.phase != b.Phase.FIGHT:
		return false
	if not is_instance_valid(wu) or wu.hp <= 0.0 or not is_instance_valid(shi) or shi.hp <= 0.0:
		return false
	return true


func paint_map(map: GameMap) -> void:
	super.paint_map(map)
	map.paint_path([Vector2(2, 19), Vector2(START_E.x, START_E.y)], 1, T.ROAD)


func deploy_hint() -> String:
	return ROAD_TIP


func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "施恩的快活林酒肉店被蒋门神霸占。武松应承替小管营出头，大步走上通往快活林的孟州官道。"},
		{"who": "武松", "key": "wu_song", "text": "小管营，沿途酒望遇着便吃三碗！烈酒添拳力、缓酒壮筋骨、醒神酒快身法——且去河阳风月店前会会那厮！"},
	]


func apply_overrides(defs: Dictionary, abilities: Dictionary) -> void:
	super.apply_overrides(defs, abilities)
	defs["wu_song"]["hp"] = 460
	defs["wu_song"]["atk"] = 30
	defs["wu_song"]["speed"] = 108
	defs["shi_en"]["hp"] = 240
	defs["shi_en"]["speed"] = 102
	defs["jiang_menshen"]["hp"] = 760
	defs["jiang_menshen"]["atk"] = 22
	defs["jiang_menshen"]["cd"] = 1.15
	defs["jiang_thug"]["hp"] = 105
	defs["jiang_thug"]["atk"] = 11
	defs["jiang_thug"]["speed"] = 74
	abilities["mengzhou_punch"] = {
		"name": "迎面直拳", "cd": 4.2, "targeted": false, "radius": 88.0, "color": Color("dfbe80"),
		"desc": "近身直拳横扫周遭敌手，造成伤害并短暂打断攻势。",
		"effect": {"kind": "smite", "needs_contact": true, "dmg": 34.0, "stun": 0.55},
	}
	abilities["mengzhou_step"] = {
		"name": "玉环步", "cd": 6.0, "targeted": false, "radius": 0.0, "color": Color("dcc9a8"),
		"desc": "侧滑一步，短时加速。避重拳时，滑步后仍要移出红圈。趁对手露出破绽，贴身接鸳鸯脚可打出重创。",
		"effect": {"kind": "haste", "speed_mult": 1.75, "dur": 2.2},
	}
	abilities["mengzhou_kick"] = {
		"name": "鸳鸯脚", "cd": 7.5, "targeted": false, "radius": 96.0, "color": Color("d99d62"),
		"desc": "凌厉连踢近身对手并击晕；在蒋门神破绽期命中触发高额破招重创，玉环步换位后出脚完成演义绝招。",
		"visual": {"face_nearest_foe": true, "face_nearest_foe_radius": 130.0},
		"effect": {"kind": "smite", "needs_contact": true, "dmg": 52.0, "stun": 1.1},
	}
	abilities["mengzhou_breath"] = {
		"name": "稳住酒势", "cd": 18.0, "targeted": false, "radius": 0.0, "color": Color("c9b47c"),
		"desc": "调息吐气，立即恢复 70 点气血，并使 6 秒内攻击力提升 20%。",
		"effect": {"kind": "rally", "heal": 70.0, "atk_mult": 1.2, "dur": STEADY_SECONDS},
	}


func deploy(b) -> void:
	Street.install(b.map)
	super.deploy(b)
	if not b._gameplay_rng_issue.is_empty():
		return
	thugs.clear()
	# 店内待战的蒋门神不能被自动索敌当成第一名打手；主动点杀与真实范围伤害仍可提前开战。
	menshen.set_meta("campaign_no_auto_target",true)
	# 紧贴第一家酒望起步，彻底消除旧版东门外漫长空跑。
	wu.position = b.map.cell_to_world(START_NEAR)
	shi.position = b.map.cell_to_world(START_NEAR + Vector2i(-1, 1))
	b.map.sync_render_position(wu)
	b.map.sync_render_position(shi)
	last_wu_pos = wu.position


func on_start(b) -> void:
	super.on_start(b)
	if not b._gameplay_rng_issue.is_empty():
		return
	controls_generation = -1
	charge_running = false
	fist_cd = 4.0
	opening_serial = -1
	step_serial = -1
	step_origin = Vector2.ZERO
	counter_hits = 0
	victory = false
	thugs.clear()
	wine_stance = ""
	phase2_triggered = false
	combo_pending = false
	step_travel = 0.0
	shi_cheer_cd = 0.0
	steady_atk_bonus = 0.0
	cheer_left = 0.0
	last_wu_pos = wu.position
	_road_actions(b)
	b.mission.enable_scrolling()
	_sync_controls(b)


func _tavern_stance_label(index: int) -> String:
	match index:
		0: return "武松 · 烈酒三碗（攻+20%）"
		1: return "武松 · 缓酒三碗（减伤20%）"
		2: return "武松 · 醒神三碗（冷却-20%）"
		_: return "武松 · 满碗尽兴（回复50生命）"


func _road_actions(b) -> void:
	b.mission.begin("road_choice", ROAD_TITLE, WINE_RULES)
	for i in range(taverns.size()):
		if not taverns[i].drunk:
			b.mission.add_action("drink_%d" % i, _tavern_stance_label(i), TAVERN_CELLS[i] + Vector2i(0, 2), ["wu_song"], 0.45, 56.0)
	b.mission.add_action("provoke", Localize.text("武松 · 店前佯醉寻衅"), KUAIHUO + Vector2i(-5, 0), ["wu_song"], 0.45, 56.0)
	refresh_road_controls(b)


func has_road_wine(index: int) -> bool:
	return index >= 0 and index < ROAD_WINES.size() and index < taverns.size() and taverns[index].drunk


func _wine_names() -> String:
	var names := PackedStringArray()
	for i in ROAD_WINES.size():
		if has_road_wine(i):
			names.append(Localize.text(ROAD_WINES[i]))
	return " / ".join(names) if not names.is_empty() else Localize.text("清水清醒")


func _refresh_wines() -> void:
	if not is_instance_valid(wu) or wu.hp <= 0.0:
		return
	# 只从各酒望的完成记录重算，换序、助威到期和读档都不会重复加成。
	wu._base_atk = 36.0 if has_road_wine(0) else 30.0
	wu._base_speed = (118.0 if has_road_wine(2) else 108.0) * (1.15 if cheer_left > 0.0 else 1.0)
	wu._passive_reduction = 0.20 if has_road_wine(1) else 0.0
	wu._refresh_damage_reduction()
	steady_atk_bonus = roundf(wu._base_atk * 0.20) if steady_left > 0.0 else 0.0
	wu._campaign_atk_add = steady_atk_bonus
	wu._recompute_hero_stats()


func after_restore(b) -> void:
	Street.restore(b)
	if is_instance_valid(menshen) and st in [ROAD,STEP_DRILL]:
		menshen.set_meta("campaign_no_auto_target",true)
	if not is_instance_valid(wu):
		return
	# 旧存档只应用最后一种酒，缓酒还会生成一个 999 秒的临时减伤。
	wu._damage_reduction_sources.erase(GUARD_STANCE_SOURCE)
	_refresh_wines()
	if b.mission and b.mission.stage_id == "road_choice":
		b.mission.stage_title = ROAD_TITLE
		b.mission.objective = WINE_RULES
		_road_status(b)


func _road_status(b) -> void:
	b.mission.set_status(Localize.format_text("已饮 %d/4 家 · 酒势：%s", [drunk, _wine_names()]))


func on_mission_action(b, action_id: String, actor) -> void:
	if action_id.begins_with("drink_"):
		var i := int(action_id.trim_prefix("drink_"))
		if st != ROAD or actor != wu or i < 0 or i >= taverns.size() or taverns[i].drunk:
			return
		taverns[i].drunk = true
		drunk += 1
		wu.heal(50.0)
		if i < ROAD_WINES.size():
			wine_stance = ["fierce", "guard", "agile"][i]
			_refresh_wines()
		b.mission.mark(action_id, Localize.format_text("第%d家酒望饮罢三碗！当前酒势：%s。", [i + 1, _wine_names()]))
		_road_status(b)
		refresh_road_controls(b)
	elif action_id == "provoke":
		if st == ROAD and actor == wu:
			_start_tavern_brawl(b, true)
	else:
		super.on_mission_action(b, action_id, actor)
		if not b._gameplay_rng_issue.is_empty():
			return
	_sync_controls(b)


func _start_tavern_brawl(b, original_provocation := false) -> void:
	if st != ROAD or not is_instance_valid(menshen) or menshen.story_outcome != "":
		return
	if not original_provocation:
		b.mission.mark("kuaihuolin_early_showdown", "武松未佯醉换酒便直接动武。")
		_story_miss(b, "drunken_provocation", "未按原著在店前佯醉寻衅。")
	else:
		b.mission.mark("provoke", "武松在“河阳风月”店前佯醉换酒，掀翻酒碗惊动蒋家打手！")
	if drunk < 4:
		_story_miss(b, "three_bowls", "未走完无三不过望的四处酒望。")
	st = STEP_DRILL # Stage 1 = tavern_brawl
	wu.passive = false
	wu.stance = SagaUnit.STANCE_AGGRO
	thugs.clear()
	for cell in THUG_SPAWN_CELLS:
		var thug: SagaUnit = b.spawn_at("jiang_thug", SagaUnit.FACTION_GUAN, cell)
		if thug == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		thug.passive = false
		thug.stance = SagaUnit.STANCE_AGGRO
		thug.order_attack(wu)
		thugs.append(thug)
	b.mission.begin(
		"tavern_brawl",
		"闹酒店 · 拳打蒋家打手",
		"四名蒋家打手闻声扑来！用迎面直拳与鸳鸯脚痛快清场，引蒋门神亲自出店；施恩可随时【递酒助威】回血加速。"
	)
	b.msg("酒保大喊：有人来砸场子！四名蒋家打手冲出店门，蒋门神在后冷眼观战！", 4.5)
	_sync_controls(b)


func _open_showdown(b, original_provocation := false) -> void:
	if st in [SHOWDOWN, RETURN_SHOP] or not is_instance_valid(menshen) or menshen.story_outcome != "":
		return
	if st == ROAD:
		if not original_provocation:
			b.mission.mark("kuaihuolin_early_showdown", "武松绕过店前寻衅，直击蒋门神。")
			_story_miss(b, "drunken_provocation", "未按原著佯醉寻衅并清退打手。")
		if drunk < 4:
			_story_miss(b, "three_bowls", "未走完无三不过望的四处酒望。")
	boss_on = true
	menshen.remove_meta("campaign_no_auto_target")
	st = SHOWDOWN
	charge_running = false
	opening_serial = -1
	step_serial = -1
	step_travel = 0.0
	fist_cd = 2.4
	fist_windup = 0.0
	exposed_left = 0.0
	phase2_triggered = false
	combo_pending = false
	special_kind = "heavy"
	special_index = 0
	menshen.passive = false
	menshen.stance = SagaUnit.STANCE_AGGRO
	menshen.order_attack(wu)
	wu.passive = false
	wu.stance = SagaUnit.STANCE_AGGRO
	menshen.apply_damage_reduction(0.40, 999.0, BRACE_SOURCE)
	b.mission.begin(
		"duel",
		"醉打蒋门神 · 玉环步接鸳鸯脚",
		"蒋门神护架时减伤 40%！见红圈重拳或冲撞预警立刻踏【玉环步】躲开，趁他失势破绽贴身使出【鸳鸯脚】打出高额破招重创！"
	)
	b.msg("蒋门神怒喝冲出：哪来的贼配军敢闹我快活林！留意红圈与冲撞预警，避招破架！", 4.5)
	_sync_controls(b)


func _trigger_shi_cheer(b) -> void:
	if b.phase != b.Phase.FIGHT or not is_instance_valid(shi) or shi.hp <= 0.0 or not is_instance_valid(wu) or wu.hp <= 0.0:
		return
	if shi_cheer_cd > 0.0:
		b.mission.set_feedback(Localize.format_text("施恩递酒助威尚需 %d 秒冷却。", ceili(shi_cheer_cd)))
		return
	shi_cheer_cd = CHEER_COOLDOWN
	cheer_left = CHEER_SECONDS
	wu.heal(55.0)
	_refresh_wines()
	Sfx.play("order")
	b.msg("施恩在阵外高声助威递上烈酒！武松气血恢复 55，身法提速 4 秒！", 3.5)


func on_ability(b, caster, ability_id: String, _lp: Vector2) -> bool:
	if caster != wu:
		return false
	if ability_id == "mengzhou_step":
		step_serial = special_index if st == SHOWDOWN else -1
		step_origin = wu.position
		step_travel = 0.0
		# 玉环步安全落点短距滑步（46px，双侧择优 + limit_displacement 严格防穿墙卡角）
		var best_pos := wu.position
		var best_dist := 0.0
		var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
		if is_instance_valid(menshen) and st == SHOWDOWN and wu.position.distance_to(menshen.position) > 4.0:
			var to_boss := wu.position.direction_to(menshen.position)
			var primary := to_boss.orthogonal() if (special_index % 2 == 0) else -to_boss.orthogonal()
			dirs = [primary, -primary, -to_boss]
		for d in dirs:
			var cand: Vector2 = b.map.limit_displacement(wu.position, wu.position + d * 46.0, "land", wu.radius)
			var dist: float = wu.position.distance_to(cand)
			if b.map.is_open_world(cand, "land") and dist > best_dist:
				best_dist = dist
				best_pos = cand
		if best_dist > 1.0:
			wu.position = best_pos
			b.map.sync_render_position(wu)
			step_travel += best_dist
			b.play_effect.emit("footwork",step_origin,{"caster":wu,"target":wu.position})
			last_wu_pos = wu.position
		b.mission.mark("mengzhou_step_used", "武松踏玉环步旋身换位。")
		return false
	if ability_id in ["mengzhou_punch", "mengzhou_kick"]:
		if st == SHOWDOWN and is_instance_valid(menshen) and menshen.hp > 0.0 and menshen.story_outcome.is_empty():
			var in_range: bool = wu.position.distance_to(menshen.position) <= _strike_radius(b, ability_id) and b.map.strike_open(wu.position,menshen.position,wu.radius)
			if ability_id == "mengzhou_kick" and (not in_range or exposed_left<=0.0): step_serial = -1
			if in_range:
				var is_counter: bool = exposed_left > 0.0
				var signature: bool = ability_id == "mengzhou_kick" and _signature_footwork_ready()
				b.play_effect.emit("duel_hit",wu.position,{"caster":wu,"target":menshen.position,"id":ability_id,"counter":is_counter,"signature":signature})
				if is_counter:
					counter_hits += 1
					b.mission.mark("counter_hit", "武松抓住破绽重创蒋门神。")
					# 脚法另有命中和连招的完整描述，短句仍留在战报中。
					if ability_id == "mengzhou_kick":
						b.hud.record_message("破招重击命中！")
					else:
						b.msg("破招重击命中！", 2.0)
				if signature:
					step_serial = -1
					b.mission.mark("mengzhou_signature", "趁蒋门神失势，武松玉环步旋身换位，鸳鸯脚狠踢面门与小腹！")
					b.msg("玉环步接鸳鸯脚！蒋门神踉跄失势！", 3.2)
				elif ability_id == "mengzhou_kick" and is_counter and not b.mission.has_event("mengzhou_signature"):
					b.msg("鸳鸯脚破招命中！下次先踏玉环步换位再出脚，可完成演义绝招。", 2.8)
				# 破绽期强化鸳鸯脚额外爆发伤害！
				if ability_id == "mengzhou_kick" and is_counter:
					var bonus_dmg := 75.0 if signature else 55.0
					menshen.take_damage(bonus_dmg, wu, signature, true)
					menshen.apply_stun(1.2)
			elif thugs.is_empty():
				b.msg("拳脚落空：先贴近蒋门神再出招。", 2.0)
		return false
	if ability_id == "mengzhou_breath":
		# 真实兑现「稳住酒势」回血 70 + 6 秒攻击力 +20%！
		wu.heal(70.0)
		b.play_effect.emit("steady",wu.position,{"caster":wu,"target":wu.position,"id":ability_id})
		steady_left = STEADY_SECONDS
		_refresh_wines()
		wu.clear_slow()
		b.msg("武松调息稳住酒势：气血 +70，6 秒内拳力 +20%！", 3.0)
		return true
	return false


func _signature_footwork_ready() -> bool:
	return exposed_left > 0.0 and step_serial == opening_serial and (step_travel >= 24.0 or wu.position.distance_to(step_origin) >= 24.0)


func _strike_radius(b, ability_id: String) -> float:
	var spec: Dictionary = b._scaled_ability(b._abilities[ability_id], b._hero_rb(wu), b._hero_db(wu))
	return float(spec.radius)


func counter_window_state(b) -> Dictionary:
	if st != SHOWDOWN or exposed_left <= 0.0 or not is_instance_valid(wu) or wu.hp <= 0.0 or not is_instance_valid(menshen) or menshen.hp <= 0.0 or menshen.story_outcome != "":
		return {}
	var kick_radius := _strike_radius(b, "mengzhou_kick")
	var distance := wu.position.distance_to(menshen.position) if b.map.strike_open(wu.position,menshen.position,wu.radius) else INF
	# 锁住已接受的输入直至命中回调，避免准备、施法中、冷却之间的一帧空窗。
	var casting := -1
	if b.is_cast_pending(wu,-1):
		for i in wu.slot_count():
			if b.is_cast_pending(wu,i):
				casting=i
				break
	var counter_slot := 2 if wu.slot_ready(2) else (0 if wu.slot_ready(0) else -1)
	if casting>=0:counter_slot=-1
	var counter_radius := 0.0
	if counter_slot == 2:
		counter_radius = kick_radius
	elif counter_slot == 0:
		counter_radius = _strike_radius(b, "mengzhou_punch")
	return {
		"remaining": exposed_left,
		"fraction": clampf(exposed_left / 2.4, 0.0, 1.0),
		"footwork": _signature_footwork_ready(),
		"in_range": distance <= kick_radius,
		"kick_cooldown": maxf(0.0, float(wu.ability_slots[2].get("cd_t", 0.0))) if wu.slot_count() > 2 else 0.0,
		"position": menshen.position,
		"casting": casting,
		"counter_slot": counter_slot,
		"counter_radius": counter_radius,
		"counter_in_range": counter_slot >= 0 and distance <= counter_radius,
	}


func _counter_status(b) -> String:
	var state := counter_window_state(b)
	if state.is_empty() or not b.is_visible_world(state.position):
		return Localize.format_text("破绽 %.1f秒 · 破招命中 %d 次", [exposed_left, counter_hits])
	var slot: int = state.counter_slot
	if state.casting >= 0:
		return Localize.text("施法中") + " · " + Localize.text(["迎面直拳","玉环步","鸳鸯脚","稳住酒势"][state.casting])
	if slot < 0:
		return Localize.format_text("破绽 %.1f秒 · 拳脚暂不可用", exposed_left)
	var skill := Localize.text("鸳鸯脚" if slot == 2 else "迎面直拳")
	var key := "" if b.hud.touch_ui else Settings.key_label("command_%d" % slot) + " "
	if not state.counter_in_range:
		return Localize.format_text("破绽 %.1f秒 · 靠近后用%s%s", [exposed_left, key, skill])
	if slot == 2 and not state.footwork and wu.slot_ready(1) and not b.mission.has_event("mengzhou_signature"):
		var step_key := "" if b.hud.touch_ui else Settings.key_label("command_1") + " "
		return Localize.format_text("破绽 %.1f秒 · 先 %s玉环步换位，再 %s鸳鸯脚重创！", [exposed_left, step_key, key])
	return Localize.format_text("破绽 %.1f秒 · %s%s反击", [exposed_left, key, skill])


func _wine_hint() -> String:
	return Localize.format_text("已饮 %d/4 家", [drunk])


func unit_tactical_hint(b, actor) -> String:
	if actor != wu and actor != menshen:
		return ""
	var state := counter_window_state(b)
	if state.is_empty() or not b.is_visible_world(menshen.position):
		return _wine_hint() if actor == wu else ""
	return _counter_status(b)


func draw_tactical_overlay(b, canvas: Node2D) -> void:
	if b.phase != b.Phase.FIGHT or not is_instance_valid(menshen) or not b.is_visible_world(menshen.position):
		return
	if fist_windup>0.0 or charge_running:
		var follow_up: bool = b.mission.has_event("menshen_follow_up")
		var cue := "追击" if follow_up else ("沉肩" if special_kind=="heavy" else "俯身")
		var color := Color("ffa247") if follow_up else Color("efd493")
		var top: Vector2 = b.to_screen(menshen.position)+Vector2(0,-68)
		var caption := Localize.text(cue)
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		canvas.draw_rect(Rect2(top-Vector2(width*0.5+7,18),Vector2(width+14,24)),Color(0.11,0.045,0.015,0.94))
		canvas.draw_string(font,top-Vector2(width*0.5,0),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)
		if follow_up:
			canvas.draw_line(top+Vector2(-width*0.5-7,6),top+Vector2(width*0.5+7,6),color,2.5)
	var state := counter_window_state(b)
	if state.is_empty():
		return
	var point: Vector2 = b.to_screen(state.position)
	var color := Color("90efb0")
	if state.counter_slot >= 0:
		var reach := PackedVector2Array()
		for step in range(49):
			var offset := Vector2.from_angle(TAU * step / 48.0) * float(state.counter_radius)
			reach.append(b.to_screen(state.position + offset))
		var reach_color := color if state.counter_in_range else Color("edc683")
		canvas.draw_polyline(reach, Color(reach_color, 0.7), 2.0, true)
	canvas.draw_arc(point, 32, 0, TAU, 40, Color(0.04, 0.12, 0.08, 0.9), 5)
	canvas.draw_arc(point, 32, -PI / 2, -PI / 2 + TAU * state.fraction, 40, color, 3)
	for angle in [0.0, PI / 2, PI, PI * 1.5]:
		var direction := Vector2.from_angle(angle)
		var side := direction.orthogonal()
		canvas.draw_polyline(PackedVector2Array([point + direction * 43 + side * 5, point + direction * 37, point + direction * 43 - side * 5]), color, 2)
	var label := Localize.format_text("反击窗口 %.1f秒", state.remaining)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_rect(Rect2(point + Vector2(-width / 2 - 6, -94), Vector2(width + 12, 23)), Color(0.025, 0.06, 0.035, 0.94))
	canvas.draw_string(font, point + Vector2(-width / 2, -77), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


func process(b, delta: float) -> void:
	if not is_instance_valid(wu) or wu.hp <= 0.0 or not is_instance_valid(shi) or shi.hp <= 0.0:
		b.lose("武松或施恩倒下，夺回酒店失败。")
		return
	# 累计武松真实行走位移，修复旧版绕身回到起点附近导致换位判定失效的漏洞。
	var moved := wu.position.distance_to(last_wu_pos)
	if step_serial >= 0 and moved > 0.01:
		step_travel += moved
	last_wu_pos = wu.position

	# 醒神酒：技能冷却额外加速 25%（等效 -20% CD）
	if has_road_wine(2):
		for slot: Dictionary in wu.ability_slots:
			if float(slot.get("cd_t", 0.0)) > 0.0:
				slot["cd_t"] = maxf(0.0, float(slot["cd_t"]) - delta * 0.25)

	if shi_cheer_cd > 0.0:
		shi_cheer_cd = maxf(0.0, shi_cheer_cd - delta)
	if cheer_left > 0.0:
		cheer_left = maxf(0.0, cheer_left - delta)
		if cheer_left <= 0.0:
			_refresh_wines()
	if steady_left > 0.0:
		steady_left = maxf(0.0, steady_left - delta)
		if steady_left <= 0.0:
			_refresh_wines()


	if st == ROAD:
		if menshen.story_outcome == "subdued":
			_set_menshen_subdued(b)
		elif menshen.hp < menshen.max_hp - 0.5 or (wu._target == menshen and wu.position.distance_to(menshen.position) < 260.0):
			_open_showdown(b, false)
		elif b.mission.active_action_id != "provoke" and wu.position.distance_to(menshen.position) < 110.0:
			_start_tavern_brawl(b, false)
	elif st == STEP_DRILL:
		# 闹酒店打手阶段：清光四名蒋家打手即引出蒋门神！
		if menshen.story_outcome == "subdued":
			_set_menshen_subdued(b)
		elif menshen.hp < menshen.max_hp - 0.5 or (wu._target == menshen and wu._chase_intent == SagaUnit.CHASE_EXPLICIT):
			_open_showdown(b, false)
		else:
			var alive_thugs := thugs.filter(func(t): return is_instance_valid(t) and t.hp > 0.0 and not t._dying)
			if alive_thugs.is_empty():
				thugs.clear()
				b.mission.mark("brawl_cleared", "四名蒋家打手被武松拳脚打翻，蒋门神暴怒亲自出马！")
				_open_showdown(b, b.mission.has_event("provoke"))
	elif st == SHOWDOWN and menshen.story_outcome == "":
		_duel_tick(b, delta)

	_sync_controls(b)


func _duel_tick(b, delta: float) -> void:
	# 半血二阶段一次性触发标志！
	if not phase2_triggered and menshen.hp <= menshen.max_hp * 0.50:
		phase2_triggered = true
		combo_pending = true
		fist_cd = minf(fist_cd, 1.5)
		b.mission.mark("menshen_phase2", "蒋门神半血发狠，拳风骤紧，使出连环恶招！")
		b.msg("蒋门神暴怒：好汉果然有些气力！看我连环恶招！", 3.5)

	if charge_running:
		if menshen._charge_dash > 0.0 or menshen._charge_t > 0.0:
			return
		charge_running = false
		var dodged_rush: bool = not menshen._charge_hit.has(wu) and not menshen._charge_hit.has(shi)
		if phase2_triggered and combo_pending and not dodged_rush:
			# 二阶段若被冲撞命中，顺势追击一记重拳（躲开冲撞则直接露破绽打断连招！）
			combo_pending = false
			_clear_tell()
			menshen.remove_meta("story_pose")
			_begin_special(b, "heavy", true)
			return
		_finish_special(b, dodged_rush)
		menshen.order_attack(wu)
		return

	if exposed_left > 0.0:
		exposed_left = maxf(0.0, exposed_left - delta)
		if exposed_left <= 0.0:
			opening_serial = -1
			step_serial = -1
			menshen.apply_damage_reduction(0.40, 999.0, BRACE_SOURCE)
			b.mission.set_status(DUEL_FOOTWORK_STATUS)
		else:
			b.mission.set_status(_counter_status(b))
		return

	if fist_windup > 0.0:
		fist_windup = maxf(0.0, fist_windup - delta)
		if is_instance_valid(fist_marker):
			fist_marker.progress = 1.0 - fist_windup / (WINDUP_HEAVY if special_kind == "heavy" else WINDUP_RUSH)
			fist_marker.queue_redraw()
		if fist_windup > 0.0:
			return
		if special_kind == "rush":
			var travel: Vector2 = rush_end - rush_from
			if travel.length() <= MIN_RUSH_TRAVEL:
				_finish_special(b, true, false)
				menshen.order_attack(wu)
				return
			menshen.remove_meta("story_pose")
			menshen._begin_charge(travel, 62, 0, travel.length(), RUSH_WIDTH, 0.65, 0.9, false, "mengzhou_menshen_rush")
			charge_running = true
			b.art_event.emit("charge_boss", menshen.position, {"caster":menshen, "target":rush_end, "width":RUSH_WIDTH})
		else:
			var hit := false
			b.play_effect.emit("heavy",menshen.position,{"caster":menshen,"target":fist_at})
			for actor in [wu, shi]:
				if is_instance_valid(actor) and actor.position.distance_to(fist_at) <= HEAVY_RADIUS and b.map.strike_open(menshen.position, actor.position,menshen.radius):
					hit = true
					actor.take_damage(56.0, menshen)
					actor.apply_stun(0.85)
			if phase2_triggered and combo_pending and not hit:
				# 二阶段首击重拳落空后，偶尔再起冲撞逼走位；再躲开则迎大破绽！
				combo_pending = false
				_clear_tell()
				menshen.remove_meta("story_pose")
				b.msg("二阶段连环变招！蒋门神俯身追撞，再踏一步横移避开！", 2.2)
				_begin_special(b, "rush", true)
				return
			_finish_special(b, not hit)
		return

	fist_cd -= delta
	b.mission.set_status(DUEL_FOOTWORK_STATUS)
	if fist_cd <= 0.0 and menshen.position.distance_to(wu.position) < 175.0 and b.map.strike_open(menshen.position, wu.position,menshen.radius):
		var next_kind := "heavy" if (special_index + 1) % 2 == 1 else "rush"
		if phase2_triggered:
			combo_pending = ((special_index + 1) % 2 == 1)
		_begin_special(b, next_kind)


func _begin_special(b, forced_kind := "", follow_up := false) -> void:
	if follow_up:
		b.mission.events["menshen_follow_up"] = true
	else:
		b.mission.events.erase("menshen_follow_up")
	fist_cd = 3.4 if phase2_triggered else 4.0
	special_index += 1
	special_kind = forced_kind if not forced_kind.is_empty() else ("heavy" if special_index % 2 == 1 else "rush")
	step_serial = -1
	opening_serial = -1
	step_travel = 0.0
	fist_at = wu.position
	rush_from = menshen.position
	rush_end = b.map.limit_displacement(rush_from, rush_from + rush_from.direction_to(wu.position) * 190.0, "land", menshen.radius)
	fist_windup = WINDUP_HEAVY if special_kind == "heavy" else WINDUP_RUSH
	menshen.apply_stun(fist_windup + 0.1)
	menshen._face_dir(wu.position - menshen.position, true)
	menshen.set_meta("story_pose", "windup" if special_kind == "heavy" else "rush_windup")
	fist_marker = DuelTell.new()
	fist_marker.kind = special_kind
	fist_marker.extent = rush_from.distance_to(rush_end)
	fist_marker.set_meta("tell_kind", special_kind)
	fist_marker.position = fist_at if special_kind == "heavy" else rush_from
	if special_kind == "rush":
		fist_marker.rotation = (rush_end - rush_from).angle()
	fist_marker.z_index = 3449
	b.fx_root.add_child(fist_marker)
	b.map.sync_render_position(fist_marker)
	b.msg("重拳！踏步后继续跑出红圈！" if special_kind == "heavy" else "俯身直冲！横移让路破架！", 1.8)


func _finish_special(b, missed: bool, record_dodge := true) -> void:
	b.mission.events.erase("menshen_follow_up")
	_clear_tell()
	menshen.remove_meta("story_pose")
	combo_pending = false
	if missed:
		opening_serial = special_index
		exposed_left = 2.4
		menshen._damage_reduction_sources.erase(BRACE_SOURCE)
		menshen._refresh_damage_reduction()
		menshen.apply_stun(1.2)
		b.mission.set_status(_counter_status(b))
		if record_dodge:
			dodged = true
			if special_kind == "heavy":
				heavy_dodges += 1
			else:
				rush_dodges += 1
			var notice := Localize.text("蒋门神招式落空，护架大开！")
			if not b.mission.mark("dodge_" + special_kind, notice):
				b.msg(notice, 2.2)
		else:
			b.msg("冲撞受阻，趁机反击！", 2.0)
	else:
		step_serial = -1
		menshen.apply_stun(0.45)
		b.msg("重拳命中！下次见红圈立即滑步躲开。" if special_kind == "heavy" else "冲撞命中！下次见预警横移让路。", 2.2)


func _clear_tell() -> void:
	if is_instance_valid(fist_marker):
		fist_marker.queue_free()
	fist_marker = null


func on_unit_died(b, u) -> void:
	if u in thugs:
		thugs.erase(u)
		return
	super.on_unit_died(b, u)


func _set_menshen_subdued(b) -> void:
	if victory or st == RETURN_SHOP:
		return
	charge_running = false
	opening_serial = -1
	fist_windup = 0.0
	exposed_left = 0.0
	step_serial = -1
	combo_pending = false
	menshen._charge_t = 0.0
	menshen._charge_dash = 0.0
	menshen.remove_meta("story_pose")
	_clear_tell()
	# 若尚有残余打手，立即一并喝退散去
	for t in thugs.duplicate():
		if is_instance_valid(t) and t.hp > 0.0:
			t.resolve_story("retreated")
	thugs.clear()
	st = RETURN_SHOP
	wu.order_stop()
	wu.stance = SagaUnit.STANCE_PASSIVE
	# 击败即胜：蒋门神当场跪地告饶、立誓三件事、快活林即刻归还施恩，彻底砍除 27s 施恩跑图！
	sign.display_name = "施恩酒肉店·已收回"
	b.mission.mark("menshen_subdued", "蒋门神被武松打倒在地，抱头告饶。")
	b.mission.mark("terms", "蒋忠当场应下三件事：归还酒店家当、向快活林众豪杰赔话、即刻离开孟州。")
	b.mission.mark("restore_shop", "施恩当场收回快活林酒肉店，蒋门神狼狈离去。")
	victory = true
	b.mission.events.erase("menshen_follow_up")
	if b.mission.has_event("mengzhou_signature"):
		b.win("玉环步接鸳鸯脚，蒋门神告饶，快活林归还施恩！")
	else:
		b.win("蒋门神当场告饶，快活林归还施恩。")


func _sync_controls(b) -> void:
	if st in [STEP_DRILL, SHOWDOWN] and b.phase == b.Phase.FIGHT and not b.hud.touch_ui:
		var cheer_btn: Button = b.mission.find_level_button(SHI_CHEER_BUTTON)
		if cheer_btn == null:
			cheer_btn = b.mission.add_level_button(SHI_CHEER_BUTTON, "施恩 · 递酒助威", "施恩在阵外高声助威递酒，立即为武松恢复 55 点气血并提速 4 秒（冷却 14 秒）。")
			cheer_btn.get_parent().move_child(cheer_btn, 0)
			b.mission.reveal_primary_level_button()
		cheer_btn.disabled = shi_cheer_cd > 0.0 or not is_instance_valid(shi) or shi.hp <= 0.0
	if controls_generation == b.mission._generation:
		return
	controls_generation = b.mission._generation
	b.mission.add_level_button("forest_wu", Localize.format_text("选中 · %s", wu.display_name))
	b.mission.add_level_button("forest_shi", Localize.format_text("选中 · %s", shi.display_name))
	b.mission.add_map_locator("快活林酒肉店", SIGN)


func _next_road_drink() -> String:
	for index in range(taverns.size()):
		if not taverns[index].drunk:
			return "drink_%d" % index
	return ""


func refresh_road_controls(b) -> void:
	if st != ROAD or b.phase != b.Phase.FIGHT or b.hud.touch_ui:
		return
	var changed := false
	var challenge: Button = b.mission.find_level_button(ROAD_PROVOKE_BUTTON)
	if challenge == null:
		challenge = b.mission.add_level_button(ROAD_PROVOKE_BUTTON, "到店寻衅", "派武松径赴快活林店前佯醉寻衅，激出蒋家打手与蒋门神。")
		challenge.get_parent().move_child(challenge, 0)
		changed = true
	var drink: Button = b.mission.find_level_button(ROAD_DRINK_BUTTON)
	var next_id := _next_road_drink()
	if next_id.is_empty():
		if drink != null:
			drink.get_parent().remove_child(drink)
			drink.queue_free()
	else:
		var desktop := DesktopHost.supported
		var label: String = ROAD_DRINK_LABELS[next_id] if desktop else "去下一家饮酒"
		var hint := NEXT_DRINK_HINT
		if drink == null:
			drink = b.mission.add_level_button(ROAD_DRINK_BUTTON, label, hint)
			drink.get_parent().move_child(drink, 0)
			changed = true
		elif desktop:
			var descriptor: Dictionary = drink.get_meta(b.mission.PRESENTATION_META)
			descriptor.label = label
			descriptor.tooltip = hint
			Localize.bind_text(drink, label)
			Localize.bind_text(drink, hint, &"tooltip_text")
		if desktop:
			for id in ROAD_DRINK_LABELS:
				var action: Dictionary = b.mission.actions.get(id, {})
				var row: Button = action.get("button")
				if not is_instance_valid(row) or action.done:
					continue
				if not action.has("blocked_reason"):
					row.tooltip_text = Localize.text(DRINK_ROW_HINT)
				var handler := _on_drink_row_input.bind(b, id, row)
				if not row.gui_input.is_connected(handler):
					row.gui_input.connect(handler)
	if changed:
		b.mission.reveal_primary_level_button()


func action_locator_hint(action_id: String) -> String:
	return DRINK_ROW_HINT if st == ROAD and DesktopHost.supported and ROAD_DRINK_LABELS.has(action_id) else ""


func _on_drink_row_input(event: InputEvent, b, id: String, row: Button) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_RIGHT:
		return
	row.accept_event()
	if event.pressed and not row.disabled and not row.get_tree().paused and st == ROAD \
			and b.phase == b.Phase.FIGHT and b._gameplay_rng_issue.is_empty():
		_order_task(b, wu, id, "武松正前往选定的酒望。")


func _has_task_order(b, actor: SagaUnit, action_id: String) -> bool:
	return is_instance_valid(actor) and (b.mission.active_action_id == action_id or (
		(actor.mission_order_active or actor.mission_order_arrival_t > 0.0)
		and b.mission._nearest_clicked_action(actor.mission_order_target) == action_id))


func _order_task(b, actor: SagaUnit, action_id: String, feedback: String) -> void:
	var action: Dictionary = b.mission.actions.get(action_id, {})
	if action.is_empty() or action.done or not b.mission._valid_action_actor(actor, action) or _has_task_order(b, actor, action_id):
		return
	var target: Vector2 = b.map.cell_to_world(action.cell)
	var path: PackedVector2Array = b.map.find_path(actor.position, target, actor.faction, actor.movement_profile)
	if not String(action.get("blocked_reason", "")).is_empty() or path.is_empty() \
			or b.mission._nearest_clicked_action(target) != action_id or path[-1].distance_to(target) > float(action.reach) \
			or not b.map._segment_open(path[-1], target, actor.movement_profile):
		b.mission.set_feedback("暂时走不到旗标。请清开道路或手动改道。")
		return
	var group := [actor]
	b._stamp_manual(group)
	actor.order_move(target)
	b._stamp_mission_move(group, target)
	Sfx.play("order")
	b.mission.set_feedback(feedback)


func activate_mission_button(b, button_id: String) -> void:
	if button_id == SHI_CHEER_BUTTON:
		_trigger_shi_cheer(b)
		return
	if button_id in [ROAD_DRINK_BUTTON, ROAD_PROVOKE_BUTTON]:
		if st == ROAD and not b.hud.touch_ui and b._gameplay_rng_issue.is_empty():
			if button_id == ROAD_DRINK_BUTTON:
				_order_task(b, wu, _next_road_drink(), "武松正前往下一处酒望。")
			else:
				_order_task(b, wu, "provoke", "武松正大步赶往快活林店前。")
		return
	var actor = wu if button_id == "forest_wu" else (shi if button_id == "forest_shi" else null)
	if is_instance_valid(actor) and actor.hp > 0.0:
		b.select_single(actor, false)
		b.center_camera_cell(b.map.world_to_cell(actor.position))


func campaign_debrief(mission) -> Array[Dictionary]:
	return [
		{"source": "酒望 · 饮酒 %d/4 处（%s）", "args": [drunk, _wine_names()]},
		{"source": "破招命中 %d 次 · %s", "args": [counter_hits, "玉环步接鸳鸯脚破招" if mission.has_event("mengzhou_signature") else "未触发玉环步接鸳鸯脚"]},
		{"source": "快活林 · %s", "args": ["已当场交还施恩" if mission.has_event("restore_shop") else "尚未收回"]},
	]


func top_status(b) -> String:
	if st == ROAD:
		return Localize.format_text("醉打蒋门神 | 无三不过望 %d/4 · %s", [drunk, _wine_names()])
	if st == STEP_DRILL:
		var remain := thugs.filter(func(t): return is_instance_valid(t) and t.hp > 0.0 and not t._dying).size()
		return Localize.format_text("闹酒店 | 剩余蒋家打手 %d 名 · %s", [remain, _wine_names()])
	if charge_running:
		return "蒋门神冲撞中 · 横移避开破架"
	if exposed_left > 0.0:
		# 顶栏只讲破绽时间与已命中次数。移动的出招提示在场中，每帧读取当前槽位。
		return Localize.format_text("破绽 %.1f秒 · 破招命中 %d 次", [exposed_left, counter_hits])
	if fist_windup > 0.0:
		if special_kind == "heavy":
			return Localize.format_text("沉肩重拳 %.1f秒后落下 · 滑步离圈", fist_windup)
		return Localize.format_text("俯身冲撞 %.1f秒后突进 · 横移让路", fist_windup)
	var p2_tag := " · 二阶段连招" if phase2_triggered else ""
	return Localize.format_text("醉打蒋门神 | %s%s | 破招 %d 次", [_wine_names(), Localize.text(p2_tag), counter_hits])


class DuelTell extends Node2D:
	var kind := "heavy"
	var progress := 0.0
	var extent := 190.0
	func _rush_outline(radius: float) -> PackedVector2Array:
		var outline := PackedVector2Array()
		for step in range(17):
			outline.append(Vector2.from_angle(PI / 2 + step * PI / 16) * radius)
		for step in range(17):
			outline.append(Vector2(extent, 0) + Vector2.from_angle(-PI / 2 + step * PI / 16) * radius)
		return outline

	func _draw() -> void:
		var color := Color("efb94a").lerp(Color("ef492b"), clampf(progress, 0, 1))
		if kind == "heavy":
			draw_circle(Vector2.ZERO, HEAVY_RADIUS, Color(color, 0.14 + progress * 0.14))
			draw_arc(Vector2.ZERO, HEAVY_RADIUS, 0, TAU, 64, color, 2.5)
			draw_arc(Vector2.ZERO, HEAVY_RADIUS - 8, -PI / 2, -PI / 2 + maxf(0.01, progress) * TAU, 64, color, 4)
		elif extent > MIN_RUSH_TRAVEL:
			var battle = get_parent().get_parent().get_parent()
			var radius := RUSH_WIDTH * 0.5
			for actor in [battle.level.wu, battle.level.shi]:
				if is_instance_valid(actor):
					radius = maxf(radius, RUSH_WIDTH * 0.5 + actor.radius)
			var shape := _rush_outline(radius)
			draw_colored_polygon(shape, Color(color, 0.15))
			shape.append(shape[0])
			draw_polyline(shape, color, 2.5)
			draw_line(Vector2(0, 0), Vector2(extent * progress, 0), color, 5)
