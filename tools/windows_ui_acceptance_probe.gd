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
	if capture_start>0 and label==timing.step:_trace_prefs(label,true)
	if kind=="wide" or kind.ends_with("_hd"): get_viewport().push_input(m,true)
	else:
		Input.parse_input_event(m); Input.flush_buffered_events()
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.position = point; e.global_position = point
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		if kind=="wide" or kind.ends_with("_hd"): get_viewport().push_input(e,true)
		else:
			Input.parse_input_event(e); Input.flush_buffered_events()
	if capture_start>0 and label==timing.step:_trace_prefs(label,false)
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
	# Source builds enumerate and hash the project before these UI assertions.
	# Keep the original budget for the packaged candidate.
	var startup_ms := 120000 if OS.has_feature("editor") else 45000
	if not expect("startup ready", await until(func(): return ContinueFlow.can_launch(), startup_ms)): finish(); return
	var menu := MENU.instantiate(); get_tree().root.add_child(menu); get_tree().current_scene = menu
	await frames()
	if kind.begins_with("play_"):
		await _measure_play(menu, OS.get_environment("LSH_ACCEPT_LEVEL"), int(kind.get_slice("_", 1)), kind.ends_with("_hd"))
	elif kind=="modes":await _measure_mode_changes(menu)
	elif kind in ["timed","wide","cancel"]: await measure_sortie(menu,OS.get_environment("LSH_ACCEPT_LEVEL"))
	elif kind=="endings": await ending_matrix(menu)
	elif kind == "retry_support": await retry_support(menu)
	elif kind == "all_options": await all_options(menu)
	elif kind == "support": await support_ui(menu)
	elif kind == "briefing": await briefings(menu)
	elif kind == "hints": await hints(menu)
	elif kind == "hints_expanded": await hints_expanded(menu)
	elif kind == "trial": await trial(menu)
	elif kind == "transition": await transition(menu)
	elif kind in ["before_direct", "before_meeting", "route_direct", "route_meeting"]: await chapter_route(menu)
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
	# HUD._process updates the forecast on a 250 ms timer. Four frames at
	# 90 FPS can precede that tick. Observe the live panel, never refresh it here.
	var started:=Time.get_ticks_usec()
	var shown:=func()->bool:
		return is_instance_valid(b.hud._defense_forecast) and b.hud._defense_forecast.is_visible_in_tree()
	await frames()
	report.forecast_visible_after_four_frames=shown.call()
	while not shown.call() and Time.get_ticks_usec()-started<500000:
		await RenderingServer.frame_post_draw
	report.forecast_wait_ms=(Time.get_ticks_usec()-started)*0.001
	expect("fixed eight waves", b.level.presence_wave_total() == 8)
	var forecast: Control = b.hud._defense_forecast
	if not expect("forecast visible", shown.call() and report.forecast_wait_ms<=500.0 and b.gameplay_rng_fault().is_empty(),report.forecast_wait_ms): return
	await frames(2)
	if not expect("forecast stays visible",shown.call()):return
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

