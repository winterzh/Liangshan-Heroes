extends Node

const MENU = preload("res://scenes/menu.tscn")
const SLOT = preload("res://scripts/run_slot_store.gd")
const BATTLE = preload("res://scripts/battle.gd")
var level_id := ""
var stage := ""
var report_path := ""
var report := {}
var flow: Node
var outcome := {}
var finished := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	stage = OS.get_environment("LSH_ACCEPT_STAGE")
	level_id = OS.get_environment("LSH_ACCEPT_LEVEL")
	report_path = OS.get_environment("LSH_ACCEPT_REPORT")
	report = {"stage": stage, "level_id": level_id, "source_build": OS.get_environment("LSH_SOURCE_BUILD"), "variant": OS.get_environment("LSH_SAVE_VARIANT"), "pid": OS.get_process_id(), "checks": []}
	_run.call_deferred()

func expect(name: String, passed: bool, detail: Variant = null) -> bool:
	report.checks.append({"test": name, "passed": passed, "detail": detail})
	if not passed:
		print("REVIEW_FAIL ", name, " ", detail)
	return passed

func finish() -> void:
	if finished:
		return
	finished = true
	report["passed"] = not report.checks.is_empty() and report.checks.all(func(x): return x.passed)
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "", true, true))
		f.close()
	if stage not in ["seed", "resume_resave"] or not bool(report.get("save_requested", false)) or not report.passed:
		get_tree().quit(0 if report.passed else 1)

func until(test: Callable, limit := 25000) -> bool:
	var deadline := Time.get_ticks_msec() + limit
	while not bool(test.call()) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return bool(test.call())

func press(button: Variant, what: String) -> bool:
	if not expect(what, is_instance_valid(button) and button is Button and button.is_visible_in_tree() and not button.disabled,
			button.text if is_instance_valid(button) and button is Button else ""):
		return false
	button.pressed.emit()
	return true

func text_button(parent: Node, token: String) -> Button:
	for obj in parent.find_children("*", "Button", true, false):
		if obj.is_visible_in_tree() and obj.text.contains(token):
			return obj
	return null

func found_battle() -> bool:
	var scene := get_tree().current_scene
	return is_instance_valid(scene) and scene.get_script() == BATTLE

func current_battle() -> Node:
	if not expect("actual battle entry", await until(found_battle, 45000), flow.last_result.get("code", "")):
		return null
	var b := get_tree().current_scene
	var context: Dictionary = b._official_context
	expect("correct encounter", context.get("waves", 0) == 30 if level_id == "classic30" else context.get("level_id", "") == level_id, context)
	return b

func start(b: Node) -> bool:
	for _index in range(24):
		if b.phase == b.Phase.FIGHT:
			break
		if b.hud._intro_root.visible:
			if not press(b.hud._intro_btn, "advance introduction"):
				return false
		elif b.phase == b.Phase.DEPLOY:
			b.hud._on_start_pressed()
		await get_tree().process_frame
	return expect("standard game enters fight", await until(func(): return b.phase == b.Phase.FIGHT, 8000), b.phase)

func prepare_entry(menu: Node) -> bool:
	if level_id == "classic30":
		if not press(text_button(menu, "驻守战"), "defense menu"):
			return false
		await get_tree().process_frame
		if OS.get_environment("LSH_SAVE_VARIANT") == "combat":
			if not expect("combat fixture uses supported manual defense", not Campaign.ai_friendly): return false
		return press(text_button(menu, "30 关 · 经典"), "classic 30")
	if not press(text_button(menu, "开始战役"), "open campaign from main menu"):
		return false
	await get_tree().process_frame
	if OS.get_environment("LSH_SOURCE_BUILD") == "27252273" and stage == "seed":
		var idx := Campaign.index_for_id(level_id)
		var title: String = Campaign.LEVELS[idx]["title"]
		for label in menu.find_children("*", "Label", true, false):
			if label.text == title and label.is_visible_in_tree():
				var btn := text_button(label.get_parent(), "出 征")
				if btn != null: return press(btn, "legacy chapter card")
		return expect("legacy chapter card", false, title)
	var map := menu.find_child("CampaignMapView", true, false)
	if not expect("eight-act map", is_instance_valid(map)):
		return false
	if not press(map.find_child("MapNode_" + level_id, true, false), "pick story node"):
		return false
	await get_tree().process_frame
	if menu.find_child("BriefingLaunch", true, false) == null:
		if not press(map.find_child("MapLaunchBtn", true, false), "open selected battle briefing"):
			return false
	await get_tree().process_frame
	var launch := menu.find_child("BriefingLaunch", true, false) as Button
	if not expect("briefing launch button accessible", is_instance_valid(launch) and launch.is_visible_in_tree() and not launch.disabled):
		return false
	var vp := get_viewport().get_visible_rect()
	var lrect := launch.get_global_rect()
	expect("briefing sortie inside viewport", vp.encloses(lrect), str(lrect))
	launch.pressed.emit()
	return true

