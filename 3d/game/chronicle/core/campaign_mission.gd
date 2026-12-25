extends RefCounted
## Per-battle mission state. Player UI locates tasks; request_action is reserved for QA drivers.
const FieldArrival = preload("res://chronicle/core/field_arrival.gd")
const STORY_PENDING := "pending"
const STORY_DONE := "done"
const STORY_MISSED := "missed"
const PRESENTATION_META := &"campaign_presentation_v1"
const LEVEL_BUTTON_IDS := {
	"level1": ["hg_chao_gai", "hg_liu_tang", "hg_bai_sheng", "hg_wu_yong", "hg_wuyong_decoy", "hg_wine_pair", "hg_auto_haul", "hg_empty_hands", "hg_transport_next", "hg_empty_carts", "hg_loaded_carts", "hg_send_empty_carts", "hg_send_loaded_carts", "hg_send_north_carts", "hg_view_north_carts", "hg_waiting", "hg_rally_waiting"],
	"level2": ["jiang_select_ambush", "jiang_depart", "jiang_find_rearguard", "jiang_bailong_meeting", "jiang_send_bailong", "jiang_select_rearguard", "jiang_return_rearguard", "jiang_board_rescued", "jiang_rescue_song", "jiang_rescue_dai"], "level3": ["zhu_select_shi_qian", "zhu_select_rescued", "zhu_find_camp_gold", "zhu_select_outside_camp", "zhu_return_wounded", "zhu_send_sun_li", "zhu_view_side_gate", "zhu_view_manor", "zhu_view_evacuation_danger"],
	"level4": ["lhm_locate_remaining", "lhm_flank_artillery", "lhm_select_east_artillery", "lhm_select_hook_team", "lhm_place_hook_line"], "level5": ["gao_end", "gao_escort", "gao_withdraw_escort_ships", "gao_return_liu_tang", "gao_recruit_liu_tang", "gao_select_fireboat", "gao_ignite_now"], "level6": ["pine_lu", "pine_heroes", "pine_intercept", "pine_route_gate", "pine_route_woods"],
	"level7": ["forest_wu", "forest_shi", "forest_shi_cheer", "forest_order_terms", "forest_order_shop", "forest_road_drink", "forest_road_provoke"], "level8": ["daming_select_insiders", "daming_select_wounded", "daming_evac_wounded", "daming_send_scout_fire", "daming_send_rescuer", "daming_switch_group"]}
const PRIMARY_LEVEL_BUTTON_IDS := ["gao_escort", "gao_withdraw_escort_ships", "gao_return_liu_tang", "gao_recruit_liu_tang", "gao_select_fireboat", "gao_ignite_now", "zhu_view_evacuation_danger", "zhu_return_wounded", "zhu_view_manor", "zhu_send_sun_li", "zhu_view_side_gate", "jiang_return_rearguard", "jiang_board_rescued", "jiang_send_bailong", "jiang_rescue_dai", "jiang_rescue_song", "daming_evac_wounded", "daming_send_rescuer", "daming_send_scout_fire", "hg_wuyong_decoy", "hg_wine_pair", "hg_auto_haul", "hg_rally_waiting", "hg_send_loaded_carts", "hg_send_empty_carts", "pine_heroes", "pine_intercept", "pine_route_gate", "pine_route_woods", "forest_shi_cheer", "forest_order_shop", "forest_road_provoke", "forest_road_drink", "lhm_select_east_artillery", "lhm_flank_artillery", "lhm_place_hook_line", "lhm_select_hook_team"]

var battle
var stage_id := ""
var stage_title := ""
var objective := ""
var core_goal := ""
var story_goals: Dictionary = {}
var story_contract_version := 1
var elapsed := 0.0
var events: Dictionary = {}
var report: Array[String] = []
var actions: Dictionary = {}
var active_action_id := ""
var _actor = null
var _progress := 0.0
var _retry := 0.0
var _generation := 0
const AUTO_DISPATCH_META := &"campaign_mission_auto_dispatch"
var touch_notes: RefCounted
var _panel: PanelContainer
var _toggle: Button
var _details: VBoxContainer
var _detail_scroll: ScrollContainer
var _expanded := false
var _restored_detail_scroll := Vector2i(-1, -1)
var _title: Label
var _core: Label
var _story: Label
var _objective: Label
var _buttons: VBoxContainer
var _status: Label
var _feedback_text := ""
var _feedback_active := false
var _feedback_left := 0.0
var _markers: Array = []
var stage_metrics: Array[Dictionary] = []
var total_game_seconds := 0.0
var _stage_started_ms := 0
var _stage_commands := 0
var _stage_repaths := 0
var _stage_interruptions := 0
var _metrics_closed := true
var _campaign_configured := false
var _story_miss_notified := false
var _result_frozen := false
var _result_cache: Dictionary = {}