# The route fixtures use real UI, the production progress transaction and actual
# deployment. They isolate settlement from combat (covered by jiangzhou_rts_play).
func chapter_route(menu: Node) -> void:
	var meeting := kind.ends_with("_meeting")
	var baseline := kind.begins_with("before_")
	report.fixture = "Scripted release and relocation, real meeting, boarding and departure. Live cancel, retry, transaction, next briefing, deployment."
	menu._show_story()
	await frames()
	var started := Time.get_ticks_usec()
	menu.launch_campaign_chapter("level2")
	if not expect("loading overlay on launch", is_instance_valid(menu._entry_overlay)): return
	report.overlay_us = Time.get_ticks_usec() - started
	var abandoned: int = menu._entry_attempt
	await key(KEY_ESCAPE)
	expect("cancel returns control", menu._entry_overlay == null and not menu._battle_launch_active(abandoned) and get_tree().current_scene == menu)
	menu.launch_campaign_chapter("level2")
	if not expect("can relaunch", is_instance_valid(menu._entry_overlay)): return
	# Inject only the deadline; the production timeout watcher owns recovery.
	await menu._watch_battle_loading(menu._entry_attempt, Time.get_ticks_msec() - 1)
	await frames()
	if not expect("timeout offers return", is_instance_valid(menu._entry_back) and menu._entry_back.text == Localize.text("返回选关")): return
	if not await click(menu._entry_back, "return after timeout"): return
	expect("loading released", menu._entry_overlay == null)
	var b := await enter(menu, "level2")
	if b == null: return
	var l = b.level
	l._free(b, true)
	l._free(b, false)
	if meeting:
		for unit in l._bailong_party():
			unit.position = b.map.cell_to_world(l.BAILONG)
		l.recheck_mission_state(b)
	for unit in [l.song_freed, l.dai_freed]:
		unit.position = b.map.cell_to_world(l.DOCK)
	l.recheck_mission_state(b)
	expect("meeting observed independently of embarkation", l.meeting == meeting)
	if not expect("both aboard", l._rescued_pair_aboard() and is_instance_valid(l.depart_button)): return
	l.depart_button.pressed.emit()
	if not expect("transaction visible", await until(func(): return b.hud._end_root.visible)): return
	await frames(8)
	var rec := Campaign.level_record("level2")
	report.record = rec
	report.title = b.hud._end_title.text
	report.summary = b.hud._end_sub.text
	expect("actual saved meeting", rec.cleared and rec.best_goal_ids.has("bailong_meeting") == meeting)
	expect("six-person memory separate", not Campaign.has_jiangzhou_rescue_record(rec))
	var old_title := Localize.text("大闹江州城 · 白龙庙聚义！")
	var old_bridge := Localize.text("白龙庙大聚义后，梁山声势日隆；独龙冈祝家庄却扣押时迁、公然挑衅，宋江决定兴师三打！")
	if baseline:
		expect("reproduced fixed title and bridge", report.title == old_title and report.summary.contains(old_bridge))
	else:
		var original := Campaign.records.duplicate(true)
		var chronicle = load("res://scripts/campaign_chronicle.gd")
		for code in ["zh_CN", "zh_TW", "en", "ja", "ko", "ru", "de", "es"]:
			expect("switch " + code, Localize.set_language(code, false))
			await frames(6)
			var title := "大闹江州城 · 白龙庙聚义！" if meeting else "江州脱险 · 扬帆离岸！"
			var bridge := "白龙庙大聚义后，梁山声势日隆；独龙冈祝家庄却扣押时迁、公然挑衅，宋江决定兴师三打！" if meeting else "宋江、戴宗平安归山。得知时迁被扣，宋江点兵前往独龙冈。"
			var quote := "宋江、戴宗在白龙庙与张顺、张横会合，随后登船脱险。" if meeting else "众好汉劫了江州法场，护送宋江、戴宗登船脱险。"
			expect("title matches run " + code, b.hud._end_title.text == Localize.text(title))
			expect("bridge matches run " + code, b.hud._end_sub.text.contains(Localize.text(bridge)))
			expect("quote drawn from record " + code, chronicle.chapter_quote("level2", rec) == quote)
			expect("translated route text " + code, code == "zh_CN" or (Localize.text(quote) != quote and Localize.text(title) != title and Localize.text(bridge) != bridge))
			for control in [b.hud._end_title, b.hud._end_sub, b.hud._end_next]:
				expect("within viewport " + code, get_viewport().get_visible_rect().grow(1).encloses(control.get_global_rect()), [control.text, str(control.get_global_rect())])
				if control is Label:
					expect("lines visible " + code, control.get_visible_line_count() >= control.get_line_count(), [control.text, control.get_visible_line_count(), control.get_line_count()])
			expect("title above summary " + code, b.hud._end_title.get_global_rect().end.y <= b.hud._end_sub.get_global_rect().position.y)
			expect("summary above report " + code, b.hud._end_sub.get_global_rect().end.y <= b.hud._end_tally_scroll.get_global_rect().position.y)
			await snap("result_" + code)
		Localize.set_language(locale, false)
		await frames()
		expect("no settlement on language change", original == Campaign.records)
		expect("partial old record does not invent a meeting", not chronicle.chapter_quote("level2", {"cleared":true}).contains("白龙庙"))
		expect("legacy memory does not credit Li Kui", not chronicle.chapter_quote("level2", {"cleared":true, "jiangzhou_rescue_memory":true}).contains("黑旋风"))
	await snap("jiangzhou_result")
	if not await click(b.hud._end_next, "next chapter"): return
	if not expect("briefing after win", await until(func():
		var scene := get_tree().current_scene
		return is_instance_valid(scene) and scene.find_child("CampaignBriefing", true, false) != null
	)): return
	var next_menu := get_tree().current_scene
	var panel := next_menu.find_child("CampaignBriefing", true, false)
	if not expect("Zhujiazhuang next", panel._level_id == "level3"): return
	await frames()
	await snap("zhu_briefing")
	if not baseline:
		await key(KEY_ESCAPE)
		var map := next_menu.find_child("CampaignMapView", true, false)
		if not expect("fifth act map focused", map != null and Campaign.STORY_ORDER[map._selected_story_slot] == "level3"): return
		for code in ["zh_CN", "zh_TW", "en", "ja", "ko", "ru", "de", "es"]:
			Localize.set_language(code, false)
			await frames()
			if not await click(map.find_child("OpenChronicleBtn", true, false), "open book " + code): return
			var book := map.get_node_or_null("CampaignChronicle")
			if not expect("opened from map " + code, book != null): return
			var quote := "宋江、戴宗在白龙庙与张顺、张横会合，随后登船脱险。" if meeting else "众好汉劫了江州法场，护送宋江、戴宗登船脱险。"
			var quotes: Array = book.find_children("*", "Label", true, false).filter(func(node): return node.text == Localize.text(quote))
			if expect("chronicle row " + code, quotes.size() == 1):
				var scroll: ScrollContainer = book.find_children("*", "ScrollContainer", true, false)[0]
				scroll.ensure_control_visible(quotes[0])
				await frames()
				expect("visible in chronicle " + code, scroll.get_global_rect().grow(1).encloses(quotes[0].get_global_rect()))
				await snap("book_" + code)
			await key(KEY_ESCAPE)
			if not expect("Escape closes book " + code, not is_instance_valid(book)): return
		Localize.set_language(locale, false)
		await frames()
		if not await click(map.find_child("MapLaunchBtn", true, false), "return to fifth briefing"): return
		await frames()
	started = Time.get_ticks_usec()
	await key(KEY_ENTER)
	if not expect("Enter launches fifth chapter", await until(func():
		var scene := get_tree().current_scene
		return is_instance_valid(scene) and scene.get_script() == BATTLE and scene.level.id() == "level3"
	)): return
	report.next_observed_us = Time.get_ticks_usec() - started
	var z := get_tree().current_scene
	var team := []
	for u in z.units:
		if u.faction == 0 and u.key in ["liang_dao", "liang_qiang", "liang_gong"]:
			team.append([u.key, str(z.map.world_to_cell(u.position))])
	report.squad = team
	expect("six vanguard soldiers", team.size() == 6)
	expect("balanced starting squad", team.filter(func(x): return x[0] == "liang_dao").size() == 2 and team.filter(func(x): return x[0] == "liang_qiang").size() == 2 and team.filter(func(x): return x[0] == "liang_gong").size() == 2)
	expect("no gate auto-opening", not z.level.inside_open and not z.mission.has_event("zhu_gate_opened"))
	await snap("zhu_start")