func click_in_battle(b: Node, p: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = b.get_canvas_transform() * b.to_screen(p)
	event.global_position = event.position
	b._unhandled_input(event)

func move_from_opening(b: Node) -> bool:
	var hero: Variant
	var destination := Vector2.ZERO
	for u in b.units:
		if u.faction != 0 or u.hp <= 0 or not u.is_hero or u.is_building or u.is_captive or u.garrisoned or u.story_outcome != "":
			continue
		for dir in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0)]:
			var p: Vector2 = b.map.cell_to_world(b.map.world_to_cell(u.position) + dir)
			var screen: Vector2 = b.get_canvas_transform() * b.to_screen(p)
			var from_screen: Vector2 = b.get_canvas_transform() * b.to_screen(u.position)
			if not get_viewport().get_visible_rect().has_point(screen) or not get_viewport().get_visible_rect().has_point(from_screen):
				continue
			if p.distance_to(u.position) > 12 and b.map._segment_open(u.position, p, u.movement_profile):
				hero = u
				destination = p
				break
		if is_instance_valid(hero):
			break
	if not expect("visible controllable hero and reachable ground", is_instance_valid(hero)):
		return false
	var initial: Vector2 = hero.position
	click_in_battle(b, initial, MOUSE_BUTTON_LEFT, true)
	click_in_battle(b, initial, MOUSE_BUTTON_LEFT, false)
	if not expect("left-click selects intended hero", hero in b.selection, str(hero.display_name)):
		return false
	click_in_battle(b, destination, MOUSE_BUTTON_RIGHT, true)
	var moved := await until(func(): return is_instance_valid(hero) and hero.position.distance_to(initial) >= 8.0, 6000)
	return expect("right-click produces visible movement", moved)

func world_summary(b: Node) -> Dictionary:
	var captured: Dictionary = b.capture_gameplay_rng()
	expect("paused RNG capture", captured.ok, captured.get("code", ""))
	var rng := {}
	if captured.ok:
		var decoded: Dictionary = load("res://scripts/run_state_value_codec.gd").new().decode(captured.record)
		expect("RNG record decodes", decoded.ok)
		if decoded.ok:
			rng = {"seed": str(decoded.value.seed), "state": str(decoded.value.state), "calls": str(decoded.value.calls)}
	var out := {"tick": b._run_clock._next_tick, "gold": b.gold, "wood": b.wood,
		"unit_count": b.units.size(), "kills": b.kills, "rng": rng, "context": b._official_context.duplicate(true)}
	if level_id == "classic30": out["wave"] = b.level._wave
	if _support_checkpoint():
		out.support = _support_sample(b)
	return out

func save_and_exit_battle(battle: Node, label: String) -> void:
	expect("continue is enabled", flow.is_enabled())
	battle._open_pause()
	await get_tree().process_frame
	report["world_at_save"] = world_summary(battle)
	flow.operation_finished.connect(func(result: Dictionary):
		report["save_requested"] = true
		expect(label + " wrote successfully", result.get("ok", false), result.get("code", ""))
		var disk: Dictionary = SLOT.new().read_slot()
		expect(label + " parses cleanly", disk.get("ok", false), disk.get("code", ""))
		finish(), CONNECT_ONE_SHOT)
	if not press(battle.hud.find_child("SaveAndExit", true, false), "Save and exit via pause menu"):
		finish()
	elif not await until(func(): return finished or flow.phase == flow.Phase.ERROR, 60000):
		expect("wait for durable save", false)
		finish()
	elif not finished:
		expect("wait for durable save", false, flow.last_result.get("code", ""))
		finish()

