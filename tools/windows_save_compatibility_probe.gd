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

func _source_scan_limit(packaged_ms: int) -> int:
	# Only editor launches scan individual source files at these barriers.
	return 120000 if OS.has_feature("editor") else packaged_ms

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
	if not expect("actual battle entry", await until(found_battle, _source_scan_limit(45000)), flow.last_result.get("code", "")):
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
	elif not await until(func(): return finished or flow.phase == flow.Phase.ERROR, _source_scan_limit(60000)):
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
	if not expect("startup recovers and accepts commands", await until(func(): return flow.can_launch(), _source_scan_limit(55000)), flow.last_result.get("code", "")):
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
		await _obsolete_languages(slot_file,before,records)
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
		await until(func(): return found_battle() or flow.phase == flow.Phase.ERROR, _source_scan_limit(50000))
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
		if _support_checkpoint() and OS.get_environment("LSH_SAVE_VARIANT") in HERO_CHECKPOINTS:
			await RenderingServer.frame_post_draw
			expect("checkpoint view after continue",get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("resumed.png"))==OK)
			await _verify_hero_resume(restored,OS.get_environment("LSH_SAVE_VARIANT"))
		if stage == "resume_resave":
			await save_and_exit_battle(restored, "candidate re-save")
			return
		finish()
		return

	if stage=="seed" and _support_checkpoint() and level_id in ["level4","level8","level5"]:
		_battle_history(OS.get_environment("LSH_SAVE_VARIANT"))
	elif stage == "seed" and OS.get_environment("LSH_SAVE_VARIANT") in ["jiang_rally","jiang_cover","zhu_lin"]:
		_hero_history(OS.get_environment("LSH_SAVE_VARIANT"))
	elif stage == "seed" and _support_checkpoint() and level_id == "level3":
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
			if checkpoint in HERO_CHECKPOINTS:
				await _hero_seed(battle,checkpoint)
				if not report.checks.any(func(c):return not c.passed):
					var focus
					match level_id:
						"level6":focus=battle.level.lin_hero if battle.level.rescued else battle.level.lin_bound
						"level1":focus=battle.level.yang if checkpoint=="wine_check" or battle.level.cargo.is_empty() else battle.level.cargo.values().front()
						"level7":focus=battle.level.wu
						"level3":focus=battle.find_unit("lin_chong")
						"level5":
							focus=battle.level.prisoner if battle.level.landed else battle.level.carrier
							if not is_instance_valid(focus):focus=battle.find_unit("ruan_xiaoer_boat")
					if is_instance_valid(focus):
						battle.center_camera_cell(battle.map.world_to_cell(focus.position))
					for i in 3:await RenderingServer.frame_post_draw
					expect("checkpoint view before saving",get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("before.png"))==OK)
				if report.checks.any(func(c):return not c.passed):
					finish()
					return
			elif level_id == "level2":
				var l = battle.level
				var leader = l._named_hero("chao_gai")
				l._uprising(battle, leader)
				for executioner in l.executioners:
					if l.active(executioner): executioner.take_damage(100000.0,leader,false,true)
				if not expect("execution actually stopped before releasing captives",await until(func():return l.execution_halted,5000)):
					finish()
					return
			if checkpoint not in HERO_CHECKPOINTS: _support_seed(battle, checkpoint)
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


const HERO_CHECKPOINTS := {"gao_hall":"level5","gao_boat":"level5","gao_shore":"level5","gao_escort":"level5","gao_interrupted":"level5",
	"gao_ambush":"level5","gao_relief":"level5","gao_flanks":"level5","gao_fire":"level5","hooks_north":"level4","hooks_south":"level4","hooks_supply":"level4",
	"city_fire":"level8","city_escape":"level8","city_scout":"level8","city_wounded":"level8",
	"city_wu":"level8","city_rear":"level8","pine_wait":"level6","pine_escort":"level6","wine_check":"level1","wine_last":"level1","wine_relay":"level1",
	"wu_road":"level7","wu_duel":"level7","jiang_rally":"level2","jiang_cover":"level2","zhu_lin":"level3"}


func _support_checkpoint() -> bool:
	var variant := OS.get_environment("LSH_SAVE_VARIANT")
	if HERO_CHECKPOINTS.has(variant): return HERO_CHECKPOINTS[variant]==level_id
	return (level_id == "level2" and variant in ["jiang_before","jiang_met","jiang_dock","jiang_wounded"]) \
		or (level_id == "level3" and variant in ["zhu_pre","zhu_cover","zhu_scout","zhu_return","zhu_prison"])