func support_ui(menu: Node) -> void:
	report.fixture = "Explicit victory records for picker tests. Options and focus checks only."
	var initial := Campaign.records.duplicate(true)
	menu._show_story()
	await frames()
	for id in ["level6", "level1", "level7", "level2", "level3"]:
		menu._open_campaign_briefing(Campaign.index_for_id(id))
		await frames()
		var paper := menu.find_child("CampaignBriefing", true, false)
		if not expect("fresh briefing " + id, paper != null): return
		expect("no choice on fresh profile " + id, paper.find_child("ChangeTactic", true, false) == null)
		expect("no support in hero chapters " + id, (paper.find_child("SelectedTactic", true, false) != null) == (id in ["level2", "level3"]))
		if id == "level3":
			expect("fresh north mine", paper.sortie_order().choice == "north_mine")
		await key(KEY_ESCAPE)
	var tactics = load("res://scripts/campaign_tactics.gd")
	var support = load("res://scripts/campaign_support.gd")
	for level in tactics.REWARDS:
		var info: Dictionary = tactics.CONTRACTS[level]
		Campaign.records[level]={"cleared":true,"story_complete":true,"contract_version":info.version,"story_total":info.ids.size(),
			"best_done":info.ids.size(),"best_goal_ids":info.ids.duplicate(),"earned_tactic":tactics.REWARDS[level].special}
	for id in ["level6","level1","level7"]:
		menu._open_campaign_briefing(Campaign.index_for_id(id))
		await frames()
		var replay:=menu.find_child("CampaignBriefing",true,false)
		if not expect("replay "+id,is_instance_valid(replay)): return
		expect("no support even on a full profile "+id, replay.find_child("ChangeTactic",true,false)==null and replay.find_child("SelectedTactic",true,false)==null and replay.sortie_order().get("choice","")=="")
		await key(KEY_ESCAPE)
	expect("both convoy rewards",support.available("level2")==["dock_guard","chao_rally","disguise"])
	expect("both forest rewards have destinations",support.available("level3").has("lin_guard") and tactics.options("level8",Campaign.records).has("lu_escort"))
	expect("both duel rewards have destinations",tactics.options("level8",Campaign.records).has("wu_advance") and tactics.options("level8",Campaign.records).has("wu_intercept"))
	Campaign.records=initial.duplicate(true)
	Campaign.records["level2"] = {"cleared":true, "story_complete":false, "best_done":2, "story_total":4,
		"contract_version":2, "earned_tactic":"old_friends", "best_goal_ids":["free_both","bailong_meeting"]}
	var idx := Campaign.index_for_id("level3")
	for language in ["zh_CN","zh_TW","en","ja","ko","ru","de","es"]:
		Localize.set_language(language, false)
		menu._open_campaign_briefing(idx)
		await frames(6)
		var panel := menu.find_child("CampaignBriefing", true, false)
		if not expect("support briefing " + language, panel != null): return
		var scroll: ScrollContainer = panel.find_child("BriefingScroll", true, false)
		expect("single screen " + language, scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page <= 1.0)
		expect("default launch focused " + language, get_viewport().gui_get_focus_owner() == panel._launch_btn)
		expect("recommend unlocked scout " + language, panel.sortie_order().choice == "old_friends")
		audit(panel, "summary_" + language)
		await snap("summary_" + language)
		var change := panel.find_child("ChangeTactic", true, false)
		if not await click(change, "open picker"): return
		expect("default tactic focused", get_viewport().gui_get_focus_owner() == panel.find_child("Tactic_old_friends", true, false))
		audit(panel, "options_" + language)
		await snap("options_" + language)
		await key(KEY_ESCAPE)
		expect("Escape keeps selection", is_instance_valid(panel) and panel.sortie_order().choice == "old_friends" and not panel._picker.is_open())
		if not is_instance_valid(panel): return
		if not await click(change, "reopen picker"): return
		await key(KEY_UP)
		var key_target := panel.find_child("Tactic_south_camp", true, false)
		if not expect("change focus", get_viewport().gui_get_focus_owner() == key_target): return
		await key(KEY_ENTER)
		await frames()
		if not expect("confirm does not launch", is_instance_valid(panel) and not panel._picker.is_open() and panel.sortie_order().choice == "south_camp" and panel.sortie_order().remember): return
		expect("manual preview not yet saved", Campaign.remembered_support("level3").is_empty())
		expect("launch focus restored", get_viewport().gui_get_focus_owner() == panel._launch_btn)
		await key(KEY_ESCAPE)
		expect("cancel leaves no preference", Campaign.remembered_support("level3").is_empty())
	Localize.set_language(locale, false)
	Campaign.records = initial
	await frames()


func _next_fight(old_id: int) -> Node:
	if not expect("new battle entered", await until(func():
		var scene := get_tree().current_scene
		return is_instance_valid(scene) and scene.get_script() == BATTLE and scene.get_instance_id() != old_id, 100000)): return null
	var b := get_tree().current_scene
	for i in range(24):
		if b.phase == b.Phase.FIGHT: break
		if b.hud._intro_root.visible:
			if not await click(b.hud._intro_btn,"continue briefing"): return null
		elif b.phase == b.Phase.DEPLOY: b.hud._on_start_pressed()
		await frames()
	if not expect("commands available", await until(func():return b.phase == b.Phase.FIGHT, 8000)): return null
	return b


func _support_briefing(menu: Node) -> Node:
	menu._open_campaign_briefing(Campaign.index_for_id("level3"))
	await frames(6)
	var panel := menu.find_child("CampaignBriefing",true,false)
	if not expect("open fifth chapter",is_instance_valid(panel) and panel.sortie_order().choice=="old_friends"): return null
	if not await click(panel.find_child("ChangeTactic",true,false),"change"):return null
	await key(KEY_UP)
	var down := InputEventKey.new()
	down.keycode = KEY_ENTER
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await frames()
	for i in 3:
		var repeated := down.duplicate() as InputEventKey
		repeated.echo = true
		Input.parse_input_event(repeated)
		Input.flush_buffered_events()
		await frames()
	var up := InputEventKey.new()
	up.keycode = KEY_ENTER
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await frames(6)
	if not expect("holding confirm does not start",is_instance_valid(panel) and not panel._launching and panel.sortie_order().choice=="south_camp"): return null
	return panel