func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	Settings.edge_scroll = false
	flow = get_node("/root/ContinueFlow")
	if not expect("isolated Windows Vulkan export", OS.get_name() == "Windows" and DisplayServer.get_name() == "Windows" and RenderingServer.get_current_rendering_driver_name() == "vulkan" and OS.get_user_data_dir().replace("\\", "/").begins_with(OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\", "/") + "/appdata/")):
		finish()
		return
	if not expect("startup recovers and accepts commands", await until(func(): return flow.can_launch(), 55000), flow.last_result.get("code", "")):
		finish()
		return
	var menu := MENU.instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await get_tree().process_frame
	if stage == "obsolete":
		var slot_file: String = SLOT.new().directory.path_join("record_0000000001.json")
		var before := FileAccess.get_sha256(slot_file)
		var records: Dictionary = Campaign.records.duplicate(true)
		await until(func():return is_instance_valid(menu.find_child("ContinueBattle", true, false)), 25000)
		if not press(menu.find_child("ContinueBattle", true, false), "continue legacy campaign"): finish(); return
		await until(func():return flow.phase == flow.Phase.ERROR or found_battle(), 50000)
		expect("obsolete campaign receives correct chapter notice", flow.phase == flow.Phase.ERROR and flow.last_result.get("code") == "CAMPAIGN_REWORK_SLOT_OBSOLETE" and flow.last_result.get("level_id") == level_id, flow.last_result.get("code"))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("obsolete.png"))
		expect("obsolete slot bytes unchanged", before.length() == 64 and FileAccess.get_sha256(slot_file) == before)
		expect("chapter progress retained", Campaign.records == records)
		if press(flow.find_child("RestartReworkedChapter", true, false), "restart same chapter"):
			var fresh := await current_battle()
			if fresh != null: await start(fresh)
		expect("old slot retained after new sortie", FileAccess.get_sha256(slot_file) == before)
		finish()
		return
	if stage in ["resume_resave", "resume_verify"]:
		flow.operation_finished.connect(func(result: Dictionary): outcome = result.duplicate(true))
		await until(func():
			var b := menu.find_child("ContinueBattle", true, false)
			return is_instance_valid(b) and b.is_visible_in_tree() and b.has_meta(&"continue_slot_context")
		, 25000)
		var cont_btn := menu.find_child("ContinueBattle", true, false) as Button
		if not press(cont_btn, "continue from saved battle"):
			finish()
			return
		await until(func(): return found_battle() or flow.phase == flow.Phase.ERROR, 50000)
		var restored := await current_battle()
		if restored == null:
			expect("continue succeeded", false, flow.last_result.get("code", ""))
			finish()
			return
		expect("continue succeeded cleanly", outcome.get("ok", false), outcome.get("code", ""))
		expect("restored game remains paused until player resumes", get_tree().paused)
		var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("LSH_EXPECTED_REPORT")))
		var actual := world_summary(restored)
		report["world_restored"] = actual
		expect("restored economy, actors, progress and GameplayRNG match save", before is Dictionary and before.has("world_at_save") and JSON.parse_string(JSON.stringify(actual, "", true, true)) == before.world_at_save, {"actual":actual, "expected":before.get("world_at_save", {})})
		var tick: int = restored._run_clock._next_tick
		if get_tree().paused:
			restored._close_pause()
		expect("restored simulation advances", await until(func(): return restored._run_clock._next_tick > tick + 20, 8000))
		if _support_checkpoint() and OS.get_environment("LSH_SAVE_VARIANT")=="zhu_cover":
			var unit = restored.units.filter(func(u):return u._damage_reduction_t>0).front()
			if expect("protection resumed below five seconds", is_instance_valid(unit) and unit._damage_reduction_t<5):
				var time_before: float = unit._damage_reduction_t
				unit.take_damage(7.0,null,false,true)
				restored.level._cover_advance(restored)
				expect("new contact cannot refill spent protection", unit._damage_reduction_t == time_before)
				expect("resumed protection expires",await until(func():return unit._damage_reduction_t<=0.0,7500))
				restored.level._cover_advance(restored)
				expect("single use remains spent",unit._damage_reduction_t<=0.0 and restored.mission.has_event("campaign_tactic_spent"))
		if stage == "resume_resave":
			await save_and_exit_battle(restored, "candidate re-save")
			return
		finish()
		return

	if stage == "seed" and _support_checkpoint() and level_id == "level3":
		var special := OS.get_environment("LSH_SAVE_VARIANT") not in ["zhu_pre","zhu_cover"]
		var rec := {"cleared":true, "story_complete":false, "contract_version":2,
			"best_done":1, "story_total":4, "best_goal_ids":["bailong_meeting" if special else "free_both"]}
		Campaign.records["level2"] = Campaign._normalize_record(rec,"level2")
	if not await prepare_entry(menu):
		finish()
		return
	var battle := await current_battle()
	if battle == null or not await start(battle):
		finish()
		return
	if stage == "seed":
		if OS.get_environment("LSH_SAVE_VARIANT") == "combat":
			# Ordinary player commands only: recruit, gather, and attack. Full AI
			# management is intentionally outside the released save contract.
			var hall = battle.level.hall
			var mine
			for unit in battle.units:
				if unit.key == "gold_mine": mine = unit
			if not expect("recruit first defender normally", battle.queue_train(hall, "lin_chong", false)): finish(); return
			for unit in battle.units:
				if unit.key == "lou_luo" and is_instance_valid(mine): unit.order_gather(mine)
			Engine.time_scale = 4.0
			var deadline := Time.get_ticks_msec() + 150000
			var second_queued := false
			var command_tick := -60
			while battle.kills == 0 and battle.phase == battle.Phase.FIGHT and Time.get_ticks_msec() < deadline:
				if not second_queued: second_queued = battle.queue_train(hall, "lu_zhishen", false)
				if battle._run_clock._next_tick >= command_tick + 30:
					command_tick = battle._run_clock._next_tick
					var enemy
					for unit in battle.units:
						if unit.faction == 1 and unit.hp > 0.0 and not unit.is_building and not unit.is_resource: enemy = unit; break
					if is_instance_valid(enemy):
						for unit in battle.units:
							if unit.faction == 0 and unit.hp > 0.0 and (unit.is_hero or unit.key == "liang_dao"):
								# Preserve the normal attack/cast windup instead of restarting it
								# every half-second with repeated identical orders.
								if not is_instance_valid(unit._target) or unit._target.hp <= 0.0:
									unit.order_attack(enemy, false, true)
				await get_tree().process_frame
			var fighting: bool = battle.kills > 0
			Engine.time_scale = 1.0
			var enemies := 0
			for unit in battle.units:
				if is_instance_valid(unit) and unit.faction == 1 and unit.hp > 0.0: enemies += 1
			var live_combat: bool = fighting and battle.phase == battle.Phase.FIGHT and battle.kills > 0 and enemies > 0
			report["combat"] = {"phase":battle.phase, "tick":battle._run_clock._next_tick, "kills":battle.kills,"enemies":enemies,"rng_fault":battle.gameplay_rng_fault(), "wave":battle.level._wave}
			if is_instance_valid(battle.hud._end_sub): report.combat["ending"] = battle.hud._end_sub.text
			expect("natural classic combat has kills and living enemies", live_combat, report.combat)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("combat.png"))
			if not live_combat: finish(); return
		var t0: int = battle._run_clock._next_tick
		await until(func(): return battle._run_clock._next_tick > t0 + 30, 5000)
		if _support_checkpoint():
			var checkpoint := OS.get_environment("LSH_SAVE_VARIANT")
			if level_id == "level2":
				var l = battle.level
				var leader = l._named_hero("chao_gai")
				l._uprising(battle, leader)
				for executioner in l.executioners:
					if l.active(executioner): executioner.take_damage(100000.0,leader,false,true)
				if not expect("execution actually stopped before releasing captives",await until(func():return l.execution_halted,5000)):
					finish()
					return
			_support_seed(battle, checkpoint)
			if level_id == "level2":
				# Let the queued bound actors leave the scene before the save barrier.
				await get_tree().process_frame
				await get_tree().process_frame
			if checkpoint == "zhu_cover":
				var shield_tick: int = battle._run_clock._next_tick
				await until(func(): return battle._run_clock._next_tick > shield_tick + 90, 8000)
				expect("save during partially spent protection",battle.units.any(func(u):
					return u._damage_reduction_t>0 and u._damage_reduction_t<5 and is_equal_approx(u._damage_reduction,0.2)))
		await save_and_exit_battle(battle, OS.get_environment("LSH_SOURCE_BUILD") + " seed save")
		return
	if level_id != "classic30":
		await move_from_opening(battle)
	var sim_start: int = battle._run_clock._next_tick
	var seconds := int(OS.get_environment("LSH_ACCEPT_SECONDS"))
	await until(func(): return battle.phase == battle.Phase.END or battle._run_clock._next_tick >= sim_start + seconds * 60, (seconds + 15) * 1000)
	expect("normal-speed battle advances cleanly", battle.phase == battle.Phase.END or battle._run_clock._next_tick >= sim_start + seconds * 60, battle._run_clock._next_tick - sim_start)
	report["phase"] = battle.phase
	finish()


