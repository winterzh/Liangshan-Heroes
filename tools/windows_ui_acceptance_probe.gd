extends Node
const MENU = preload("res://scenes/menu.tscn")
const BATTLE = preload("res://scripts/battle.gd")
const Hint = preload("res://scripts/battle_hint_policy.gd")
var report := {"checks": [], "screens": [], "geometry": []}
var report_path := ""
var kind := ""
var locale := ""
var done := false

func expect(label: String, ok: bool, detail: Variant = null) -> bool:
	report.checks.append({"test": label, "passed": ok, "detail": detail})
	if not ok: print("UI_FAIL ", label, " ", detail)
	return ok

func finish() -> void:
	if done: return
	done = true
	report.passed = not report.checks.is_empty() and report.checks.all(func(x): return x.passed)
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  ")); f.close()
	get_tree().quit(0 if report.passed else 1)

func until(test: Callable, limit := 45000) -> bool:
	var deadline := Time.get_ticks_msec() + limit
	while not test.call() and Time.get_ticks_msec() < deadline: await get_tree().process_frame
	return test.call()

func frames(n := 4) -> void:
	for i in range(n): await RenderingServer.frame_post_draw

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = code; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events()
	await frames()

func click(button: Button, label: String) -> bool:
	if not expect(label + " reachable", is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and get_viewport().get_visible_rect().encloses(button.get_global_rect())): return false
	var point := button.get_global_rect().get_center()
	var m := InputEventMouseMotion.new(); m.position = point; m.global_position = point
	Input.parse_input_event(m); Input.flush_buffered_events()
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.position = point; e.global_position = point
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events()
	await frames()
	return true

func audit(root: Node, label: String) -> void:
	if root is PanelContainer and root.name == "BattleContextualHint":
		expect(label + " compact hint panel", root.size.y <= 96.0, str(root.size))
	var leaves: Array[Control] = []
	var vp := get_viewport().get_visible_rect()
	for node in root.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree(): continue
		if not (node is Label or node is Button): continue
		if node.text.is_empty(): continue
		var rect: Rect2 = node.get_global_rect()
		expect(label + " viewport " + str(node.name), vp.grow(1.0).encloses(rect), str(rect))
		if node is Label:
			expect(label + " lines " + str(node.name), node.get_visible_line_count() >= node.get_line_count(), [node.text, node.get_visible_line_count(), node.get_line_count()])
		elif node is Button:
			var font: Font = node.get_theme_font("font")
			var width := font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, node.get_theme_font_size("font_size")).x
			expect(label + " button text " + str(node.name), width <= rect.size.x + 1.0, [node.text, width, rect.size.x])
		var parent := node.get_parent()
		while parent != null:
			if parent is Control and parent.clip_contents:
				expect(label + " unclipped " + str(node.name), parent.get_global_rect().grow(1.0).encloses(rect), [str(rect), str(parent.get_global_rect())])
			parent = parent.get_parent()
		for previous in leaves:
			if not node.is_ancestor_of(previous) and not previous.is_ancestor_of(node):
				expect(label + " separate text " + str(node.name) + "/" + str(previous.name), not rect.grow(-1).intersects(previous.get_global_rect().grow(-1)))
		leaves.append(node)
		report.geometry.append({"screen":label,"name":str(node.name),"rect":str(rect),"text":node.text})
	expect(label + " contains text", not leaves.is_empty())

func snap(label: String) -> void:
	await frames()
	var path := report_path.get_base_dir().path_join(label + ".png")
	expect(label + " screenshot saved", get_viewport().get_texture().get_image().save_png(path) == OK)
	report.screens.append(path)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	report_path = OS.get_environment("LSH_ACCEPT_REPORT")
	kind = OS.get_environment("LSH_ACCEPT_STAGE")
	locale = OS.get_environment("LSH_SAVE_VARIANT")
	report.kind = kind; report.locale = locale
	_run.call_deferred()