func retry_support(menu: Node) -> void:
	report.fixture = "Private earlier Jiangzhou win for unlocking. Trigger defeats by losing the forward camp."
	var cfg := ConfigFile.new()
	cfg.set_value("progress","schema",2)
	cfg.set_value("progress","owner",Campaign.cloud_owner)
	cfg.set_value("progress","records",{"level2":{"cleared":true,"story_complete":false,"contract_version":2,"best_done":2,"story_total":4,"best_goal_ids":["free_both","bailong_meeting"]}})
	if not expect("private victory prepared",cfg.save(Campaign.SAVE_PATH)==OK): return
	Campaign._load()
	var initial := Campaign.records.duplicate(true)
	menu._show_story()
	await frames(5)
	if await _support_briefing(menu)==null:return
	# Inspect and cancel on the actual launch frame. The old menu may
	# already be gone after four frames on a warm content cache.
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	if not expect("entered loading",is_instance_valid(menu) and is_instance_valid(menu._entry_overlay)): return
	await key(KEY_ESCAPE)
	if not expect("cancel drops order",is_instance_valid(menu) and menu._entry_overlay == null and menu._campaign_orders.is_empty() and Campaign.remembered_support("level3")==""):return
	if await _support_briefing(menu)==null:return
	await key(KEY_ENTER)
	var old_id := -1
	for step in ["manual","retry","lower"]:
		var b := await _next_fight(old_id)
		if b==null:return
		old_id = b.get_instance_id()
		var deployed: Array = b.mission.events.keys().filter(func(key):return key.begins_with("campaign_tactic:"))
		expect("one plan "+step,deployed == ["campaign_tactic:south_camp"],deployed)
		expect("untouched gate "+step,not b.level.inside_open and not b.mission.has_event("zhu_side_breached"))
		expect("correct difficulty "+step,Campaign.campaign_difficulty==("easy" if step=="lower" else "normal"),Campaign.campaign_difficulty)
		await frames(10)
		var disk := ConfigFile.new()
		expect("manual preference on disk "+step, disk.load(Campaign.SAVE_PATH)==OK and disk.get_value("pref","support_preferences",{}).get(Campaign.cloud_owner+"/level3")=="south_camp")
		expect("account-specific choice "+step,Campaign.remembered_support("level3")=="south_camp")
		b.level.hall.take_damage(1000000.0,null,false,true)
		if not expect("real defeat screen "+step,await until(func():return b.hud._end_root.visible,100000)):return
		await frames()
		expect("no grant on defeat "+step,Campaign.records==initial)
		expect("captives are not already rescued", b.hud._end_tally.text.contains("牢院待救") and not b.hud._end_tally.text.contains("七位好汉在队"))
		var root_panel: Control = b.hud._end_root
		var row := root_panel.find_child("EndActions",true,false)
		var lower := row.find_child("LowerDifficultyRetry",true,false) as Button
		var adjust := row.find_child("AdjustSupport",true,false) as Button
		expect("lower available only above easy",lower.visible==(step!="lower"))
		expect("adjust available",adjust.visible)
		if step=="manual":
			for code in ["zh_CN","zh_TW","en","ja","ko","ru","de","es"]:
				Localize.set_language(code,false)
				await frames()
				audit(row,"defeat_"+code)
				await snap("defeat_"+code)
			Localize.set_language(locale,false)
			await frames()
			if not await click(row.get_child(1),"one click retry"):return
		elif step=="retry":
			if not await click(lower,"lower and retry"):return
		else:
			if not await click(adjust,"adjust"):return
	if not expect("back to briefing",await until(func():
		var s:= get_tree().current_scene
		return is_instance_valid(s) and is_instance_valid(s.find_child("CampaignBriefing",true,false)))):return
	var paper := get_tree().current_scene.find_child("CampaignBriefing", true, false)
	expect("reused selection",paper.sortie_order().choice=="south_camp")
	if not await click(paper.find_child("ChangeTactic",true,false),"reselect at briefing"):return
	if not await click(paper.find_child("Tactic_north_mine",true,false),"return to base deployment"):return
	expect("reselection pending",paper.sortie_order().choice=="north_mine" and Campaign.remembered_support("level3")=="south_camp")



func all_options(menu:Node)->void:
	report.fixture="Presentation only. Unlocked fixture for the current campaign roster, no victory or persistent preference."
	var catalog=load("res://scripts/campaign_tactics.gd")
	var support=load("res://scripts/campaign_support.gd")
	var before:Dictionary=Campaign.records.duplicate(true)
	var prefs:Dictionary=Campaign.support_preferences.duplicate(true)
	for level in catalog.CONTRACTS:
		var info:Dictionary=catalog.CONTRACTS[level]
		Campaign.records[level]={"cleared":true,"story_complete":true,"contract_version":info.version,"story_total":info.ids.size(),
			"best_done":info.ids.size(),"best_goal_ids":info.ids.duplicate(),"earned_tactic":catalog.REWARDS[level].special}
	menu._show_story()
	await frames()
	report.choices={}
	for language in ["zh_CN","zh_TW","en","ja","ko","ru","de","es"]:
		Localize.set_language(language,false)
		var seen:Array=[]
		for level in ["level2","level3","level4","level8","level5"]:
			if not support.LABELS.has(catalog.BASE[level]):continue
			var keys:Array=support.available(level)
			var tag:String=language+"_"+level
			if not expect("complete roster "+tag,keys==catalog.options(level,Campaign.records)):return
			menu._open_campaign_briefing(Campaign.index_for_id(level))
			await frames(5)
			var paper:=menu.find_child("CampaignBriefing",true,false)
			if not expect("briefing "+tag,is_instance_valid(paper) and paper._picker._choices==keys and paper._launch_btn.has_focus()):return
			audit(paper,"initial_"+tag)
			var change:=paper.find_child("ChangeTactic",true,false) as Button
			for id in keys:
				var name_id:String=tag+"_"+id
				if not await click(change,"open "+name_id):return
				var item:=paper.find_child("Tactic_"+id,true,false) as Button
				if not expect("exact roster "+name_id,item!=null and paper._picker._options.size()==keys.size()):return
				item.grab_focus()
				await frames(3)
				expect("preview "+name_id,paper._picker._detail.text==Localize.text(support.LABELS[id][1]))
				audit(paper._picker._overlay,"list_"+name_id)
				if id==keys.back():await snap("all_"+tag)
				if not await click(item,"select "+name_id):return
				if not expect("selected "+name_id,is_instance_valid(paper) and paper.sortie_order().choice==id and paper.sortie_order().remember and paper._launch_btn.has_focus()):return
				expect("complete description "+name_id,paper._picker._reason.text==Localize.text(support.LABELS[id][1]))
				audit(paper._picker.get_parent(),"summary_"+name_id)
				var area:ScrollContainer=paper.find_child("BriefingScroll",true,false)
				expect("footer below briefing "+name_id,area.get_global_rect().end.y<=paper._picker.get_parent().get_global_rect().position.y+1.0)
				seen.append(id)
			await key(KEY_ESCAPE)
			expect("preference not committed "+tag,Campaign.support_preferences==prefs)
		report.choices[language]=seen
		expect("all available choices "+language,seen.size()==21)
	Campaign.records=before
	Localize.set_language(locale,false)
	await frames()