func _support_checkpoint() -> bool:
	var variant := OS.get_environment("LSH_SAVE_VARIANT")
	return (level_id == "level2" and variant in ["jiang_before","jiang_met","jiang_dock","jiang_wounded"]) \
		or (level_id == "level3" and variant in ["zhu_pre","zhu_cover","zhu_scout","zhu_return","zhu_prison"])

# For candidate campaign checkpoints only. Never synthesize progress when
# verifying historical packages, or when continuing a previously saved slot.
func _support_sample(b: Node) -> Dictionary:
	var l = b.level
	var state := {"events":b.mission.events.keys(), "units":[], "goals":[],
		"stage":b.mission.stage_id, "elapsed":snappedf(l.elapsed,0.001)}
	state.events.sort()
	for u in b.units:
		if not is_instance_valid(u): continue
		state.units.append([str(u.entity_id), u.key, u.story_outcome, snappedf(u.hp,0.01),
			snappedf(u.position.x,0.01),snappedf(u.position.y,0.01),snappedf(u._damage_reduction_t,0.01),
			snappedf(u._damage_reduction,0.01),u._hold_order_active])
	for goal in b.mission.story_goals: state.goals.append([goal,b.mission.story_goals[goal].state])
	if level_id == "level3":
		state.encounter = [l.defense_state,snappedf(l.defense_elapsed,0.001),snappedf(l.feint_window,0.001),
			l.raids_sent,l.inside_open,l.prisoners_freed,l.manor_fallen]
	elif level_id == "level2":
		state.encounter = [l.meeting,l.rally,l.pursuit_wave,snappedf(l.pursuit_left,0.001),l.pursuit_sent]
	return state