# For candidate campaign checkpoints only. Never synthesize progress when
# verifying historical packages, or when continuing a previously saved slot.
func _support_sample(b: Node) -> Dictionary:
	var l = b.level
	var state := {"events":b.mission.events.keys(), "units":[], "goals":[],
		"stage":b.mission.stage_id, "elapsed":snappedf(b.mission.total_game_seconds,0.001)}
	state.events.sort()
	for u in b.units:
		if not is_instance_valid(u): continue
		state.units.append([str(u.entity_id), u.key, u.story_outcome, snappedf(u.hp,0.01),
			snappedf(u.position.x,0.01),snappedf(u.position.y,0.01),snappedf(u._damage_reduction_t,0.01),
			snappedf(u._damage_reduction,0.01),u._hold_order_active,
			snappedf(u._temp_move_boost_t,0.001),snappedf(u._invis_t,0.001),
			snappedf(maxf(u._temp_speed_t,0.0),0.001),snappedf(1.0-u.temp_speed,0.001)])
	for goal in b.mission.story_goals: state.goals.append([goal,b.mission.story_goals[goal].state])
	if level_id == "level3":
		state.encounter = [l.defense_state,snappedf(l.defense_elapsed,0.001),snappedf(l.feint_window,0.001),
			l.raids_sent,l.inside_open,l.prisoners_freed,l.manor_fallen]
	elif level_id=="level5":
		state.encounter=[l.elapsed,l.lure_started,l.fire_lit,l.burn_left,l.flagship_disabled,l.port_sealed,l.recovered,l.landed,l.capture_lost,l.core_ready,l.waves.duplicate(true)]
	elif level_id=="level4":
		state.encounter=[l.elapsed,l.lhm_killed,l.broken_count,l.drill_complete,l.waves.duplicate(true),l.riders.map(func(u):return [u.get_meta("wave_state"),u._stun_t] if is_instance_valid(u) else [])]
	elif level_id=="level8":
		state.encounter=[l.elapsed,l.prison_open,l.signaled,l.gate_open,l.rescued,l.signal_left,l.tower_silence_left,l.pursuit_warned,l.pursuit_t,l.pursuit_sent,l.spies.map(func(u):return u.get_meta("daming_suspicion") if is_instance_valid(u) else -1.0)]
	elif level_id=="level6":
		state.encounter=[l.st,l.exec_timer,l.lookback_t,l.rescued,l.escort_subdued.duplicate(),l.escort_killed,l.ambush_cleared,l.checkpoint_alerted,b.mission.story_contract_version]
	elif level_id=="level1":
		state.encounter=[l.st,l.drug_done,l.force_started,l.auto_haul,l.exposure,l.inspect_left,l.wake_left,l.wake_triggered,l.delivered,l._delivered_cart_indices(b),l.cargo.keys(),l.empty_cargo.keys()]
	elif level_id=="level7":
		state.encounter=[l.st,l.drunk,l.wine_stance,l.shi_cheer_cd,l.fist_cd,l.fist_windup,l.special_index,l.special_kind,l.phase2_triggered,l.exposed_left,l.step_serial,l.opening_serial,l.charge_running]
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



func _hero_history(variant:String) -> void:
	var source := "level6" if variant=="zhu_lin" else "level1"
	var version := 4 if variant=="zhu_lin" else 3
	var earned := variant=="jiang_cover"
	var rec := {"cleared":true, "story_complete":false, "contract_version":version,
		"best_done":1 if earned else 0, "story_total":3 if source=="level6" else 4, "best_goal_ids":["wine_scheme"] if earned else []}
	Campaign.records[source]=Campaign._normalize_record(rec,source)
	if variant=="zhu_lin":
		var prefs:Dictionary=Campaign.get("support_preferences")
		prefs[Campaign.cloud_owner+"/level3"]="lin_guard"