func ending_matrix(menu:Node) -> void:
	report.fixture="Unlocked presentation fixture, then a fresh single-chapter withdrawal with controlled losses on the opposing side. Real settlement, skip and replay."
	var original:=Campaign.records.duplicate(true)
	var rules:=preload("res://scripts/campaign_tactics.gd")
	var script:=preload("res://scripts/campaign_epilogue.gd")
	for lid in rules.CONTRACTS:
		var c:Dictionary=rules.CONTRACTS[lid]
		Campaign.records[lid]={"cleared":true,"contract_version":c.version,"story_complete":true,"best_done":c.ids.size(),"story_total":c.ids.size(),"best_goal_ids":c.ids.duplicate(),"earned_tactic":rules.REWARDS[lid].special}
	Campaign.records.level5.gao_escort_memory=true
	var before:=Campaign.records.duplicate(true)
	for lang in ["zh_CN","zh_TW","en","ja","ko","ru","de","es"]:
		Localize.set_language(lang,false)
		var book:=preload("res://scripts/campaign_chronicle.gd").new()
		menu.add_child(book)
		await frames(7)
		var replay:=book.find_child("ReplayChronicle",true,false) as Button
		if not expect("replay available "+lang,replay!=null): return
		expect("all eight honors "+lang,book.find_children("Honors_*","Label",true,false).size()==8)
		expect("summary distinguishes seals from individual goals "+lang,book.find_child("ChronicleSummary",true,false).text.contains("29/29"))
		await snap("honors_"+lang)
		if not await click(replay,"open personal replay "+lang):return
		var page=book.get_node_or_null("CampaignEpilogue")
		if not expect("personal stages",is_instance_valid(page) and page.beats==script.sequence("personal")):return
		for i in 5:
			await frames(4)
			if not expect("card shown",is_instance_valid(page) and page.index==i):return
			page.age=0.8
			await frames(3)
			expect("existing portrait loaded "+str(i),page.portrait.texture!=null)
			audit(page,"card "+lang+str(i))
			if lang=="zh_CN" or i==2:await snap("personal_"+lang+"_"+str(i))
			await key(KEY_ENTER)
		expect("replay returned focus "+lang,not book.has_node("CampaignEpilogue") and get_viewport().gui_get_focus_owner()==replay)
		for which in ["regular","interrupted","shore","boat"]:
			var stage:=script.new()
			stage.play(book,which,replay)
			await frames(4)
			stage.age=1.0
			await frames(3)
			audit(stage,which+lang)
			expect("no personal reaction on other routes",not stage.beats.has("look") and not stage.beats.has("deliver"))
			if lang=="zh_CN":await snap("exit_"+which)
			await key(KEY_ESCAPE)
			expect("Esc skips only the coda",is_instance_valid(book) and not book.has_node("CampaignEpilogue"))
		expect("replays never write progress "+lang,Campaign.records==before)
		book.queue_free()
		await frames()
	Campaign.records=original
	Localize.set_language(locale,false)
	await frames()
	await _settled_ending(menu)



func _settled_ending(menu:Node) -> void:
	var script=load("res://scripts/campaign_epilogue.gd")
	var b:=await enter(menu,"level5")
	if b==null:return
	var l=b.level
	if not expect("isolated shortcut from blank record",not Campaign.level_record("level5").get("cleared",false)):return
	for group in l.land_groups+l.water_groups:
		for u in group.duplicate():
			if l.alive(u):u.take_damage(100000.0,null,false,true)
	for u in l.generals.duplicate():
		if l.alive(u):u.take_damage(100000.0,null,false,true)
	l.flagship.resolve_story("subdued")
	if not expect("withdrawal action",await until(func():return l.core_ready and is_instance_valid(l.end_button),3000)):return
	if not b.mission._toggle.button_pressed:b.mission._toggle.button_pressed=true
	await frames(5)
	if not await click(l.end_button,"end battle now"):return
	if not expect("committed ordinary ending",await until(func():return b.hud._end_root.has_node("CampaignEpilogue"),120000 if OS.has_feature("editor") else 45000)):return
	var panel:Control=b.hud._end_root
	var card=panel.get_node("CampaignEpilogue")
	var records:=Campaign.records.duplicate(true)
	var on_disk:=FileAccess.get_sha256(Campaign.SAVE_PATH)
	expect("saved before replay",records.has("level5") and records.level5.cleared and not records.level5.get("gao_escort_memory",false) and on_disk.length()==64)
	expect("one clear without filling earlier acts",records.values().filter(func(r):return r.get("cleared",false)).size()==1)
	expect("no false handover",card.beats==script.sequence("regular") and not b.mission.has_event("gao_captured"))
	card.age=1.0
	await frames(4)
	await snap("actual_regular")
	await key(KEY_ESCAPE)
	var replay:=panel.find_child("ReplayEpilogue",true,false) as Button
	if not expect("return to latest battle report",not panel.has_node("CampaignEpilogue") and is_instance_valid(replay) and replay.has_focus()):return
	var row:=panel.find_child("EndActions",true,false)
	for lang in ["zh_CN","zh_TW","en","ja","ko","ru","de","es"]:
		Localize.set_language(lang,false)
		await frames(6)
		audit(row,"final_buttons_"+lang)
		var summary:String=b.hud._end_tally.text
		expect("no stale commands "+lang,not summary.contains(Localize.text("高俅海鳅座船重创搁浅！清开周边官船后，阮船与张顺贴近即自动封港凿船生擒高俅！")) and summary.contains(Localize.format_text("阮小七诱敌 · %s",["未成"])))
		expect("end report visible "+lang,get_viewport().get_visible_rect().encloses(replay.get_global_rect()) and not replay.get_global_rect().intersects(row.get_global_rect()))
		await snap("final_report_"+lang)
	Localize.set_language(locale,false)
	await frames()
	if not await click(replay,"replay settled victory"):return
	card=panel.get_node_or_null("CampaignEpilogue")
	if not expect("same ending",is_instance_valid(card) and card.beats==script.sequence("regular")):return
	card.age=1.0
	if not await click(card.skip,"skip coda by mouse"):return
	l.activate_mission_button(b,"gao_end")
	await frames()
	expect("no replay side effects",not panel.has_node("CampaignEpilogue") and Campaign.records==records and FileAccess.get_sha256(Campaign.SAVE_PATH)==on_disk)



func _usable_point(point:Vector2)->bool:
	var hover:=InputEventMouseMotion.new()
	hover.position=point
	hover.global_position=point
	get_viewport().push_input(hover,true)
	var box:=get_viewport().gui_get_hovered_control()
	while box!=null:
		if box.mouse_filter==Control.MOUSE_FILTER_STOP:return false
		box=box.get_parent_control()
	return true