func _init(owner) -> void:
	battle = owner
	_panel = PanelContainer.new()
	_panel.theme = UITheme.shared()
	_panel.name = "CampaignObjectives"
	_panel.position = Vector2(84, 78)
	_panel.custom_minimum_size = Vector2(148, 0)
	var style := UITheme.glass(Color("112b30e5"),14,6)
	style.set_content_margin_all(5.)
	_panel.add_theme_stylebox_override("panel", style)
	var outer := VBoxContainer.new()
	_panel.add_child(outer)
	_toggle = Button.new()
	_toggle.name = "ToggleObjectives"
	_toggle.text = "▶ 任务目标"
	_toggle.tooltip_text = "展开本关目标与任务定位按钮"
	_toggle.custom_minimum_size.y = 35
	_toggle.add_theme_font_size_override("font_size", 17)
	_toggle.add_theme_color_override("font_color",UITheme.PAPER_DARK)
	_toggle.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.toggle_mode = true
	_toggle.toggled.connect(_set_expanded)
	outer.add_child(_toggle)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "ObjectiveScroll"
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_detail_scroll)
	_detail_scroll.hide()
	_details = VBoxContainer.new()
	_details.name = "ObjectiveDetails"
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if battle.touch_orders:
		var gutter := MarginContainer.new()
		gutter.name = "ObjectiveGutter"
		gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The theme's wider thumb extends six units into the content area.
		gutter.add_theme_constant_override("margin_right", 18)
		_detail_scroll.add_child(gutter)
		gutter.add_child(_details)
	else:
		_detail_scroll.add_child(_details)
	_details.hide()
	var box := _details
	box.add_theme_constant_override("separation",9)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 19)
	_title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	box.add_child(_title)
	_core = Label.new()
	_core.custom_minimum_size.x = 262
	_core.add_theme_font_size_override("font_size", 16)
	_core.add_theme_color_override("font_color", UITheme.COMPLETE)
	_core.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_core.hide()
	box.add_child(_core)
	_story = Label.new()
	_story.custom_minimum_size.x = 262
	_story.add_theme_font_size_override("font_size", 15)
	_story.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.mouse_filter = Control.MOUSE_FILTER_PASS
	_story.hide()
	box.add_child(_story)
	_objective = Label.new()
	_objective.custom_minimum_size.x = 262
	_objective.add_theme_font_size_override("font_size", 15)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_objective)
	_buttons = VBoxContainer.new()
	box.add_child(_buttons)
	_status = Label.new()
	_status.custom_minimum_size.x = 262
	_status.add_theme_font_size_override("font_size", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	if battle.touch_orders:
		touch_notes = preload("res://chronicle/core/touch_mission.gd").new()
		touch_notes.setup(self)
	battle.hud.add_child(_panel)
	Localize.language_changed.connect(_on_language_changed)
	_panel.tree_exiting.connect(func() -> void:
		if Localize.language_changed.is_connected(_on_language_changed):
			Localize.language_changed.disconnect(_on_language_changed), CONNECT_ONE_SHOT)
	_panel.hide()

func _set_expanded(expanded: bool) -> void:
	if touch_notes:touch_notes.swipe.reset()
	_expanded = expanded
	_details.visible = expanded
	_detail_scroll.visible = expanded
	_toggle.text = Localize.text("▼ 收起任务" if expanded else "▶ 任务目标")
	_toggle.tooltip_text = Localize.text("收起任务详情，留出战场视野" if expanded else "展开本关目标与任务定位按钮")
	_layout_details()
	_panel.reset_size()
	queue_restored_detail_scroll()
	reveal_primary_level_button()

func detail_scroll_offset() -> Vector2i:
	if _restored_detail_scroll.x >= 0:
		return _restored_detail_scroll
	return Vector2i(_detail_scroll.scroll_horizontal, _detail_scroll.scroll_vertical)

# The SagaHUD can be hidden while a battle mounts. Keep its scroll preference
# until the native container is visible and has laid out its content.
func defer_detail_scroll(offset: Vector2i) -> void:
	_restored_detail_scroll = offset

func queue_restored_detail_scroll() -> void:
	if _restored_detail_scroll.x < 0 or not _detail_scroll.is_visible_in_tree():
		return
	var frame := _detail_scroll.get_tree().process_frame
	if not frame.is_connected(_apply_restored_detail_scroll):
		_detail_scroll.queue_sort()
		frame.connect(_apply_restored_detail_scroll, CONNECT_ONE_SHOT)

func _apply_restored_detail_scroll() -> void:
	if not is_instance_valid(_detail_scroll) or not _detail_scroll.is_visible_in_tree():
		return
	# The native range clamps a saved offset if the current viewport has less
	# scrollable space. A collapsed panel keeps the pending position until opened.
	var offset := _restored_detail_scroll
	_detail_scroll.scroll_horizontal = offset.x
	_detail_scroll.scroll_vertical = offset.y
	_restored_detail_scroll = Vector2i(-1, -1)
	# Opening an unscrolled older panel after continuing should reveal its new
	# primary action, just as opening a fresh panel does.
	if offset == Vector2i.ZERO and not _detail_scroll.get_tree().paused:
		reveal_primary_level_button()

func _layout_details() -> void:
	var width := 386.0 if Localize.is_wide_locale() else 332.0
	if touch_notes:width = touch_notes.width()
	var style := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style: style.set_content_margin_all(12. if _expanded else 5.)
	_panel.custom_minimum_size.x = width if _expanded else (touch_notes.tab_width() if touch_notes else 148.0)
	if _expanded:
		var chrome := _panel.get_theme_stylebox("panel").get_minimum_size().y + _toggle.get_combined_minimum_size().y
		chrome += float(_toggle.get_parent().get_theme_constant("separation"))
		var edge: float = touch_notes.bottom(battle.hud) if touch_notes else battle.hud.command_panel_top()
		var available: float = edge - _panel.position.y - chrome - 8.0
		_detail_scroll.custom_minimum_size = Vector2(width - 24.0, clampf(available, 0.0, 624.0 if touch_notes else 440.0))

func _on_language_changed(_locale: String) -> void:
	if not is_instance_valid(_panel): return
	_set_expanded(_expanded)
	_title.text = Localize.text(stage_title)
	set_objective(objective)
	_refresh_campaign_text()
	# The status binding refreshes before this signal; mirror feedback for diagnostics.
	if _feedback_active:
		_feedback_text = _status.text
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		if is_instance_valid(action.button):
			var template := "无法办理 · %s" if action.has("blocked_reason") else "查看 · %s"
			action.button.text = Localize.format_text(template, action.label)
			action.button.tooltip_text = Localize.text(String(action.blocked_reason)) if action.has("blocked_reason") else _locator_tooltip(action_id, action.actors)
		if is_instance_valid(action.marker): action.marker.queue_redraw()

func configure_campaign(core_text: String, goals: Array, contract_version := 1) -> void:
	# A battle owns one contract. Repeated start signals must not erase goals already
	# completed in an earlier act of the same battle.
	if _campaign_configured or _result_frozen:
		return
	_campaign_configured = true
	core_goal = core_text.strip_edges()
	story_contract_version = maxi(1, int(contract_version))
	story_goals.clear()
	for raw_goal in goals:
		if not raw_goal is Dictionary:
			continue
		var raw: Dictionary = raw_goal
		var goal_id := String(raw.get("id", "")).strip_edges()
		if goal_id == "" or story_goals.has(goal_id):
			continue
		var label := String(raw.get("label", goal_id)).strip_edges()
		story_goals[goal_id] = {
			"id": goal_id,
			"label": label if label != "" else goal_id,
			"required_events": _event_id_list(raw.get("required_events", [])),
			"forbidden_events": _event_id_list(raw.get("forbidden_events", [])),
			"state": STORY_PENDING,
			"note": "",
			"reason": "",
		}
	_evaluate_all_story_goals(false)
	_refresh_campaign_text()

func _event_id_list(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is String or value is StringName:
		var one := String(value).strip_edges()
		if one != "": out.append(one)
	elif value is Array or value is PackedStringArray:
		for item in value:
			var event_id := String(item).strip_edges()
			if event_id != "" and not out.has(event_id): out.append(event_id)
	return out

func complete_story_goal(goal_id: String, note := "") -> bool:
	if _result_frozen or not story_goals.has(goal_id):
		return false
	var goal: Dictionary = story_goals[goal_id]
	if String(goal.state) != STORY_PENDING:
		return false
	goal.state = STORY_DONE
	goal.note = note
	if note != "": report.append(Localize.format_text("演义完成 · %s：%s", [goal.label, note]))
	_refresh_campaign_text()
	return true

func miss_story_goal(goal_id: String, reason: String) -> bool:
	if _result_frozen or not story_goals.has(goal_id):
		return false
	var goal: Dictionary = story_goals[goal_id]
	if String(goal.state) == STORY_MISSED:
		return false
	goal.state = STORY_MISSED
	goal.reason = reason
	report.append(Localize.format_text("演义未成 · %s%s", [goal.label, "：" + reason if reason != "" else ""]))
	if not _story_miss_notified:
		_story_miss_notified = true
		battle.msg(Localize.format_text("演义条件未达成：%s。本关仍可继续。", (reason if reason != "" else String(goal.label))), 5.0)
	_refresh_campaign_text()
	return true

func result_snapshot(victory: bool) -> Dictionary:
	if _result_frozen:
		return _result_cache.duplicate(true)
	# Required events are only a candidate during play. Freeze them as DONE here
	# so a later forbidden event cannot leave a false full seal behind.
	_evaluate_all_story_goals(victory)
	if victory:
		# A required original-story beat that remained pending was not completed in
		# this run. Resolve it silently at settlement; runtime deviation already has
		# its own single notification path.
		for goal_id in story_goals:
			var pending: Dictionary = story_goals[goal_id]
			if String(pending.state) == STORY_PENDING:
				pending.state = STORY_MISSED
				pending.reason = "本局未完成"
	var done_ids: Array[String] = []
	var missed_ids: Array[String] = []
	var pending_ids: Array[String] = []
	var rows: Array[Dictionary] = []
	for goal_id in story_goals:
		var goal: Dictionary = story_goals[goal_id]
		var state := String(goal.state)
		if state == STORY_DONE: done_ids.append(goal_id)
		elif state == STORY_MISSED: missed_ids.append(goal_id)
		else: pending_ids.append(goal_id)
		rows.append({"id":goal_id,"label":String(goal.label),"state":state,
			"note":String(goal.note),"reason":String(goal.reason)})
	var total := story_goals.size()
	_result_cache = {
		"core_cleared": victory,
		"core_goal": core_goal,
		"story_complete": victory and total > 0 and done_ids.size() == total,
		"story_done": done_ids.size(),
		"story_total": total,
		"done_ids": done_ids,
		"missed_ids": missed_ids,
		"pending_ids": pending_ids,
		"goals": rows,
		"contract_version": story_contract_version,
	}
	_result_frozen = true
	_refresh_campaign_text()
	return _result_cache.duplicate(true)

func result_report(result: Dictionary) -> String:
	var total := int(result.get("story_total", 0))
	var lines: Array[String] = [Localize.format_text("基础通关：%s", ("完成" if bool(result.get("core_cleared", false)) else "未完成"))]
	if total > 0:
		lines.append(Localize.format_text("演义复现：%d/%d%s", [int(result.get("story_done", 0)), total,
			" · 获得演义印" if bool(result.get("story_complete", false)) else ""]))
	return "\n".join(lines)

func _evaluate_story_event(event_id: String) -> void:
	if _result_frozen:
		return
	for goal_id in story_goals:
		var goal: Dictionary = story_goals[goal_id]
		if goal.forbidden_events.has(event_id):
			# Forbidden event ids are stable implementation keys. They must never leak
			# into player-facing toasts or the battle report.
			miss_story_goal(goal_id, Localize.format_text("本局已偏离“%s”的原著条件", String(goal.label)))
	_refresh_campaign_text()

func _evaluate_all_story_goals(finalize_required := false) -> void:
	if _result_frozen:
		return
	for goal_id in story_goals:
		var goal: Dictionary = story_goals[goal_id]
		var forbidden: Array = goal.forbidden_events
		var violated := false
		for event_id in forbidden:
			if events.has(event_id):
				miss_story_goal(goal_id, Localize.format_text("本局已偏离“%s”的原著条件", String(goal.label)))
				violated = true
				break
		if violated or String(goal.state) != STORY_PENDING:
			continue
		var required: Array = goal.required_events
		if finalize_required and not required.is_empty() \
				and required.all(func(required_id): return events.has(required_id)):
			complete_story_goal(goal_id)

## A read-only view shared by compact and expanded panels. A satisfied
## requirement can still be lost later, so only settlement may award a seal.
static func story_readout(goals: Dictionary, observed: Dictionary, frozen: bool) -> Dictionary:
	var done := 0
	var provisional := 0
	var next_label := ""
	var rows: Array[String] = []
	for goal_id in goals:
		var goal: Dictionary = goals[goal_id]
		var state := String(goal.state)
		var label := Localize.text(String(goal.label))
		if not frozen:
			for event_id in goal.forbidden_events:
				if observed.has(event_id):
					state = STORY_MISSED
					break
		if state == STORY_DONE: done += 1
		var icon := "✓" if state == STORY_DONE else ("×" if state == STORY_MISSED else "○")
		var progress := ""
		var required: Array = goal.required_events
		if state == STORY_PENDING and not frozen:
			var matched := 0
			for event_id in required:
				if observed.has(event_id): matched += 1
			if not required.is_empty(): progress = " %d/%d" % [matched, required.size()]
			if matched > 0 and matched == required.size():
				icon = "◐"
				provisional += 1
			elif next_label == "":
				next_label = label + (progress if required.size() > 1 else "")
		rows.append("%s %s%s" % [icon, label, progress])
	var tally := done + provisional
	if provisional:
		var notice := Localize.text("暂计，胜利时结算")
		rows.append("◐ " + notice)
		if next_label == "": next_label = notice
	var short_text := ""
	if next_label != "":
		short_text = Localize.format_text("演义挑战 %d/%d · %s", [tally, goals.size(), next_label])
		if provisional: short_text = "◐ " + short_text
	elif frozen and done == goals.size() and done > 0:
		short_text = Localize.format_text("演义挑战 %d/%d · 已全部达成", [done, goals.size()])
	else:
		short_text = Localize.format_text("演义挑战 %d/%d", [done, goals.size()])
	var detail := Localize.format_text("演义目标（可选） %d/%d\n%s", [tally, goals.size(), "\n".join(rows)])
	return {"short": short_text, "detail": detail, "done": done, "provisional": provisional}

func _refresh_campaign_text() -> void:
	if _core == null or _story == null:
		return
	_core.visible = core_goal != ""
	_core.text = Localize.text("核心目标 · ") + Localize.text(core_goal) if core_goal != "" else ""
	_story.visible = not story_goals.is_empty()
	if story_goals.is_empty():
		_story.text = ""
		_story.tooltip_text = ""
		return
	var view := story_readout(story_goals, events, _result_frozen)
	var compact: bool = battle.level != null and battle.level.has_method("compact_mission_panel") and battle.level.compact_mission_panel()
	_story.text = view.short if compact else view.detail
	_story.tooltip_text = view.detail if compact else ""

func begin(new_id: String, title: String, text: String) -> void:
	if active_action_id!="": _stage_interruptions+=1
	_clear_auto_dispatch(_actor)
	_clear_manual_action_orders()
	_close_stage_metrics("transition")
	_generation += 1
	if touch_notes:
		touch_notes.swipe.reset()
		_detail_scroll.scroll_vertical = 0
	stage_id = new_id
	stage_title = title
	elapsed = 0.0
	_stage_started_ms = Time.get_ticks_msec()
	_stage_commands = 0
	_stage_repaths = 0
	_stage_interruptions = 0
	_metrics_closed = false
	actions.clear()
	active_action_id = ""
	_actor = null
	_progress = 0.0
	for child in _buttons.get_children():
		child.queue_free()
	for marker in _markers:
		if is_instance_valid(marker): marker.queue_free()
	_markers.clear()
	_title.text = Localize.text(title)
	_feedback_text = ""
	_feedback_left = 0.0
	set_objective(text)
	set_status("让对应人物在圈内停下，留意现场提示。")
	recheck_state()


## 状态驱动幂等重检：阶段切换、关键事件、单位结算与读档恢复后重检条件，防隐蔽软锁。
func recheck_state() -> void:
	if _result_frozen or not is_instance_valid(_panel):
		return
	if has_meta(&"_recheck_active"):
		return
	set_meta(&"_recheck_active", true)
	_evaluate_all_story_goals(false)
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		if bool(action.get("done", false)):
			if is_instance_valid(action.get("button")):
				action.button.disabled = true
			if is_instance_valid(action.get("actor_button")):
				action.actor_button.disabled = true
			if is_instance_valid(action.get("marker")):
				action.marker.hide()
		elif is_instance_valid(action.get("marker")):
			var seconds := 0.0
			if action_id == active_action_id:
				seconds = _progress
			elif bool(action.get("parallel", false)):
				seconds = float(action.get("parallel_progress", 0.0))
			action.marker.set_progress(seconds, action.duration)
	if battle != null and battle.phase == battle.Phase.FIGHT and battle.level != null and battle.level.has_method("recheck_mission_state"):
		battle.level.recheck_mission_state(battle)
	_refresh_campaign_text()
	remove_meta(&"_recheck_active")


## 允许指定任务由多个单位并发推进，不受全局单槽 active_action_id 串行排队阻塞。
func set_action_parallel(action_id: String, enabled := true) -> void:
	if not actions.has(action_id):
		return
	actions[action_id]["parallel"] = enabled
	if enabled and not actions[action_id].has("parallel_progress"):
		actions[action_id]["parallel_progress"] = 0.0
	if not enabled and active_action_id != action_id:
		actions[action_id].marker.set_progress(0.0, actions[action_id].duration)

## Change the heading while ongoing economy, actions and their progress continue.
func set_title(text: String) -> void:
	stage_title = text
	_title.text = Localize.text(text)

func set_objective(text: String) -> void:
	objective = text
	_objective.text = touch_notes.objective(text) if touch_notes else Localize.text(text)

func set_status(text: String) -> void:
	# Keep source/template bindings, including messages formatted by the caller.
	# Every replacement retires any older feedback independently of its wording.
	Localize.bind_text(_status, text)
	_feedback_active = false
	_feedback_text = ""
	_feedback_left = 0.0

## Brief explanations outlive periodic help, but never delay an order or progress.
func set_feedback(text: String, seconds := 2.5) -> void:
	set_status(text)
	_feedback_active = true
	_feedback_text = _status.text
	_feedback_left = maxf(0.0, seconds)

func set_guidance(text: String) -> void:
	if active_action_id != "" or (_feedback_left > 0.0 and _feedback_active):
		return
	set_status(text)

var _scroll: ScrollContainer
var _scroll_content: VBoxContainer
## Optional long objective list: keep title/core and live action feedback fixed.
## The middle story/locator list scrolls within the space above command cards.
func enable_scrolling() -> void:
	# All expanded objective panels now share one bounded scroll region.
	_scroll = _detail_scroll
	_scroll_content = _details


func _locator_tooltip(action_id: String, actors: Array) -> String:
	var level = battle.get("level")
	if level != null and level.has_method("action_locator_hint") and not battle.hud.touch_ui:
		var hint: String = level.action_locator_hint(action_id)
		if not hint.is_empty():
			return Localize.text(hint)
	return Localize.format_text("定位现场；移动、攻击和交互均由玩家下令。建议人物：%s", _actor_labels(actors))


func add_action(action_id: String, label: String, cell: Vector2i, actors: Array, duration := 1.0, reach := 96.0, click_reach := 48.0, show_button := true) -> void:
	if actions.has(action_id):
		return
	var button = null
	if show_button:
		button = Button.new()
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.text = Localize.format_text("查看 · %s", label)
		button.custom_minimum_size.y = 32
		button.add_theme_font_size_override("font_size", 15)
		button.tooltip_text = Localize.format_text("定位现场；移动、攻击和交互均由玩家下令。建议人物：%s", _actor_labels(actors))
		button.set_meta(PRESENTATION_META, {"kind": "action", "action_id": action_id})
		button.pressed.connect(focus_action.bind(action_id))
		_buttons.add_child(button)
	var marker := MissionMarker.new()
	marker.position = battle.map.cell_to_world(cell)
	marker.label = label
	marker.number = actions.size()+1
	marker.show_caption = not show_button
	marker.z_index = 3450
	marker.set_meta(PRESENTATION_META, {"kind": "marker", "action_id": action_id})
	battle.fx_root.add_child(marker)
	_markers.append(marker)
	battle.map.sync_render_position(marker)
	# click_reach 只判断玩家是否明确点中标记；reach 是人物办理距离。二者
	# 必须分开，拥挤场景放宽人物距离时不能顺便吞掉附近普通移动命令。
	actions[action_id] = {"label": label, "cell": cell, "actors": actors, "duration": maxf(0.1, duration),
		"reach":clampf(reach,24.0,160.0), "click_reach":clampf(click_reach,24.0,64.0), "button": button,
		"show_button": show_button, "done": false}
	actions[action_id]["marker"] = marker
	if not show_button:
		set_status("让对应人物在圈内停下，留意现场提示。")

## Pure location button: no task registration, selection, movement or timer.
func add_map_locator(label: String, cell: Vector2i) -> Button:
	var button := Button.new()
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Localize.bind_format(button, "查看 · %s", label)
	button.custom_minimum_size.y=32
	button.add_theme_font_size_override("font_size",15)
	Localize.bind_text(button, "只定位地图；选人和移动仍由玩家指挥。", &"tooltip_text")
	button.set_meta(PRESENTATION_META, {"kind": "map", "label": label, "cell": cell})
	button.pressed.connect(_activate_map_locator.bind(label, cell))
	_buttons.add_child(button)
	return button

func _activate_map_locator(label: String, cell: Vector2i) -> void:
	if battle.phase != battle.Phase.FIGHT: return
	battle.center_camera_cell(cell)
	set_status(Localize.format_text("%s%s%s", ["已定位：", label, "。此按钮只移动镜头，请自行选人下令。"]))

func update_action_actors(action_id: String, actor_keys: Array) -> void:
	if not actions.has(action_id):
		return
	var action: Dictionary = actions[action_id]
	action["actors"] = actor_keys
	var button = action.get("button")
	if is_instance_valid(button):
		button.tooltip_text = _locator_tooltip(action_id, actor_keys)
	_refresh_marker_captions()

func focus_action(action_id: String) -> bool:
	if battle.phase != battle.Phase.FIGHT or not actions.has(action_id):
		return false
	var action: Dictionary = actions[action_id]
	if action.done:
		return false
	battle.center_camera_cell(action.cell)
	set_status(String(action.get("blocked_reason", "")))
	if _status.text.is_empty():
		var prompt := "已定位：%s。选中%s后轻点旗标，到场停留%s秒。" if battle.hud.touch_ui \
			else "已定位：%s。选中%s后右键旗标，停留%s秒。"
		if FieldArrival.policy(action_id) != FieldArrival.MANUAL or action.get("parallel", false):
			prompt = "%s · 让%s到圈内停留%s秒。"
		var caption := "%d · %s" % [action.marker.number, Localize.text(action.label)]
		set_status(Localize.format_text(prompt, [caption, _actor_labels(action.actors), str(action.duration)]))
		if _marker_shown(action.marker):
			action.marker.flash_locator()
	return true

## Locator only: select and show the required actor without issuing any order.
func add_actor_locator(action_id: String, actor_key: String) -> void:
	var button := Button.new()
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Localize.bind_render(button, _actor_locator_text.bind(actor_key))
	Localize.bind_text(button, "选中并定位人物；随后在战场的任务旗标处下令。", &"tooltip_text")
	button.set_meta(PRESENTATION_META, {"kind": "actor", "action_id": action_id, "actor_key": actor_key})
	button.pressed.connect(_activate_actor_locator.bind(action_id, actor_key))
	_buttons.add_child(button)
	actions[action_id]["actor_button"] = button

func _actor_locator_text(actor_key: String) -> String:
	return Localize.format_text("选中 · %s", _actor_labels([actor_key]))

func _activate_actor_locator(action_id: String, actor_key: String) -> void:
	if not actions.has(action_id): return
	for u in battle.units:
		if is_instance_valid(u) and u.key == actor_key and _valid_action_actor(u, actions[action_id]):
			battle.select_single(u, false)
			battle.center_camera_cell(battle.map.world_to_cell(u.position))
			var prompt := "已选中%s；轻点%d号旗标办理%s。" if battle.hud.touch_ui else "已选中%s；右键%d号旗标办理%s。"
			if FieldArrival.policy(action_id) != FieldArrival.MANUAL or actions[action_id].get("parallel", false):
				prompt = "%s · 到%d号地点停下，%s。"
			set_status(Localize.format_text(prompt, [u.display_name, actions[action_id].marker.number, actions[action_id].label]))
			return
	set_status(Localize.format_text("所需人物无法行动：%s。", _actor_labels([actor_key])))

## Official chapter controls use a stable id and a fixed installed Level method.
## No Callable, script path or translated button text is loaded from a save.
func add_level_button(button_id: String, label: String, tooltip := "") -> Button:
	if not LEVEL_BUTTON_IDS.get(battle.level.id(), []).has(button_id): return null
	var button := Button.new()
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 32
	button.add_theme_font_size_override("font_size", 15)
	Localize.bind_text(button, label)
	if tooltip != "": Localize.bind_text(button, tooltip, &"tooltip_text")
	button.set_meta(PRESENTATION_META, {"kind": "level", "button_id": button_id, "label": label, "tooltip": tooltip})
	button.pressed.connect(_activate_level_button.bind(button_id))
	_buttons.add_child(button)
	return button

func find_level_button(button_id: String) -> Button:
	for child in _buttons.get_children():
		if child is Button and not child.is_queued_for_deletion():
			var descriptor: Dictionary = child.get_meta(PRESENTATION_META, {})
			if descriptor.get("button_id") == button_id:
				return child
	return null


func reveal_primary_level_button() -> void:
	if not _expanded or _restored_detail_scroll.x >= 0:
		return
	var button: Button
	for id: String in PRIMARY_LEVEL_BUTTON_IDS:
		button = find_level_button(id)
		if button != null and not button.disabled:
			break
	if button == null or button.disabled:
		return
	await _panel.get_tree().process_frame
	if is_instance_valid(button) and not button.disabled and button.is_visible_in_tree() and _restored_detail_scroll.x < 0:
		_detail_scroll.ensure_control_visible(button)


func _activate_level_button(button_id: String) -> void:
	if battle.phase != battle.Phase.FIGHT or not LEVEL_BUTTON_IDS.get(battle.level.id(), []).has(button_id): return
	if battle.level.has_method("activate_mission_button"):
		battle.level.activate_mission_button(battle, button_id)

func block_action(action_id: String, reason: String) -> void:
	if not actions.has(action_id) or actions[action_id].done: return
	var action: Dictionary = actions[action_id]
	if action.get("blocked_reason", "") == reason: return
	_clear_manual_action_orders(action_id)
	action["blocked_reason"] = reason
	if active_action_id == action_id: on_player_order(_actor)
	if is_instance_valid(action.button):
		action.button.text = Localize.format_text("无法办理 · %s", action.label)
		action.button.tooltip_text = reason
	if is_instance_valid(action.get("actor_button")): action.actor_button.disabled = true
	action.marker.hide()
	set_feedback(reason)

## Called only for a real non-queued ground move. The selected actor must reach
## the task center, rather than an outlying formation slot. No unselected unit
## is recruited and no move/attack/hold intent is synthesized by the mission.
func _nearest_clicked_action(target: Vector2) -> String:
	var nearest := ""
	var best := INF
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		if action.done: continue
		var distance: float = target.distance_to(battle.map.cell_to_world(action.cell))
		if distance <= float(action.click_reach) and distance < best:
			nearest = String(action_id)
			best = distance
	return nearest

func _marker_shown(marker)->bool:
	if not is_instance_valid(marker):return false
	# Three-dimensional scenes hide the old world root, including its legacy marker sprites.
	return marker.visible and marker.is_inside_tree() if battle.viewport_bridge!=null else marker.is_visible_in_tree()

func needs_explicit_order(id: String) -> bool:
	match id:
		"withdraw_now", "gao_prepare", "gao_fire_0", "gao_fire_1", "daming_fire":
			return true
		"gao_liu_return":
			return not has_event("fire_escort_safe")
		"daming_rescue":
			return not battle.level.signaled and not battle.level.gate_open
	return false


func clicked_pennant_target(movers: Array, screen_point: Vector2, cursor:=Vector2.INF) -> Vector2:
	if battle.phase != battle.Phase.FIGHT or movers.is_empty():
		return Vector2.INF
	var best := INF
	var destination := Vector2.INF
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		var marker = action.get("marker")
		if action.done or not String(action.get("blocked_reason", "")).is_empty() \
				or not _marker_shown(marker):
			continue
		var distance:=INF
		if battle.viewport_bridge!=null:
			distance=battle.viewport_bridge.pennant_distance(marker.position,cursor)
			# 不可逆操作只认菱形旗面。旗杆和脚下空地仍能点地走位。
			if needs_explicit_order(action_id) and distance > (24.0 * 24.0 if battle.touch_orders else 19.0 * 19.0):
				continue
		else:
			var relative: Vector2 = screen_point - battle.to_screen(marker.position)
			var handle := MissionMarker.PENNANT_HIT_RECT
			if MissionMarker.NUMBER_BADGE.has_point(relative):
				handle = MissionMarker.NUMBER_BADGE
			elif not handle.has_point(relative):
				continue
			distance=relative.distance_squared_to(handle.get_center())
		if distance >= best or not movers.any(func(unit): return _valid_action_actor(unit, action)):
			continue
		var target: Vector2 = battle.map.cell_to_world(action.cell)
		# Keep the existing task receipt and its same-cell tie-breaking.
		if not battle.is_explored_world(target) or _nearest_clicked_action(target) != action_id:
			continue
		best = distance
		destination = target
	return destination


func has_eligible_pennant_for(movers: Array) -> bool:
	if battle.phase != battle.Phase.FIGHT or movers.is_empty():
		return false
	for action_id in actions:
		var action: Dictionary = actions[action_id]
		var marker = action.get("marker")
		if action.done or not String(action.get("blocked_reason", "")).is_empty() \
				or not _marker_shown(marker):
			continue
		if not movers.any(func(unit): return _valid_action_actor(unit, action)):
			continue
		var target: Vector2 = battle.map.cell_to_world(action.cell)
		if battle.is_explored_world(target) and _nearest_clicked_action(target) == action_id:
			return true
	return false


func can_tap_action(movers: Array, target: Vector2, require_flag_ring := false) -> bool:
	var action_id := _nearest_clicked_action(target)
	if action_id.is_empty():
		return false
	var action: Dictionary = actions[action_id]
	# In a group, select a ship outside the drawn flag ring as usual.
	if require_flag_ring and target.distance_to(battle.map.cell_to_world(action.cell)) > MissionMarker.RING_RADIUS:
		return false
	return String(action.get("blocked_reason","")).is_empty() \
		and movers.any(func(unit): return _valid_action_actor(unit,action))

func prepare_manual_move(movers: Array, target: Vector2, nearest := "") -> Dictionary:
	if nearest.is_empty():
		nearest = _nearest_clicked_action(target)
	if nearest.is_empty(): return {}
	var action: Dictionary = actions[nearest]
	if not String(action.get("blocked_reason", "")).is_empty():
		set_feedback(action.blocked_reason)
		return {}
	var destination: Vector2 = battle.map.cell_to_world(action.cell)
	var candidate = null
	var best := INF
	for u in movers:
		if _valid_action_actor(u, action) and u.position.distance_squared_to(destination) < best:
			candidate = u
			best = u.position.distance_squared_to(destination)
	if candidate == null:
		var prompt := "需要%s：请选中该人物，再轻点%d号旗标。" if battle.hud.touch_ui \
			else "需要%s：请选中该人物，再右键%d号旗标。"
		var tip := Localize.format_text(prompt, [_actor_labels(action.actors), action.marker.number])
		set_feedback(tip)
		if battle != null and battle.has_method("msg"):
			battle.msg(tip, 3.5)
		return {}
	set_status(Localize.format_text("%s正赶往%d号地点，到场后停留%s秒。", [candidate.display_name, action.marker.number, str(action.duration)]))
	return {"actor":candidate, "target":destination}

func _refresh_marker_captions() -> void:
	for action_id in actions:
		var marker = actions[action_id].marker
		# The numbered SagaHUD button already contains the full instruction. Repeating it
		# over the destination obscures the person/boat when an actor arrives there.
		marker.show_caption = not bool(actions[action_id].get("show_button", true))
		marker.queue_redraw()

func request_action(action_id: String) -> bool:
	if battle.phase != battle.Phase.FIGHT or not actions.has(action_id):
		return false
	var action: Dictionary = actions[action_id]
	if action.done or not String(action.get("blocked_reason", "")).is_empty() or active_action_id == action_id:
		return false
	var destination: Vector2 = battle.map.cell_to_world(action.cell)
	var candidate = null
	var best := INF
	for u in battle.units:
		if not _valid_action_actor(u, action):
			continue
		var score: float = u.position.distance_squared_to(destination)
		if battle.selection.has(u):
			score -= 100000000.0
		if score < best:
			candidate = u
			best = score
	if candidate == null:
		set_status("所需人物不在场，或仍被绑缚。")
		return false
	_start_action(action_id, candidate, true)
	return true

func _start_action(action_id: String, candidate, dispatch: bool) -> void:
	var action: Dictionary = actions[action_id]
	_stage_commands += 1
	if active_action_id != "":
		_stage_interruptions += 1
		_clear_auto_dispatch(_actor)
		_set_active_progress(0.0)
	action.erase("field_active")
	_actor = candidate
	active_action_id = action_id
	_set_active_progress(0.0)
	_retry = 0.0
	if dispatch:
		var destination: Vector2 = battle.map.cell_to_world(action.cell)
		_actor.set_meta(AUTO_DISPATCH_META, true)
		_actor.clear_mission_order_intent()
		_actor.order_move(destination)
		_actor.manual_order_t = 60.0
		set_status(Localize.format_text("%s：前往%s", [_actor.display_name, action.label]))
	else:
		# Claim exactly one compatible action for this player command. Otherwise a
		# newly-added colocated follow-up could consume the same old move order.
		_actor.manual_order_t = 0.0
		_actor.manual_order_active = false
		_actor.clear_mission_order_intent()
		set_status(Localize.format_text("%s · %s", [_actor.display_name, action.label]))
	_refresh_marker_captions()

func _valid_action_actor(u, action: Dictionary) -> bool:
	if not is_instance_valid(u) or u.hp <= 0 or u.faction != SagaUnit.FACTION_LIANG or u.is_summon or u.is_captive or u.garrisoned or u.story_outcome != "":
		return false
	return action.actors.is_empty() or action.actors.has(u.key)

func _clear_auto_dispatch(candidate) -> void:
	if not is_instance_valid(candidate):
		return
	candidate.clear_mission_order_intent()
	if bool(candidate.get_meta(AUTO_DISPATCH_META, false)):
		candidate.remove_meta(AUTO_DISPATCH_META)
		# The task button uses this timer only to protect its route from battle AI.
		# Clearing it prevents a newly-created action at the same marker from being
		# mistaken for a fresh player order after the first action completes.
		candidate.manual_order_t = 0.0
		candidate.manual_order_active = false

func on_player_order(candidate) -> void:
	FieldArrival.interrupt(self, candidate)
	if active_action_id == "" or candidate != _actor:
		return
	_stage_interruptions += 1
	_clear_auto_dispatch(candidate)
	_set_active_progress(0.0)
	actions[active_action_id].erase("field_active")
	active_action_id = ""
	_actor = null
	_retry = 0.0
	set_feedback("玩家已改令，现场动作取消。")
	_refresh_marker_captions()


func _set_active_progress(seconds: float) -> void:
	_progress = seconds
	var action: Dictionary = actions[active_action_id]
	action.marker.set_progress(seconds, action.duration)


func _consume_mission_order_token(token: int) -> void:
	if token <= 0:
		return
	for unit in battle.units:
		if is_instance_valid(unit) and unit.mission_order_token == token:
			unit.clear_mission_order_intent()

## A task can wait behind another actor without losing its already-arrived click.
## Keep only that live task's arrival grace, never a general movement receipt.
## SagaUnit's normal new-order path still cancels the receipt immediately.
func _retain_waiting_manual_arrivals() -> void:
	for unit in battle.units:
		if not is_instance_valid(unit) or unit.mission_order_active or unit.mission_order_arrival_t <= 0.0 \
				or unit.mission_order_token <= 0 or unit.mission_order_target == Vector2.INF:
			continue
		var action_id := _nearest_clicked_action(unit.mission_order_target)
		if action_id.is_empty() or bool(unit.get_meta(AUTO_DISPATCH_META, false)):
			continue
		var action: Dictionary = actions[action_id]
		var destination: Vector2 = battle.map.cell_to_world(action.cell)
		if not String(action.get("blocked_reason", "")).is_empty() or not _valid_action_actor(unit, action) \
				or unit.position.distance_to(destination) > float(action.reach) \
				or not battle.map._segment_open(unit.position, destination, unit.movement_profile):
			unit.clear_mission_order_intent()
			continue
		unit.mission_order_arrival_t = maxf(unit.mission_order_arrival_t, 0.35)

## Consume before changing/removing a task so an old click cannot resolve to a
## neighbouring or newly-created follow-up marker after the original disappears.
func _clear_manual_action_orders(action_id := "") -> void:
	for unit in battle.units:
		if not is_instance_valid(unit) or unit.mission_order_token <= 0:
			continue
		if action_id.is_empty() or _nearest_clicked_action(unit.mission_order_target) == action_id:
			unit.clear_mission_order_intent()

func _try_manual_action() -> bool:
	if battle.phase != battle.Phase.FIGHT or active_action_id != "":
		return false
	var selected_action_id := ""
	var selected_candidate = null
	var best_click_distance := INF
	var best_actor_distance := INF
	for u in battle.units:
		# Resolve this unit's original click before considering its current reach.
		# Passing a neighbouring marker cannot retarget the order; another unit's
		# independent click may still start its own action while this unit travels.
		if not is_instance_valid(u) or (not u.mission_order_active and u.mission_order_arrival_t <= 0.0) \
				or u.mission_order_token <= 0 or u.mission_order_target == Vector2.INF \
				or bool(u.get_meta(AUTO_DISPATCH_META, false)):
			continue
		var action_id := _nearest_clicked_action(u.mission_order_target)
		if action_id.is_empty(): continue
		var action: Dictionary = actions[action_id]
		if not String(action.get("blocked_reason", "")).is_empty() or not _valid_action_actor(u, action): continue
		if battle.level.has_method("can_start_manual_mission_action") and not battle.level.can_start_manual_mission_action(battle, action_id):
			continue
		var destination: Vector2 = battle.map.cell_to_world(action.cell)
		if FieldArrival.policy(action_id) == FieldArrival.PASSIVE and not FieldArrival.wait_reason(battle, action_id, u).is_empty():
			continue
		var click_distance: float = u.mission_order_target.distance_to(destination)
		# 旧移动命令不能因目标附近新生成了一面旗就花费物资或改变结局。
		if needs_explicit_order(action_id) and not u.mission_order_target.is_equal_approx(destination):
			continue
		var distance: float = u.position.distance_to(destination)
		if distance > float(action.reach) or not battle.map._segment_open(u.position, destination, u.movement_profile):
			continue
		if click_distance < best_click_distance - 0.01 \
				or (is_equal_approx(click_distance, best_click_distance) and distance < best_actor_distance):
			selected_action_id = action_id
			selected_candidate = u
			best_click_distance = click_distance
			best_actor_distance = distance
	if selected_candidate != null:
		# 一次群选移动共享同一 token；任何一项认领后整组凭证同时消费，
		# 不允许同一右键在相邻标记间连续办理多项任务。
		_consume_mission_order_token(int(selected_candidate.mission_order_token))
		_start_action(selected_action_id, selected_candidate, false)
		return true
	return false

func _actor_labels(actor_keys: Array) -> String:
	if actor_keys.is_empty():
		return Localize.text("任一可行动好汉")
	var names: Array[String] = []
	for key_value in actor_keys:
		var key := String(key_value)
		if key.begins_with("__") and not battle._defs.has(key):
			continue
		var label := key
		if battle._defs.has(key):
			label = String(battle._defs[key].get("name", key))
		names.append(Localize.text(label))
	if names.is_empty():
		return Localize.text("暂时无人可接手")
	return "、".join(names)

func tick(delta: float) -> void:
	_panel.visible = battle.phase == battle.Phase.FIGHT and stage_id != ""
	if not _panel.visible:
		return
	if _feedback_left > 0.0:
		_feedback_left = maxf(0.0, _feedback_left - delta)
	_panel.position = battle.hud.campaign_objective_position()
	if _expanded:
		if touch_notes:touch_notes.swipe.coast(delta)
		_layout_details()
		queue_restored_detail_scroll()
	_panel.reset_size()
	elapsed += delta
	total_game_seconds += delta
	if has_meta(&"_run_campaign_mission_restored") and not has_meta(&"_post_restore_rechecked"):
		set_meta(&"_post_restore_rechecked", true)
		recheck_state()
	_tick_parallel_actions(delta)
	if active_action_id != "":
		_retain_waiting_manual_arrivals()
	if active_action_id == "":
		if not _try_manual_action():
			FieldArrival.try_start(self, delta)
		if active_action_id == "":
			return
	if not is_instance_valid(_actor) or _actor.hp <= 0 or _actor.story_outcome != "" or _actor.is_captive or _actor.garrisoned:
		_stage_interruptions += 1
		_clear_auto_dispatch(_actor)
		_set_active_progress(0.0)
		actions[active_action_id].erase("field_active")
		active_action_id = ""
		_actor = null
		_retry = 0.0
		set_feedback("办理中断：人物已无法行动。")
		return
	var action: Dictionary = actions[active_action_id]
	var destination: Vector2 = battle.map.cell_to_world(action.cell)
	_retry += delta
	# Some escort actions allow a small collision margin after actual arrival.
	# New player commands still cancel immediately through on_player_order().
	var progress_reach: float = float(action.reach) + clampf(float(action.get("settle_margin",0.0)),0.0,16.0)
	var on_site := bool(action.get("field_active", false))
	if on_site:
		progress_reach = FieldArrival.radius(active_action_id, action)
	var away: bool = _actor.position.distance_to(destination) > progress_reach \
		or not battle.map._segment_open(_actor.position, destination, _actor.movement_profile)
	if on_site:
		var waiting := FieldArrival.wait_reason(battle, active_action_id, _actor)
		if away or not waiting.is_empty() or not FieldArrival.free_to_interact(_actor) or not _valid_action_actor(_actor, action):
			_stage_interruptions += 1
			_set_active_progress(0.0)
			action.erase("field_active")
			active_action_id = ""
			_actor = null
			_retry = 0.0
			set_feedback("现场动作中断，等人员就位再继续。" if waiting.is_empty() else waiting)
			_refresh_marker_captions()
			return
	if away:
		_set_active_progress(0.0)
		if _retry > 3.0:
			if bool(_actor.get_meta(AUTO_DISPATCH_META, false)):
				# request_action() 只保留给自动回归夹具；玩家界面不会进入该分支。
				_stage_repaths += 1
				_actor.order_move(destination)
				_retry = 0.0
			else:
				var interrupted_actor = _actor
				active_action_id = ""
				_actor = null
				_retry = 0.0
				set_feedback(Localize.format_text("%s离开办理范围；请重新下令到目标标记。", interrupted_actor.display_name))
		return
	_actor.order_stop()
	_set_active_progress(_progress + delta)
	set_status(Localize.format_text("%s：%s %d%%", [_actor.display_name, action.label, mini(100, int(100.0 * _progress / action.duration))]))
	if _progress < action.duration:
		return
	# Commit before callback: another hit/click or a phase switch cannot resolve it twice.
	var finished := active_action_id
	var actor = _actor
	_clear_auto_dispatch(actor)
	_clear_manual_action_orders(finished)
	action.erase("field_active")
	action.done = true
	if is_instance_valid(action.button):
		action.button.disabled = true
	if is_instance_valid(action.get("actor_button")): action.actor_button.disabled = true
	action.marker.hide()
	active_action_id = ""
	_actor = null
	_refresh_marker_captions()
	# Actions may supply their own success toast via mark()/level callback.
	# Skip the generic label toast then so the right side does not stack near-duplicates.
	if not bool(action.get("quiet_complete", false)):
		mark("action:%s:%s" % [stage_id, finished], String(action.label))
	else:
		events["action:%s:%s" % [stage_id, finished]] = true
		report.append(String(action.label))
	battle.level.on_mission_action(battle, finished, actor)

func _tick_parallel_actions(delta: float) -> void:
	if battle.phase != battle.Phase.FIGHT:
		return
	var ids: Array = actions.keys()
	for action_id in ids:
		if not actions.has(action_id):
			continue
		var action: Dictionary = actions[action_id]
		if not bool(action.get("parallel", false)) or bool(action.get("done", false)):
			continue
		if not String(action.get("blocked_reason", "")).is_empty() or active_action_id == action_id:
			continue
		var destination: Vector2 = battle.map.cell_to_world(action.cell)
		var reach: float = float(action.reach) + clampf(float(action.get("settle_margin", 0.0)), 0.0, 16.0)
		var actor = null
		for u in battle.units:
			if not is_instance_valid(u) or not _valid_action_actor(u, action):
				continue
			if u.position.distance_to(destination) <= reach and battle.map._segment_open(u.position, destination, u.movement_profile):
				actor = u
				break
		var prog := 0.0
		if actor != null:
			prog = float(action.get("parallel_progress", 0.0)) + delta
		action["parallel_progress"] = prog
		action.marker.set_progress(prog, action.duration)
		if prog < float(action.duration):
			continue
		action["done"] = true
		action["parallel_progress"] = 0.0
		_clear_manual_action_orders(action_id)
		if is_instance_valid(action.button):
			action.button.disabled = true
		if is_instance_valid(action.get("actor_button")):
			action.actor_button.disabled = true
		if is_instance_valid(action.marker):
			action.marker.hide()
		_refresh_marker_captions()
		if not bool(action.get("quiet_complete", false)):
			mark("action:%s:%s" % [stage_id, action_id], String(action.label))
		else:
			events["action:%s:%s" % [stage_id, action_id]] = true
			report.append(String(action.label))
		battle.level.on_mission_action(battle, action_id, actor)
		recheck_state()


func mark(event_id: String, text: String) -> bool:
	if events.has(event_id):
		return false
	events[event_id] = true
	report.append(text)
	battle.msg(text)
	_evaluate_story_event(event_id)
	recheck_state()
	return true

func has_event(event_id: String) -> bool:
	return events.has(event_id)

func finish_metrics(victory: bool) -> void:
	_clear_manual_action_orders()
	if _metrics_closed or stage_id == "": return
	# A terminal result cancels a pending task just like a phase transition.
	if active_action_id != "": _stage_interruptions += 1
	_close_stage_metrics("victory" if victory else "defeat")

func _close_stage_metrics(reason: String) -> void:
	if _metrics_closed or stage_id == "": return
	_metrics_closed = true
	# In-memory only. QA may export this; ordinary play never adds a save or telemetry upload.
	stage_metrics.append({"stage":stage_id,"game_seconds":elapsed,
		"wall_seconds":float(Time.get_ticks_msec()-_stage_started_ms)/1000.0,
		"accepted_task_commands":_stage_commands,"automatic_repaths":_stage_repaths,
		"task_interruptions":_stage_interruptions,"end_reason":reason})

class MissionMarker extends Node2D:
	const RING_RADIUS := 25.0
	const PENNANT_POINTS := [Vector2(0,-30), Vector2(16,-26), Vector2(0,-22)]
	const PENNANT_HIT_RECT := Rect2(-2,-32,20,12)
	const NUMBER_BADGE := Rect2(0,-20,24,17)
	const PROGRESS_STEPS := 32
	const FLAG_GOLD := Color(0.98,0.79,0.34)
	var label := ""
	var number := 1
	var show_caption := true
	var _progress_step := 0
	var _locator_tween: Tween
	var _locator_highlight := 0.0:
		set(value):
			_locator_highlight = value
			queue_redraw()
	func _ready() -> void:
		Localize.language_changed.connect(func(_locale): queue_redraw())
	func flash_locator() -> void:
		if _locator_tween != null and _locator_tween.is_valid():
			_locator_tween.kill()
		_locator_highlight = 1.0
		_locator_tween = create_tween()
		_locator_tween.tween_property(self, "_locator_highlight", 0.0, 1.1)
	func set_progress(seconds: float, duration: float) -> void:
		var step := ceili(clampf(seconds / duration, 0.0, 1.0) * PROGRESS_STEPS)
		if step != _progress_step:
			_progress_step = step
			queue_redraw()
	func _draw() -> void:
		draw_arc(Vector2.ZERO, RING_RADIUS, 0, TAU, 28, Color(0.98,0.79,0.34,0.86), 2.0)
		if _progress_step > 0:
			var start := -PI * 0.5
			var end := start + TAU * float(_progress_step) / PROGRESS_STEPS
			var points := maxi(3, _progress_step + 1)
			draw_arc(Vector2.ZERO, RING_RADIUS, start, end, points, Color(0.10,0.13,0.09,0.92), 7.0, true)
			draw_arc(Vector2.ZERO, RING_RADIUS, start, end, points, Color(0.80,1.0,0.76), 4.0, true)
		draw_set_transform_matrix(GameMap.ISO_INV)
		var ink := FLAG_GOLD.lerp(Color.WHITE, _locator_highlight)
		draw_line(Vector2(0,-8),Vector2(0,-30),ink,2.0)
		draw_colored_polygon(PackedVector2Array(PENNANT_POINTS),ink)
		draw_rect(NUMBER_BADGE, Color(0.12,0.10,0.075))
		draw_rect(NUMBER_BADGE, ink, false, 1.0 + _locator_highlight)
		var font := ThemeDB.fallback_font
		var baseline := NUMBER_BADGE.get_center().y + (font.get_ascent(14) - font.get_descent(14)) * 0.5
		draw_string(font, Vector2(NUMBER_BADGE.position.x, baseline), str(number), HORIZONTAL_ALIGNMENT_CENTER,
			NUMBER_BADGE.size.x, 14, Color(1.0,0.96,0.84))
		if show_caption:
			draw_string(ThemeDB.fallback_font,Vector2(-100,-40),Localize.text(label),HORIZONTAL_ALIGNMENT_CENTER,200,12,Color(1.0,0.90,0.66))