func _hero_seed(b:Node, variant:String) -> void:
	var l=b.level
	var mission=b.mission
	var rules=load("res://scripts/campaign_support.gd")
	report.fixture="Private save boundary. Stage actions and unit placement permitted. No completion or win inserted."
	if level_id=="level5":
		await _closing_seed(b,variant)
		return
	if level_id in ["level4","level8"]:
		await _front_seed(b,variant)
		return
	if level_id in ["level1","level6","level7"]:
		expect("hero chapter never deploys support",rules.selected(mission)=="")
	if level_id=="level6":
		if not expect("reach pine without a fight",await until(func():return is_instance_valid(l.lin_bound),22000)): return
		if variant=="pine_wait":
			_pine_status(b,true)
			expect("an active intervention window",l.exec_timer>3 and not l.rescued)
			return
		l.lu.position=b.map.cell_to_world(l.PINE)
		if not expect("staff intercepted",await until(func():return mission.has_event("stealth_intercept"),3000)): return
		for u in l.escorts.duplicate()+l.scouts.duplicate():
			if l._alive(u): u.take_damage(100000.0,l.lu,false,true)
		if not expect("rescue and release",await until(func():return l.rescued,5000)): return
		b.select_members([l.lu,l.lin_hero],false)
		b.minimap_order(b.map.cell_to_world(Vector2i(24,27)),false)
		var here: Vector2=l.escorts[0].position
		expect("subdued escorts follow Lin",await until(func():return l.escorts[0].position.distance_to(here)>8.0,8000))
		_pine_status(b,false)
		expect("one plea before save",mission.report.filter(func(row):return "师兄住手" in row).size()==1)
		return
	if level_id=="level7":
		l.on_mission_action(b,"drink_1",l.wu)
		if not expect("defensive wine active",l.wine_stance=="guard" and l.drunk==1): return
		if variant=="wu_duel":
			l.wu.position=l.menshen.position+Vector2(75,0)
			l._open_showdown(b,true)
			l.menshen.hp=l.menshen.max_hp*0.4
			l._trigger_shi_cheer(b)
			if not expect("duel reaches second phase",await until(func():return l.phase2_triggered and (l.fist_windup>0.0 or l.charge_running),12000)): return
			expect("cheer cooling down",l.shi_cheer_cd>0.0)
		return
	if level_id=="level1":
		if not expect("real inquiry",await until(func():return l.st==l.INQUIRY and mission.has_event("yang_inquired"),75000)):return
		if variant=="wine_check":
			# Historical executables also parse this file to seed old slots.
			# Only the new campaign checkpoint tests need cart captions.
			var captions=load("res://scripts/campaign_cart_captions.gd")
			var overlay=b.hud.get_node(captions.NODE_NAME)
			expect("resting tribute has no stacked labels",l.bundles.size()==11 and l.bundles.all(func(u):return captions.world_labels_owned(u) and not captions.wants_info(u)))
			var item=l.bundles[0]
			item.set_inspected(true)
			var cards:Array=overlay.compute_layout().filter(func(row):return row.kind=="cart")
			expect("inspect original load",captions.wants_info(item) and cards.size()==1 and cards[0].entity_id==item.entity_id and cards[0].text==Localize.text(item.display_name))
			await RenderingServer.frame_post_draw
			expect("load card saved",get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("inspected.png"))==OK)
			item.set_inspected(false)
			expect("dismiss load card",not captions.wants_info(item))
			return
		l.on_mission_action(b,"answer_yang",b.find_unit("liu_tang"))
		if not expect("automatic wine arrival",await until(func():return l.st==l.WINE,50000)): return
		var liu=b.find_unit("liu_tang")
		var wu=b.find_unit("wu_yong")
		var bai=b.find_unit("bai_sheng")
		for actor in [liu,wu,bai]: actor.order_stop()
		liu.position=b.map.cell_to_world(l.GOOD_WINE)
		l.on_mission_action(b,"taste_wine",liu)
		wu.position=b.map.cell_to_world(l.WU_STATION)
		bai.position=b.map.cell_to_world(l.BAI_STATION)
		liu.position=b.map.cell_to_world(l.DISTRACT)
		l.on_mission_action(b,"distract_yang",liu)
		if not expect("wine handoff",await until(func():return l.drug_done,6500)):return
		if not expect("one of the seven carts loaded",await until(func():return not l.cargo.is_empty(),45000)):return
		var last=l.cargo.values().front()
		if variant=="wine_relay":
			var cart:int=last.get_meta("carrying_tribute",-1)
			if not expect("carrying a real cart",cart>=0 and l.cargo.get(cart)==last):return
			last.take_damage(1000000.0,null,false,true)
			expect("owner withdrew, original cart on ground",last.story_outcome=="retreated" and not last.visible and not l.cargo.has(cart) and l.cargo_ready.has(cart) and b.units.has(l.bundles[cart]))
			expect("relay cart stays identified",load("res://scripts/campaign_cart_captions.gd").wants_info(l.bundles[cart]))
			expect("a single injury changes only the evacuation goal",l.drug_done and not l.force_started and mission.has_event("huangnigang_actor_lost"))
			return
		b.select_single(last,false)
		b._order_hold_position()
		expect("last load still on road",await until(func():return l._delivered_cart_indices(b).size()==6 and l.cargo.size()==1,60000))
		await RenderingServer.frame_post_draw
		_check_cart_cards(b)
		return
	if level_id=="level2":
		var key := "disguise" if variant=="jiang_cover" else "chao_rally"
		if not expect("expected deployment",rules.selected(mission)==key and not mission.has_event(rules.SPENT)):return
		var prefix: String="jiang_porter_" if variant=="jiang_cover" else "jiang_west_"
		var team: Array=b.units.filter(func(u):return mission.has_event(prefix+str(u.entity_id)))
		if not expect("original relief units only",team.size()==(3 if variant=="jiang_cover" else 2)):return
		if variant=="jiang_cover":
			l._uprising(b,l._named_hero("chao_gai"))
			expect("disguise in effect",team.all(func(u):return u._invis_t>0.0))
		else:
			b.select_members(team,false)
			b.minimap_order(b.map.cell_to_world(Vector2i(21,28)),false)
			expect("rally accelerates the two moved soldiers",await until(func():return team.all(func(u):return u._temp_move_boost_t>0.0),2000))
	else:
		if not expect("Lin in the camp",rules.selected(mission)=="lin_guard" and not mission.has_event(rules.SPENT)):return
		var lin=b.find_unit("lin_chong")
		var actor=b.units.filter(func(u):return u.faction==0 and u.key=="liang_qiang").front()
		actor.position=l.hall.position+Vector2(-194,0)
		lin.position=l.hall.position+Vector2(-109,32)
		actor.take_damage(5.0,null,false,true)
		actor.order_move(l.hall.position+Vector2(-74,0))
		l._cover_retreat(b)
		expect("retreat covered once",lin._damage_reduction_t>0.0 and actor._damage_reduction_t>0.0)
	expect("first use recorded",mission.has_event(rules.SPENT))
	var start_tick:int=b._run_clock._next_tick
	await until(func():return b._run_clock._next_tick>start_tick+45,3000)