func _support_seed(b: Node, variant: String) -> void:
	var l = b.level
	var m = b.mission
	report.fixture = "Checkpoint boundary setup via stage actions, actor placement, or contact. Not a campaign victory."
	if level_id == "level2":
		expect("only dock guard", m.has_event("campaign_tactic:dock_guard"))
		l._free(b,true)
		l._free(b,false)
		if variant == "jiang_before":
			var courier = l._report_guard()
			var before: float = l.pursuit_left
			if expect("live courier dispatched", is_instance_valid(courier) and l._report_open(m)):
				courier.take_damage(100000.0,null,false,true)
				l._update_pursuit_report(b)
				l._update_pursuit_report(b)
				expect("interception delays pursuit exactly once", m.has_event(l.REPORT_CUT) and is_equal_approx(l.pursuit_left, before+12.0) and not m.has_event(l.REPORT_DELIVERED))
		if variant == "jiang_wounded":
			l._named_hero("zhang_heng").take_damage(100000.0,null,false,true)
			expect("withdrawal changes route", m.has_event("jiangzhou_named_lost") and not l._can_order_bailong(b))
		if variant in ["jiang_met","jiang_dock"]:
			for u in l._bailong_party(): u.position = b.map.cell_to_world(l.BAILONG)
			l.recheck_mission_state(b)
			expect("temple meeting", l.meeting)
		if variant == "jiang_dock":
			for u in [l.song_freed,l.dai_freed]: u.position = b.map.cell_to_world(l.DOCK)
			l.recheck_mission_state(b)
			expect("both aboard with survivors still at large", l.rally and not l.victory)
		return
	var reinforcement := variant in ["zhu_pre","zhu_cover"]
	var key := "south_camp" if reinforcement else "old_friends"
	expect("only requested tactic", m.has_event("campaign_tactic:"+key))
	if reinforcement:
		if variant=="zhu_cover":
			var squad: Array = b.units.filter(func(u): return m.has_event("zhu_advance_%d" % u.entity_id))
			if not expect("six identified soldiers", squad.size()==6): return
			squad[0].take_damage(7.0,null,false,true)
			l._cover_advance(b)
			expect("first contact has remaining time", squad.all(func(u): return u._damage_reduction_t>0.0) and m.has_event("campaign_tactic_spent"))
		else:
			expect("first contact still available", not m.has_event("campaign_tactic_spent"))
		return
	l._introduce_sun(b)
	for u in [l.song,b.find_unit("lin_chong")]:
		u.position = b.map.cell_to_world(l.MAIN_GATE + Vector2i(3,0))
	for i in 12: l._feint_tick(b,0.5)
	expect("extended feint active", l.feint_window==29.0 and m.has_event("campaign_tactic_spent"))
	if variant=="zhu_return":
		for u in [l.song,b.find_unit("lin_chong")]: u.position = b.map.cell_to_world(l.CAMP)
		for i in 28: l._feint_tick(b,0.5)
		expect("returning guards", l.defense_state=="returning")
	if variant=="zhu_prison":
		l.enemy_base.take_damage(100000.0,null,false,true)
		expect("rescue still pending", l.manor_fallen and not l.prisoners_freed)