func _check_hotkeys(b:Node) -> void:
	var selected:Array=b.selection.duplicate()
	for down in [true,false]:
		var ctrl:=InputEventKey.new()
		ctrl.keycode=KEY_9
		ctrl.ctrl_pressed=true
		ctrl.pressed=down
		get_viewport().push_input(ctrl,true)
	expect("create control group",b._groups.get(9,[])==selected and not selected.is_empty())
	b._set_selection([])
	await key(KEY_9)
	expect("recall control group",b.selection==selected)
	await key(KEY_ESCAPE)
	expect("pause with Esc",get_tree().paused)
	await key(KEY_ESCAPE)
	expect("resume with Esc",not get_tree().paused)
	var prior:Vector2=b.camera.zoom
	var pos:=get_viewport().get_visible_rect().get_center()
	for down in [true,false]:
		var wheel:=InputEventMouseButton.new()
		wheel.button_index=MOUSE_BUTTON_WHEEL_UP
		wheel.pressed=down
		wheel.position=pos
		wheel.global_position=pos
		get_viewport().push_input(wheel,true)
	await frames(8)
	expect("camera accepts zoom",b.camera.zoom!=prior,[str(prior),str(b.camera.zoom)])


var capture_start:=0
var capture_previous:=0
var last_instance:=-1
var timing:Dictionary={}


# Read-only markers bracket the normal preference callback in signal order.
# Include an interval only when a queued request actually drains in between.
func _trace_prefs(step:String,before:bool)->void:
	if step not in ["wide","cold","lower","recovered"]:return
	var started:=capture_start
	# Godot ignores bound arguments when comparing signal connections.
	var stamp:=func()->void:_stamp_prefs(before,started)
	RenderingServer.frame_post_draw.connect(stamp,CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _stamp_prefs(before:bool,started:int)->void:
	if capture_start==0 or started!=capture_start:return
	var t:float=(Time.get_ticks_usec()-capture_start)*0.001
	if before and Campaign._prefs_deferred and not Campaign._prefs_requested.is_empty():
		timing.prefs_start=t
	if not before and timing.has("prefs_start") and not Campaign._prefs_deferred and Campaign._prefs_requested.is_empty():
		timing.prefs_ms=t-float(timing.prefs_start)


func _record_presented_frame() -> void:
	var now:=Time.get_ticks_usec()
	if not capture_start:return
	var interval:float=(now-capture_previous)*0.001
	var scene:=get_tree().current_scene
	var state:="changing"
	if is_instance_valid(scene) and scene.get_instance_id()!=last_instance:
		if kind=="modes":
			var target:=scene.find_child("CampaignMapView" if timing.step.begins_with("campaign") else "TwinShoalsTrialBtn",true,false) as Control
			var visible:=is_instance_valid(target) and target.is_visible_in_tree()
			state=timing.step if visible else "main"
			if visible and timing.feedback==0.0:timing.feedback=(now-capture_start)*0.001
			if visible and timing.ready==0.0 and ((timing.step.begins_with("campaign") and target.focus_behavior_recursive!=Control.FOCUS_BEHAVIOR_DISABLED) or (is_instance_valid(get_viewport().gui_get_focus_owner()) and get_viewport().gui_get_focus_owner().is_visible_in_tree())):
				timing.ready=(now-capture_start)*0.001
		elif scene.get_script()==BATTLE:
			state="combat" if scene.phase==scene.Phase.FIGHT else "intro"
			if timing.battle==0.0:timing.battle=(now-capture_start)*0.001
		elif is_instance_valid(scene.get("_entry_overlay")) and scene._entry_overlay.is_visible_in_tree():
			state="loading"
			if timing.feedback==0.0:timing.feedback=(now-capture_start)*0.001
	if interval>timing.max_ms:
		timing.max_ms=interval
		timing.worst_at_ms=(now-capture_start)*0.001
		timing.phase=state
	timing.frames+=1
	if interval>33.333: timing.long_frames.append([state,(now-capture_start)*0.001,interval])
	capture_previous=now


func _measure_begin(name:String,old_id:int) -> void:
	last_instance=old_id
	timing={"step":name,"first_order":0.0,"feedback":0.0,"battle":0.0,"ready":0.0,"max_ms":0.0,"frames":0,"phase":"","long_frames":[]}
	RenderingServer.frame_post_draw.connect(_record_presented_frame)
	capture_start=Time.get_ticks_usec()
	capture_previous=capture_start


func _time_command(b:Node, classic := false) -> bool:
	var chosen
	var dest:=Vector2.ZERO
	for u in b.units:
		if u.faction!=0 or (u.key!="liang_dao" if classic else not u.is_hero) or u.hp<=0 or u.garrisoned or u.is_building or u.is_captive or u.is_noncombat or u.story_outcome!="":continue
		if b._unit_at(b.to_screen(u.position))!=u:continue
		var cell:Vector2i=b.map.world_to_cell(u.position)
		for offset in [Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2),Vector2i(1,1),Vector2i(-1,-1)]:
			var point:Vector2=b.map.cell_to_world(cell+offset)
			var rect:=get_viewport().get_visible_rect().grow(-25)
			if not rect.has_point(b.get_canvas_transform()*b.to_screen(u.position)) or not rect.has_point(b.get_canvas_transform()*b.to_screen(point)):continue
			if not b.map._segment_open(u.position,point,u.movement_profile):continue
			if b.units.any(func(v):return is_instance_valid(v) and v!=u and v.hp>0 and v.position.distance_to(point)<25):continue
			if not _usable_point(b.get_canvas_transform()*b.to_screen(u.position)) or not _usable_point(b.get_canvas_transform()*b.to_screen(point)):continue
			chosen=u
			dest=point
			break
		if chosen!=null:break
	if not expect("visible soldier with a clear destination" if classic else "visible hero with a clear destination",chosen!=null):return false
	var pos:Vector2=chosen.position
	var order:int=chosen._order_serial
	timing.hero=chosen.key
	for key_id in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		for down in [true,false]:
			var e:=InputEventMouseButton.new()
			e.button_index=key_id
			e.pressed=down
			e.position=b.get_canvas_transform()*b.to_screen(pos if key_id==MOUSE_BUTTON_LEFT else dest)
			e.global_position=e.position
			get_viewport().push_input(e,true)
		if key_id==MOUSE_BUTTON_LEFT and not expect("valid first click",chosen in b.selection):return false
	timing.first_order=(Time.get_ticks_usec()-capture_start)*0.001
	if not expect("first order accepted and visible",await until(func():return chosen._order_serial>order and chosen.position.distance_to(pos)>=8,6000)):return false
	timing.motion=(Time.get_ticks_usec()-capture_start)*0.001
	return true