func _pine_status(b:Node, waiting:bool) -> void:
	var chips:Array=b.hud._hero_bar.get_children().filter(func(c):return c.roster_key=="lin_chong")
	if not expect("one Lin in hero bar",chips.size()==1): return
	var chip=chips[0]
	expect("portrait follows prisoner, binding and rescue",chip._awaiting_rescue()==waiting and is_instance_valid(chip.hero)!=waiting)
	expect("rescue or escort instructions visible",not b.level.top_status(b).is_empty())


func _check_cart_cards(b:Node)->void:
	var cards=b.hud.get_node("_TributeCartCaptions")
	var hint=b.hud._contextual_hint
	var rows:Array=cards.compute_layout()
	expect("merchant cards visible",not rows.is_empty())
	# Independently project the same pennant area used for clicks.
	var camera:Transform2D=cards.get_global_transform_with_canvas().affine_inverse()*b.get_canvas_transform()
	for task:Dictionary in b.mission.actions.values():
		var flag=task.get("marker")
		if not is_instance_valid(flag) or not flag.is_visible_in_tree():continue
		var zone:Rect2=flag.NUMBER_BADGE.merge(flag.PENNANT_HIT_RECT)
		zone.position+=b.to_screen(flag.position)
		zone=camera*zone
		expect("task marker clear "+str(flag.number),rows.all(func(row):return not row.rect.intersects(zone)),str(zone))
	if is_instance_valid(hint) and hint.is_visible_in_tree():
		var obstacle:Rect2=cards._control_rect(hint)
		expect("no caption hidden by instruction",rows.all(func(row):return not row.rect.intersects(obstacle)))
	for i in rows.size():
		var rect:Rect2=rows[i].rect
		expect("separate merchant caption "+str(i),rows.slice(i+1).all(func(row):return not rect.intersects(row.rect)))


func _verify_hero_resume(b:Node,variant:String)->void:
	if level_id=="level5":
		await _closing_resume(b,variant)
		return
	if level_id in ["level4","level8"]:
		_front_resume(b,variant)
		return
	if variant in ["wine_check","wine_last","wine_relay"]:_check_cart_cards(b)
	var l=b.level
	var m=b.mission
	if variant in ["pine_wait","pine_escort"]:
		_pine_status(b,variant=="pine_wait")
	if variant=="pine_escort":
		expect("no repeated plea on resume",m.report.filter(func(row):return "师兄住手" in row).size()==1)
		expect("same living escorts",l.escorts.all(func(u):return is_instance_valid(u) and u.hp>0.0 and u.story_outcome=="subdued"))
	if variant=="wine_relay":
		expect("one injured merchant remains off the field",l.actors.filter(func(u):return is_instance_valid(u) and u.story_outcome=="retreated" and not u.visible).size()==1)
		expect("drugged convoy does not switch to assault",l.drug_done and not l.force_started and m.has_event("huangnigang_actor_lost"))
	if variant not in ["jiang_cover","jiang_rally","zhu_lin"]:return
	var key:String={"jiang_cover":"disguise","jiang_rally":"chao_rally","zhu_lin":"lin_guard"}[variant]
	var timer:String={"jiang_cover":"_invis_t","jiang_rally":"_temp_move_boost_t","zhu_lin":"_damage_reduction_t"}[variant]
	var active:Array=b.units.filter(func(u):return u.get(timer)>0.0)
	var expected:int=3 if variant=="jiang_cover" else 2
	var limit:float={"jiang_cover":8.0,"jiang_rally":7.0,"zhu_lin":6.0}[variant]
	if not expect("active once, retained time",active.size()==expected and active.all(func(u):return u.get(timer)<limit-0.35)):return
	expect("correct support only",m.has_event("campaign_tactic:"+key) and m.has_event("campaign_tactic_spent") and m.events.keys().filter(func(v):return v.begins_with("campaign_tactic:")).size()==1)
	if variant=="jiang_cover":
		active[0]._break_invis()
		expect("breaking cover affects only one porter",active[0]._invis_t==0 and active[1]._invis_t>0.0)
	if not expect("old timer reaches zero",await until(func():return active.all(func(u):return is_instance_valid(u) and u.get(timer)<=0.0),12000)):return
	if variant=="jiang_cover":
		l._uprising(b,l._named_hero("chao_gai"))
	elif variant=="jiang_rally":
		b.select_members(active,false)
		b.minimap_order(b.map.cell_to_world(Vector2i(14,28)),false)
		l._first_rally(b)
	else:
		for u in active:
			if u.key!="lin_chong":
				u.position=l.hall.position+Vector2(-194,0)
				u.take_damage(5.0,null,false,true)
				u.order_move(l.hall.position+Vector2(-74,0))
		l._cover_retreat(b)
	expect("no second use",active.all(func(u):return u.get(timer)<=0.0) and m.has_event("campaign_tactic_spent"))