func _run() -> void:
	if not expect("isolated Windows Vulkan", OS.get_name() == "Windows" and DisplayServer.get_name() == "Windows" and RenderingServer.get_current_rendering_driver_name() == "vulkan" and OS.get_environment("STEAM_DISABLED") == "1" and OS.get_user_data_dir().replace("\\", "/").begins_with(OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\", "/") + "/appdata/")): finish(); return
	AudioServer.set_bus_mute(0, true); Settings.edge_scroll = false
	Localize.set_language(locale, false)
	if not expect("startup ready", await until(func(): return ContinueFlow.can_launch())): finish(); return
	var menu := MENU.instantiate(); get_tree().root.add_child(menu); get_tree().current_scene = menu
	await frames()
	if kind == "briefing": await briefings(menu)
	elif kind == "hints": await hints(menu)
	elif kind == "hints_expanded": await hints_expanded(menu)
	elif kind == "trial": await trial(menu)
	elif kind == "transition": await transition(menu)
	else: expect("known test kind", false)
	finish()

func briefings(menu: Node) -> void:
	menu._show_story()
	await frames()
	for index in range(Campaign.LEVELS.size()):
		var level_id: String = Campaign.LEVELS[index].id
		menu._open_campaign_briefing(index)
		await frames(6)
		var panel := menu.find_child("CampaignBriefing", true, false)
		if not expect("briefing mounted " + level_id, panel != null): return
		var scroll := panel.find_child("BriefingScroll", true, false) as ScrollContainer
		expect("single screen " + level_id, scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page <= 1.0, [scroll.get_v_scroll_bar().max_value,scroll.get_v_scroll_bar().page])
		for difficulty in ["easy", "normal", "hard"]:
			var button := panel.find_child("BriefingDiff_" + difficulty, true, false) as Button
			if not await click(button, level_id + " difficulty " + difficulty): return
			expect("difficulty applied " + level_id + difficulty, Campaign.campaign_difficulty == difficulty)
			audit(panel, level_id + "_" + difficulty)
		await click(panel.find_child("BriefingDiff_normal", true, false), "restore normal")
		await snap("briefing_" + level_id)
		await key(KEY_ESCAPE)
		expect("Escape closes briefing " + level_id, not is_instance_valid(panel))
		expect("map remains " + level_id, menu.find_child("CampaignMapView", true, false) != null)

func enter(menu: Node, level_id: String) -> Node:
	menu.launch_campaign_chapter(level_id)
	if not expect("real battle entry", await until(func(): return is_instance_valid(get_tree().current_scene) and get_tree().current_scene.get_script() == BATTLE)): return null
	var b := get_tree().current_scene
	await frames()
	for i in range(24):
		if b.phase == b.Phase.FIGHT: break
		if b.hud._intro_root.visible:
			await click(b.hud._intro_btn, "continue intro")
		elif b.phase == b.Phase.DEPLOY: b.hud._on_start_pressed()
		await frames()
	expect("battle ready", await until(func(): return b.phase == b.Phase.FIGHT, 8000))
	return b

func hints(menu: Node) -> void:
	Hint.reset_all()
	var b := await enter(menu, "level7")
	if b == null: return
	report.hint_frames = []
	var watch := func():
		var current: Control = b.hud._contextual_hint
		if is_instance_valid(current) and current.visible and report.hint_frames.size() < 180:
			report.hint_frames.append({"hint":current.active_hint_id(),"width":current.size.x,"height":current.size.y,"inside":get_viewport().get_visible_rect().encloses(current.get_global_rect())})
	RenderingServer.frame_post_draw.connect(watch)
	await get_tree().create_timer(1.0).timeout
	b.select_single(b.level.wu, false)
	b.hud._refresh_contextual_hint()
	await frames()
	var hint: Control = b.hud._contextual_hint
	if not expect("eligible pennant hint appears", hint.visible and hint.active_hint_id() == "pennant_dispatch", {"active":hint.active_hint_id(),"selection":b._selected_movers().size(),"eligible":b.mission.has_eligible_pennant_for(b._selected_movers()),"blocked":b.hud._contextual_hint_blocked(),"input_closed":b._run_capture_input_closed(),"actions":str(b.mission.actions),"touch":b.hud.touch_ui}): return
	audit(hint, "pennant")
	expect("hint outside top bar", not hint.get_global_rect().intersects(b.hud.top_label.get_global_rect()))
	await snap("hint_pennant")
	await click(hint.find_child("HintDismissBtn", true, false), "dismiss pennant")
	Hint.reload_prefs()
	expect("pennant dismissal persisted", Hint.is_dismissed("pennant_dispatch"))
	# Synthetic layout fixture: two completed producers, without waiting through
	# a full economy. No claim of natural construction or campaign victory.
	var a = b.spawn_at("barracks", 0, Vector2i(20, 20))
	var c = b.spawn_at("barracks", 0, Vector2i(24, 20))
	a.is_constructing = false; c.is_constructing = false
	b.hud._refresh_contextual_hint()
	await frames()
	expect("multi-barracks hint appears", hint.visible and hint.active_hint_id() == "multi_barracks", hint.active_hint_id())
	audit(hint, "barracks")
	await snap("hint_barracks")
	await click(hint.find_child("HintDismissBtn", true, false), "dismiss barracks")
	Hint.reload_prefs()
	expect("both dismissals persisted", Hint.is_dismissed("pennant_dispatch") and Hint.is_dismissed("multi_barracks"))
	Hint.reset_all(); b.hud._refresh_contextual_hint(); await frames()
	expect("reset restores eligible hint", hint.visible and hint.active_hint_id() == "pennant_dispatch")
	b._open_pause(); await frames()
	expect("pause hides hint", await until(func(): return not hint.visible, 2000))
	await snap("hint_pause")
	RenderingServer.frame_post_draw.disconnect(watch)
	expect("all sampled visible hint frames compact", report.hint_frames.size() >= 8 and report.hint_frames.all(func(row): return row.height <= 96.0 and row.inside), report.hint_frames.size())
	var rng_before: Dictionary = b.capture_gameplay_rng()
	var cloud_before: String = Settings.cloud_text()
	var records_before: Dictionary = Campaign.records.duplicate(true)
	for i in range(40):
		hint.refresh(b, false, false, b.hud.top_label.get_rect(), Rect2(), Rect2(), Vector4.ZERO)
	var rng_after: Dictionary = b.capture_gameplay_rng()
	expect("pure presentation refresh preserves GameplayRNG", rng_before.ok and rng_after.ok and rng_before.record == rng_after.record)
	expect("hint refresh preserves cloud settings and campaign records", Settings.cloud_text() == cloud_before and Campaign.records == records_before)
	hint.refresh(b, false, true, b.hud.top_label.get_rect(), Rect2(), Rect2(), Vector4.ZERO)

func hints_expanded(menu: Node) -> void:
	Hint.reset_all()
	var b := await enter(menu, "level7")
	if b == null: return
	report.fixture = "Two synthetic completed barracks; expanded objectives layout and pointer dismissal only."
	await get_tree().create_timer(1.0).timeout
	b.select_single(b.level.wu, false)
	for cell in [Vector2i(20, 20), Vector2i(24, 20)]:
		var unit = b.spawn_at("barracks", 0, cell)
		unit.is_constructing = false
	var hint: Control = b.hud._contextual_hint
	report.objective_layouts = []
	for expanded in [true, false]:
		Hint.reset_all()
		if not await click(b.mission._toggle, "toggle objectives " + str(expanded)): return
		expect("objectives expansion applied", b.mission._expanded == expanded)
		for hint_id in ["pennant_dispatch", "multi_barracks"]:
			b.hud._refresh_contextual_hint(); await frames()
			var label: String = hint_id + ("_expanded" if expanded else "_collapsed")
			expect(label + " visible", hint.visible and hint.active_hint_id() == hint_id)
			audit(hint, label)
			var objectives: Rect2 = b.mission._panel.get_global_rect()
			expect(label + " outside objectives", not hint.get_global_rect().intersects(objectives), [str(hint.get_global_rect()), str(objectives)])
			expect(label + " outside top bar", not hint.get_global_rect().intersects(b.hud.top_label.get_global_rect()))
			report.objective_layouts.append({"hint":hint_id,"expanded":expanded,"hint_rect":str(hint.get_global_rect()),"objectives_rect":str(objectives)})
			await snap(label)
			if not await click(hint.find_child("HintDismissBtn", true, false), label + " dismiss"): return
			Hint.reload_prefs()
			expect(label + " dismissal persisted", Hint.is_dismissed(hint_id))

func trial(menu: Node) -> void:
	menu._show_defense()
	await frames()
	var button := menu.find_child("TwinShoalsTrialBtn", true, false) as Button
	if not expect("trial entry exists", button != null): return
	audit(button.get_parent(), "trial_picker")
	await snap("trial_picker")
	if not await click(button, "launch trial"): return
	if not expect("trial loaded", await until(func(): return is_instance_valid(get_tree().current_scene) and get_tree().current_scene.get_script() == BATTLE)): return
	var b := get_tree().current_scene
	await frames()
	audit(b.hud._intro_root, "trial_intro")
	await snap("trial_intro")
	await click(b.hud._intro_skip_btn if b.hud._intro_skip_btn.is_visible_in_tree() else b.hud._intro_btn, "start trial")
	if not expect("trial fight", await until(func(): return b.phase == b.Phase.FIGHT, 5000)): return
	await frames()
	expect("fixed eight waves", b.level.presence_wave_total() == 8)
	var forecast: Control = b.hud._defense_forecast
	if not expect("forecast visible", is_instance_valid(forecast) and forecast.visible): return
	audit(forecast, "trial_forecast")
	expect("forecast below top bar", not forecast.get_global_rect().intersects(b.hud.top_label.get_global_rect()))
	await snap("trial_forecast")
	for lane in range(3):
		var target: Button = forecast._fronts[lane]
		if not target.visible: continue
		if not await click(target, "scouting lane " + str(lane)): return
		expect("scouting marker follows chosen lane", forecast._marker_lane == lane)
	await snap("trial_scouting")

func transition(menu: Node) -> void:
	report.fixture = "Synthetic victory after real entry; verifies next-chapter UI, not natural completion."
	var b := await enter(menu, "level6")
	if b == null: return
	b._end(true, "")
	if not expect("settlement ready", await until(func(): return b.hud._end_root.visible)): return
	await frames(8)
	await snap("transition_settlement")
	if not await click(b.hud._end_next, "next chapter"): return
	if not expect("next chapter briefing mounted", await until(func():
		var scene := get_tree().current_scene
		return is_instance_valid(scene) and scene.get_script() != BATTLE and scene.find_child("CampaignBriefing", true, false) != null
	)): return
	var next_menu := get_tree().current_scene
	var panel := next_menu.find_child("CampaignBriefing", true, false)
	expect("next target correct", panel._level_id == "level1")
	await frames()
	audit(panel, "next_briefing")
	await snap("next_briefing")
	await key(KEY_ESCAPE)
	var map := next_menu.find_child("CampaignMapView", true, false)
	expect("Escape keeps intended map target", map != null and Campaign.STORY_ORDER[map._selected_story_slot] == "level1")
	if not await click(map.find_child("MapLaunchBtn", true, false), "reopen next briefing"): return
	panel = next_menu.find_child("CampaignBriefing", true, false)
	expect("next briefing reopened", panel != null and panel._level_id == "level1")
	await key(KEY_ENTER)
	expect("Enter launches intended next act", await until(func():
		var scene := get_tree().current_scene
		return is_instance_valid(scene) and scene.get_script() == BATTLE and scene.level.id() == "level1"
	))