func measure_sortie(menu: Node,level:String) -> void:
	report.pid=OS.get_process_id()
	report.entry_samples=[]
	report.fixture="Cold process then same-process re-entry. Defeat injected after a real movement order. Timing ends before capture. Mouse events use the viewport, including GUI input filtering."
	report.level=level
	Settings.game_speed=1.0
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if kind=="wide":
		DisplayServer.window_set_size(Vector2i(1920,1080))
		await frames(8)
		# Canvas scaling affects ViewportTexture.get_size(). The readback is
		# the actual raster, also verified from the battle screenshot below.
		var pixels:=get_viewport().get_texture().get_image().get_size()
		expect("physical Full HD viewport",pixels==Vector2i(1920,1080) and DisplayServer.window_get_size()==pixels,str(pixels))
	report.viewport=str(get_viewport().get_visible_rect())
	report.window=str(DisplayServer.window_get_size())
	Campaign.campaign_difficulty="normal"
	menu._show_story()
	await frames()
	if kind=="cancel":
		menu.launch_campaign_chapter(level)
		var attempt:int=menu._entry_attempt
		for down in [true,false]:
			var held:=InputEventKey.new()
			held.pressed=down
			held.echo=down
			held.keycode=KEY_ENTER
			get_viewport().push_input(held,true)
		expect("no repeated launch while loading",attempt==menu._entry_attempt)
		if not expect("visible loading controls",is_instance_valid(menu._entry_overlay)):return
		await key(KEY_ESCAPE)
		if not expect("cancel returns to selection",is_instance_valid(menu) and menu._entry_overlay==null and not menu._battle_launch_active(attempt)):return
		menu.launch_campaign_chapter(level)
		if not expect("retry after cancel",is_instance_valid(menu._entry_overlay)):return
		await menu._watch_battle_loading(menu._entry_attempt,Time.get_ticks_msec()-1)
		await frames()
		if not expect("deadline reached",is_instance_valid(menu._entry_back) and menu._entry_back.text==Localize.text("返回选关")):return
		if not await click(menu._entry_back,"recover after timeout"):return
		if not expect("entry restored",menu._entry_overlay==null):return
	menu._open_campaign_briefing(Campaign.index_for_id(level))
	await frames(6)
	var button:=menu.find_child("BriefingLaunch",true,false) as Button
	if not expect("initial launch focused",is_instance_valid(button) and get_viewport().gui_get_focus_owner()==button):return
	var prev:=-1
	var choice:=""
	var steps:=["cold","retry","lower"] if kind=="timed" else (["recovered"] if kind=="cancel" else ["wide"])
	for step in steps:
		_measure_begin(step,prev)
		if not await click(button,step):return
		var b:=await _next_fight(prev)
		if b==null:return
		timing.ready=(Time.get_ticks_usec()-capture_start)*0.001
		if not await _time_command(b):return
		RenderingServer.frame_post_draw.disconnect(_record_presented_frame)
		capture_start=0
		report.entry_samples.append(timing.duplicate(true))
		print("ENTRY ",level," ",step," ",timing.feedback," ",timing.battle," ",timing.first_order," ",timing.max_ms)
		expect("all timings present",timing.battle>0.0 and timing.feedback>0.0 and timing.first_order>timing.battle and timing.motion>timing.first_order)
		expect("phase and level",b.level.id()==level and b.phase==b.Phase.FIGHT and b.gameplay_rng_fault().is_empty())
		var catalog:=preload("res://scripts/campaign_support.gd")
		if prev==-1:choice=catalog.selected(b.mission)
		expect("same plan across attempts",catalog.selected(b.mission)==choice)
		expect("correct difficulty",Campaign.campaign_difficulty==("easy" if step=="lower" else "normal"))
		prev=b.get_instance_id()
		await snap(level+"_"+step)
		if step=="cold":
			expect("unchanged sortie leaves defaults untouched",not timing.has("prefs_start") and Campaign._sortie_preferences_current())
		if step=="lower":
			var cfg:=ConfigFile.new()
			expect("lowered difficulty on disk",cfg.load(Campaign.SAVE_PATH)==OK and cfg.get_value("pref","campaign_difficulty","")=="easy")
			expect("lowered difficulty still current",Campaign._sortie_preferences_current())
			var changed:=Campaign.defense_interval
			Campaign.defense_interval+=1.0
			expect("other mode settings still detected",not Campaign._sortie_preferences_current())
			Campaign.defense_interval=changed
		if step=="wide":
			var saved:=Image.load_from_file(report.screens.back())
			expect("Full HD PNG in combat",saved!=null and saved.get_size()==Vector2i(1920,1080))
		if step in ["wide","cold"]:
			await _check_hotkeys(b)
		if step in ["lower","recovered","wide"]:break
		var before:=Campaign.records.duplicate(true)
		# Measure defeat-to-result separately, before clicking retry.
		_play_times_us.clear()
		_play_start = Time.get_ticks_usec()
		RenderingServer.frame_post_draw.connect(_play_drawn)
		b.lose("战斗失败")
		var settled := await until(func():return b.hud._end_root.visible,60000)
		await RenderingServer.frame_post_draw
		RenderingServer.frame_post_draw.disconnect(_play_drawn)
		if not expect("defeat settled",settled):return
		var last := 0
		var peak := 0
		for stamp in _play_times_us:
			peak = maxi(peak, stamp - last)
			last = stamp
		report.entry_samples.back()["defeat"] = {"ms": last * 0.001, "frames": _play_times_us.size(), "max_ms": peak * 0.001}
		expect("no grant",Campaign.records==before)
		await frames(6)
		var row:Control=b.hud._end_root.find_child("EndActions",true,false)
		expect("no adjustment on hero chapters",level not in ["level1","level6","level7"] or not row.find_child("AdjustSupport",true,false).visible)
		button=row.get_child(1) if step=="cold" else row.find_child("LowerDifficultyRetry",true,false)