const MID_TACTIC := {"gao_hall":"outer_harbor","gao_boat":"outer_harbor","gao_shore":"outer_harbor","gao_escort":"outer_harbor","gao_interrupted":"outer_harbor",
	"gao_ambush":"naval_ambush","gao_relief":"shore_guard","gao_flanks":"split_shores","gao_fire":"fire_wind","hooks_north":"pincer","hooks_south":"reserve_hooks","hooks_supply":"flank_supply",
	"city_fire":"south_gate","city_escape":"lu_escort","city_scout":"shi_scout","city_wounded":"south_gate",
	"city_wu":"wu_advance","city_rear":"wu_intercept"}


func _battle_history(variant:String) -> void:
	var selected:String=MID_TACTIC[variant]
	var catalog=load("res://scripts/campaign_tactics.gd")
	for id in catalog.REWARDS:
		var r:Dictionary=catalog.REWARDS[id]
		if selected not in [r.clear,r.special]:continue
		var c:Dictionary=catalog.CONTRACTS[id]
		Campaign.records[id]=Campaign._normalize_record({"cleared":true,"story_complete":true,"best_done":c.ids.size(),"story_total":c.ids.size(),"contract_version":c.version,"best_goal_ids":c.ids.duplicate()},id)
	var prefs:Dictionary=Campaign.get("support_preferences")
	prefs[Campaign.cloud_owner+"/"+level_id]=selected


func _front_seed(b:Node,variant:String) -> void:
	var catalog=load("res://scripts/campaign_support.gd")
	var l=b.level
	var m=b.mission
	if not expect("single front plan",catalog.selected(m)==MID_TACTIC[variant]):return
	if level_id=="level4":
		var hooks:Array=b.units.filter(func(u):return l.alive(u) and u.faction==0 and u.key=="gou_lian")
		var lane:=1 if variant=="hooks_south" else 0
		b.select_members(hooks,false)
		var dest:Vector2=b.map.cell_to_world(l.LANES[lane])
		l._order_hook_line(b,dest-Vector2(0,60),dest+Vector2(0,60))
		if variant=="hooks_south":
			expect("moving reserve",await until(func():return m.has_event(catalog.SPENT),2500))
		elif variant=="hooks_supply":
			l.posts[0].take_damage(100000.0,l.xu,false,true)
			expect("supply bonus used",m.has_event(catalog.SPENT))
			_check_single_loot(b,l.LANE_SUPPLY_PLUNDER[0])
			_check_single_loot(b,"先断辎重，首座辎重营多缴获35金、20木。")
			await get_tree().process_frame
		else:
			# Reproduce the production wave cue in the controlled checkpoint.
			b.center_camera_cell(l.LANES[0])
			var due:float=l.waves[0].time
			l.waves[0].time=l.elapsed+12.0
			l.waves[0].warned=true
			b.lit_cells[l.RIDER_POSTS[0]]=25.0
			for i in 8:await RenderingServer.frame_post_draw
			expect("approach flag",get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("flag.png"))==OK)
			l.waves[0].time=due
			b.center_camera_cell(l.RIDER_POSTS[0])
			l._send_wave(b,0)
			l._break_rider_link(b,l.riders[0],hooks[0])
			expect("three broken once",l.broken_count==3 and m.has_event(catalog.SPENT))
		return
	if variant=="city_scout":
		l.patrols[0].position=l.scout.position+Vector2(20,0)
		l._cover_tick(b,0.5)
		expect("first warning in progress",m.has_event(l.SCOUT_GRACE) and m.has_event(catalog.SPENT))
		return
	if variant=="city_wounded":
		l.scout.take_damage(100000,null,false,true)
		expect("wounded scout",l.scout.story_outcome=="retreated" and not l.signaled)
		return
	var wu=b.find_unit("wu_song")
	var monk=b.find_unit("lu_zhishen")
	if variant=="city_wu":
		b.select_single(wu,false)
		b.minimap_order(b.map.cell_to_world(l.GATE_APPROACH),false)
		expect("advance in progress",await until(func():return m.has_event(catalog.SPENT) and wu._temp_move_boost_t>0.0,2500))
		return
	l._open_prison(b,false)
	for agent in [l.chai,l.yue]:agent.position=b.map.cell_to_world(l.PRISON_INSIDE)
	l.scout.position=b.map.cell_to_world(l.FIRE_CELL)
	l.on_mission_action(b,"daming_fire",l.scout)
	expect("fire before gate",l.signaled and not l.gate_open and l.tower_silence_left>0)
	if variant=="city_fire":
		expect("part of the silence has elapsed",await until(func():return l.tower_silence_left<58.0,6000))
		return
	l._open_gate(b,false)
	for enemy in b.units:
		if l.alive(enemy) and enemy.faction==1 and not enemy.is_building and l._near(b,enemy,l.JAIL_ACTION,180):enemy.position=b.map.cell_to_world(l.ENEMY_HQ)
	l.on_mission_action(b,"daming_rescue",l.chai)
	if not expect("both unbound, pursuit warned",l.rescued and l.pursuit_warned and not l.pursuit_sent):return
	if variant=="city_rear":
		l._update_pursuit(b,9.25)
		wu.position=l.wen_da.position+Vector2(35,0)
		wu.take_damage(4.0,l.wen_da,false,true)
	else:
		monk.position=l.lu.position+Vector2(24,0)
		l.lu.take_damage(4.0,null,false,true)
	l._deploy_relief(b)
	expect("one defensive support spent",m.has_event(catalog.SPENT))



func _front_resume(b:Node,variant:String)->void:
	var cat=load("res://scripts/campaign_support.gd")
	var m=b.mission
	var l=b.level
	expect("same single front plan",cat.selected(m)==MID_TACTIC[variant] and cat.Catalog.valid_sortie(level_id,m.events.keys(),100000))
	expect("first use remains consumed",m.has_event(cat.SPENT)==(variant not in ["city_fire","city_wounded"]))
	match variant:
		"hooks_north":
			expect("same three horses",l.broken_count==3 and l.riders[1]._stun_t>0.0 and l.riders[1]._stun_t<3.0)
			l._break_rider_link(b,l.riders[0],null)
			expect("not counted twice",l.broken_count==3)
		"hooks_supply":
			expect("one supply camp destroyed",m.has_event("lhm_supply_0") and not m.has_event("lhm_supply_1"))
			var g:int=b.gold
			var w:int=b.wood
			l.posts[1].take_damage(100000.0,l.xu,false,true)
			expect("only normal loot on the second camp after continue",b.gold==g+140 and b.wood==w+80)
			_check_single_loot(b,l.LANE_SUPPLY_PLUNDER[1])
		"hooks_south","city_wu":
			var group:Array=b.units.filter(func(u):return u.faction==0 and u._temp_move_boost_t>0.0)
			var times:Array=group.map(func(u):return u._temp_move_boost_t)
			expect("restored team only",times.size()==(2 if variant=="hooks_south" else 3) and times.max()<(8.0 if variant=="hooks_south" else 6.0))
			if variant=="hooks_south":l._reserve_transfer(b)
			else:l._deploy_relief(b)
			expect("no refreshed speed",times==group.map(func(u):return u._temp_move_boost_t))
		"city_wounded":
			expect("can still attack without a signal",not l.signaled and not l.gate_open and l.scout.story_outcome=="retreated" and not m.actions.daming_fire.blocked_reason.is_empty())
		"city_fire":
			expect("signal winding down and gate still shut",l.signaled and not l.gate_open and l.tower_silence_left>0 and l.tower_silence_left<58 and l.signal_left<28)
		"city_escape":
			var left:float=l.lu._damage_reduction_t
			l._deploy_relief(b)
			expect("both still guarded after restart",l.rescued and l.pursuit_warned and not l.pursuit_sent and l.pursuit_t<9.0 and left<6 and left>0.0 and l.shi._damage_reduction_t==left and l.lu._damage_reduction_t==left)
		"city_rear":
			var left:float=l.wen_da._temp_speed_t
			l._deploy_relief(b)
			expect("pursuit not reset",l.rescued and l.pursuit_sent and l.wen_da.temp_speed<0.6 and left>0.0 and left<4 and l.wen_da._temp_speed_t==left)
		"city_scout":
			expect("original patrol extension already spent",m.has_event(cat.SPENT) and not l.signaled)



func _check_single_loot(b:Node,source:String)->void:
	var messages:Array=b.hud.msg_box.get_children().filter(func(u):return u.get_meta("info_text","")==source)
	expect("one notification per loot event",messages.size()==1 and messages[0].get_meta("info_count",1)==1,source)