func _measure_mode_changes(menu:Node) -> void:
	report.pid=OS.get_process_id()
	report.fixture="Main menu to campaign map and defense picker. Each mode is opened twice in this process. Captures excluded."
	report.entry_samples=[]
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var panel:=menu.find_child("CampaignMenuEntry",true,false)
	if not expect("campaign group",is_instance_valid(panel)):return
	var campaign:=panel.find_child("*",true,false) as Button
	var defense:Button
	for item:Button in menu.find_children("*","Button",true,false):
		if item.text.contains("驻守战"):defense=item
	if not expect("main menu choices",is_instance_valid(campaign) and is_instance_valid(defense)):return
	for label in ["campaign_first","defense_first","campaign_again","defense_again"]:
		var action:=campaign if label.begins_with("campaign") else defense
		var old_screen:="CampaignMapView" if action==campaign else "TwinShoalsTrialBtn"
		action.grab_focus()
		await frames(6)
		_measure_begin(label,-1)
		if not await click(action,label):return
		await frames(18)
		RenderingServer.frame_post_draw.disconnect(_record_presented_frame)
		capture_start=0
		var target:=menu.find_child(old_screen,true,false) as Control
		var focused:=get_viewport().gui_get_focus_owner()
		if not expect(label+" presented",is_instance_valid(target) and target.is_visible_in_tree() and timing.feedback>0):return
		if action==campaign:
			var pick:int=target.get("_selected_story_slot")
			await key(KEY_RIGHT)
			expect(label+" choose next",target.get("_selected_story_slot")==(pick+1)%8 and timing.ready>0)
			await key(KEY_LEFT)
			expect(label+" return to selection",target.get("_selected_story_slot")==pick)
		else:
			expect(label+" accepts keys",is_instance_valid(focused) and focused!=action and focused.is_visible_in_tree() and timing.ready>0)
		report.entry_samples.append(timing.duplicate(true))
		await snap(label)
		await key(KEY_ESCAPE)
		expect(label+" close",not is_instance_valid(menu.find_child(old_screen,true,false)))
		expect(label+" restore focus",get_viewport().gui_get_focus_owner()==action)

# Wall-clock, post-draw intervals in a real fight. Include selection, movement
# orders and camera input. Loading, retries and menu transitions are timed by
# measure_sortie / _measure_mode_changes, never mixed into this frame series.
var _play_times_us := PackedInt64Array()
var _play_start := 0

func _play_drawn() -> void:
	_play_times_us.append(Time.get_ticks_usec() - _play_start)

func _pan_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _measure_play(menu: Node, level: String, duration: int, full_hd: bool) -> void:
	report.pid = OS.get_process_id()
	report.level = level
	report.seconds = duration
	if not expect("play duration", duration >= 5 and duration <= 180): return
	# The common test launcher passes --max-fps 90. Restore the project default.
	Engine.max_fps = 0
	Settings.game_speed = 1.0
	Campaign.campaign_difficulty = "normal"
	var pixels := Vector2i(1920, 1080) if full_hd else Vector2i(1280, 720)
	if full_hd:
		DisplayServer.window_set_size(pixels)
		await frames(8)
		if not expect("physical Full HD viewport", get_viewport().get_texture().get_image().get_size() == pixels): return
	report.window = [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]
	if not expect("requested resolution", DisplayServer.window_get_size() == pixels): return
	if level == "classic":
		Campaign.defense_waves = 30
		Campaign.defense_random = false
		Campaign.ai_friendly = false
		Campaign.scale_on = false
		menu._show_defense()
		await frames()
		var classic: Button
		for child in menu.find_children("*", "Button", true, false):
			if child.is_visible_in_tree() and child.text.contains("30 关 · 经典"):
				classic = child
				break
		if not await click(classic, "classic"): return
	else:
		menu._show_story()
		await frames()
		menu._open_campaign_briefing(Campaign.index_for_id(level))
		await frames(6)
		if not await click(menu.find_child("BriefingLaunch", true, false) as Button, "sortie"): return
	var b := await _next_fight(-1)
	if b == null: return
	var expected := "skirmish" if level == "classic" else level
	if not expect("requested battle", b.level.id() == expected, b.level.id()): return
	report.vsync = DisplayServer.window_get_vsync_mode()
	report.refresh_hz = DisplayServer.screen_get_refresh_rate()
	report.max_fps = Engine.max_fps
	expect("default display configuration", report.vsync == DisplayServer.VSYNC_ENABLED and Engine.max_fps == 0)
	expect("normal speed", Engine.time_scale == 1.0 and Engine.physics_ticks_per_second == 60)
	await RenderingServer.frame_post_draw
	var start_center: Vector2 = b.camera.view_center()
	var pan_distance := 0.0
	var first_tick: int = b._ai_tick_frame
	_play_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(_play_drawn)
	timing = {}
	var ordered := await _time_command(b, level == "classic")
	var held: Key = KEY_NONE
	var active := true
	var snapshots := []
	var next_second := 0
	var rescue_order := false
	while ordered and (_play_times_us.is_empty() or _play_times_us[-1] < duration * 1000000):
		if not is_instance_valid(b) or b.phase != b.Phase.FIGHT or get_tree().paused or Engine.time_scale != 1.0:
			active = false
			break
		var elapsed := Time.get_ticks_usec() - _play_start
		# A stationary party loses the forest mission to its countdown.
		# Route the already selected actor through ordinary pathfinding.
		if level == "level6" and not rescue_order and elapsed >= 7000000:
			b.level.lu.order_move(b.map.cell_to_world(b.level.PINE))
			rescue_order = true
		# Pan away and back using actual input. Never teleport the camera or units.
		var part := elapsed % 6000000
		var key_now := KEY_RIGHT if part >= 1000000 and part < 1650000 else (KEY_LEFT if part >= 3000000 and part < 3650000 else KEY_NONE)
		if key_now != held:
			if held != KEY_NONE: _pan_key(held, false)
			if key_now != KEY_NONE: _pan_key(key_now, true)
			held = key_now
		pan_distance = maxf(pan_distance, start_center.distance_to(b.camera.view_center()))
		if elapsed >= next_second:
			var attacking := 0
			for u in b.units:
				if is_instance_valid(u) and u.hp > 0.0 and u._lunge > 0.0: attacking += 1
			snapshots.append([elapsed, b._mob_count, attacking])
			next_second += 1000000
		await RenderingServer.frame_post_draw
	RenderingServer.frame_post_draw.disconnect(_play_drawn)
	if held != KEY_NONE: _pan_key(held, false)
	report.draw_us = _play_times_us
	report.snapshots = snapshots
	report.hero = timing.get("hero", "")
	report.max_pan_px = pan_distance
	expect("fight at 1x throughout", active and ordered and is_instance_valid(b) and b.phase == b.Phase.FIGHT)
	expect("full sample", not _play_times_us.is_empty() and _play_times_us[-1] >= duration * 1000000)
	expect("camera responds", pan_distance > 5.0)
	if is_instance_valid(b):
		report.ticks = b._ai_tick_frame - first_tick
		expect("simulation advancing", report.ticks >= duration * 59)
		expect("no RNG issue", b.gameplay_rng_fault().is_empty())