func _closing_seed(b:Node,variant:String) -> void:
	var l=b.level
	var m=b.mission
	var plan=load("res://scripts/campaign_support.gd")
	if not expect("selected plan",plan.selected(m)==MID_TACTIC[variant]):return
	var two=b.find_unit("ruan_xiaoer_boat")
	var five=b.find_unit("ruan_xiaowu_boat")
	var pilot=b.find_unit("zhang_shun_boat")
	if variant in ["gao_relief","gao_flanks"]:
		var guard=b.units.filter(func(u):return m.has_event("gao_line_%d" % u.entity_id)).front()
		if variant=="gao_relief":guard.take_damage(5.0,null,false,true)
		else:
			b.select_single(guard,false)
			b.minimap_order(b.map.cell_to_world(Vector2i(25,42)),false)
		expect("land effect used",await until(func():return m.has_event(plan.SPENT),2500))
		return
	if variant=="gao_ambush":
		l.on_mission_action(b,"gao_lure_side",b.find_unit("ruan_xiaoqi_boat"))
		l.water_groups[0][0].position=b.map.cell_to_world(l.lure_cell)
		expect("live pursuit in ambush",await until(func():return m.has_event(plan.SPENT),2500))
		return
	if variant=="gao_fire":
		l.on_mission_action(b,"gao_wind",b.find_unit("gongsun_sheng"))
		l.on_mission_action(b,"gao_prepare",b.find_unit("liu_tang"))
		var point:Vector2=b.map.cell_to_world(l.FIRE_POINTS[1])
		l.fireboat.position=point
		two.position=point+Vector2(-48,0)
		five.position=point+Vector2(48,0)
		l.water_groups[1][0].position=point+Vector2(80,0)
		b.lit_cells[l.FIRE_POINTS[1]]=10.0
		if not expect("ignition target visible",await until(func():return l._visible_fire_target_count(b)>0,5000)):return
		l._execute_fire_ignite(b,l.fireboat)
		expect("first ignition spent",l.fire_lit and m.has_event(plan.SPENT))
		return
	var water:Vector2=b.map.cell_to_world(Vector2i(45,40))
	l.flagship.position=water
	l.flagship.resolve_story("subdued")
	two.position=water+Vector2(-90,0)
	pilot.position=water+Vector2(70,0)
	if not expect("auto seal and take prisoner",await until(func():return l.recovered,9000)):return
	if variant=="gao_boat":
		expect("aboard only",not l.landed and not l.capture_lost)
		return
	if variant=="gao_interrupted":
		pilot.take_damage(100000.0,null,false,true)
		expect("interrupted escort",l.capture_lost and not l.landed)
		return
	pilot.position=b.map.cell_to_world(l.LANDING_WATER)
	pilot.order_stop()
	if not expect("shore transfer",await until(func():return l.landed,2500)):return
	if variant=="gao_hall":
		var guard=b.find_unit("liu_tang")
		l.prisoner.position=b.map.cell_to_world(l.PRISONER_HANDOVER)
		guard.position=l.prisoner.position+Vector2(28,0)
		expect("delivery before the last enemies",await until(func():return l._capture_completed(b),3000) and not l.victory)
	elif variant=="gao_escort":
		var guard=b.find_unit("liu_tang")
		guard.position=b.map.cell_to_world(l.LANDING+Vector2i(0,-1))
		guard.order_stop()
		# A placed soldier enters the battle spatial index on the next tick.
		if not expect("idle escort visible to the normal dispatch search",await until(func():return guard in b.units_near(l.prisoner.position,l.PRISONER_ESCORT_RADIUS) and guard._state==guard.ST_IDLE and not l.prisoner_waiting_for_escort(b,l.prisoner),3000)):return
		var start:Vector2=l.prisoner.position
		l.activate_mission_button(b,"gao_escort")
		expect("one-click escort on the road",await until(func():return l.prisoner._state==l.prisoner.ST_MOVE and l.prisoner.position.distance_to(start)>95,6000))
	else:expect("waiting on shore",not m.has_event("gao_captured"))



func _closing_resume(b:Node,variant:String) -> void:
	var l=b.level
	var m=b.mission
	var plan=load("res://scripts/campaign_support.gd")
	expect("same final plan",plan.selected(m)==MID_TACTIC[variant] and plan.Catalog.valid_sortie("level5",m.events.keys(),100000))
	expect("no premature victory",b.phase==b.Phase.FIGHT and not l.victory and not l.core_ready)
	if variant in ["gao_relief","gao_ambush","gao_flanks","gao_fire"]:
		var field: String="_damage_reduction_t" if variant=="gao_relief" else "_temp_move_boost_t"
		var duration: float={"gao_relief":6.0,"gao_fire":9.0,"gao_flanks":8.0,"gao_ambush":8.0}[variant]
		var count:int={"gao_relief":4,"gao_fire":2,"gao_flanks":1,"gao_ambush":2}[variant]
		var party:Array=b.units.filter(func(u):return u.faction==0 and u.get(field)>0.0)
		var remaining:Array=party.map(func(u):return u.get(field))
		expect("spent and running only for chosen group",m.has_event(plan.SPENT) and party.size()==count and remaining.max()<duration)
		l._shore_relief(b)
		expect("no renewed support",remaining==party.map(func(u):return u.get(field)) and m.has_event(plan.SPENT))
		return
	expect("no rewarded deployment on ordinary campaign",not m.has_event(plan.SPENT))
	var branch:String={"gao_boat":"boat","gao_shore":"shore","gao_escort":"personal","gao_hall":"personal","gao_interrupted":"interrupted"}[variant]
	if variant=="gao_hall":expect("already delivered to safety",l._capture_completed(b) and l.prisoner.story_outcome=="captured")
	elif variant=="gao_escort":
		if not expect("one-click escort finishes after resuming without another order",await until(func():return l._capture_completed(b),23000)):return
		expect("delivery cannot bypass last opponent",not l.victory and not l.core_ready)
	elif variant=="gao_interrupted":expect("lost transfer cannot restart",l.capture_lost and m.has_event("gao_escaped"))
	else:expect("transfer checkpoint",l.recovered and l.landed==(variant=="gao_shore") and not l.capture_lost)
	# Isolate withdrawal and progress writes from the (separately played)
	# water battle. The last ordinary opponent is removed after loading.
	for group in l.land_groups+l.water_groups+[l.generals]:
		for u in group.duplicate():
			if l.alive(u):u.take_damage(100000.0,null,false,true)
	if not expect("ready after final opponents",await until(func():return l.victory or l.core_ready,4000)):return
	if branch!="personal":
		if not expect("explicit withdrawal still offered",not l.victory and is_instance_valid(l.end_button)):return
		l.activate_mission_button(b,"gao_end")
	if not expect("coda after settlement",await until(func():return b.hud._end_root.has_node("CampaignEpilogue"),_source_scan_limit(45000))):return
	var card=b.hud._end_root.get_node("CampaignEpilogue")
	var rule=load("res://scripts/campaign_epilogue.gd")
	expect("branch after continue "+branch,l.victory and card.beats==rule.sequence(branch))
	var record:Dictionary=Campaign.level_record("level5").duplicate(true)
	expect("honors after continue",record.get("cleared",false) and record.get("gao_escort_memory",false)==(branch=="personal") and record.get("earned_tactic","")!="naval_ambush")
	var saved:=FileAccess.get_sha256(Campaign.SAVE_PATH)
	card.age=0.8
	for i in 3:await RenderingServer.frame_post_draw
	expect("settlement view",get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("ending.png"))==OK)
	card.skip.pressed.emit()
	l.activate_mission_button(b,"gao_end")
	for i in 5:await RenderingServer.frame_post_draw
	expect("settled once on resume",saved.length()==64 and saved==FileAccess.get_sha256(Campaign.SAVE_PATH) and record==Campaign.level_record("level5"))


func _obsolete_languages(path: String, previous: String, history: Dictionary) -> void:
	var label:=flow.find_child("Status",true,false) as Label
	var restart:=flow.find_child("RestartReworkedChapter",true,false) as Button
	var close:=flow.find_child("CloseError",true,false) as Button
	if not expect("recovery controls", is_instance_valid(label) and is_instance_valid(restart) and is_instance_valid(close)):return
	var original:String=Localize.locale
	var vp:=get_viewport().get_visible_rect().grow(1.0)
	var source:="本幕战役玩法已升级重塑，旧版中途战斗存档无法继续；你的章节通关记录与演义印已完整保留。"
	for lang in ["zh_CN","zh_TW","en","ja","ko","ru","de","es"]:
		expect("language "+lang,Localize.set_language(lang,false))
		for i in 5:await RenderingServer.frame_post_draw
		var last:float=0
		for node:Control in [label,restart,close]:
			var r:=node.get_global_rect()
			expect("readable "+lang+str(node.name),node.is_visible_in_tree() and vp.encloses(r) and r.position.y>=last,str(r))
			last=r.end.y
			if node is Button:
				var font:=node.get_theme_font("font")
				var width:=font.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
				expect("full action "+lang+str(node.name),width+8<=r.size.x and not node.disabled)
		expect("translated notice "+lang,label.text.contains(Localize.text(source)) and restart.text==Localize.text("重新出征本幕") and close.text==Localize.text("返回"))
		expect("no clipping "+lang,label.get_visible_line_count()>=label.get_line_count() and restart.has_focus())
		expect("language does not write slot or progress "+lang,FileAccess.get_sha256(path)==previous and Campaign.records==history)
		expect("capture "+lang,get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join("obsolete_"+lang+".png"))==OK)
	Localize.set_language(original,false)
	for i in 3:await RenderingServer.frame_post_draw
