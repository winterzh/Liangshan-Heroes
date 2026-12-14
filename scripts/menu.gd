extends Control
## 主菜单：分模块入口（剧情模式 / 驻守战 / 1v1 / 更多）。
## headless 测试或设了 LEVEL/SKIRMISH 等环境变量时直接进入战斗。

const SPEAKERS := {}
const OPENING_PREVIEW_DELAY_US := 120_000
const SCENERY_CALIBRATION_SLICE_US := 24_000
const BATTLE_LOADING_TIMEOUT_MSEC := 25_000
var _update_label: Label
var _update_overlay: Control
var _entry_overlay: ColorRect
var _campaign_orders: Dictionary = {}
var _entry_attempt := 0
var _entry_message: Label
var _entry_progress: ProgressBar
var _entry_back: Button
var _entry_prepared_battle: Node
var _entry_scan: RefCounted
var _entry_environment_requests: Array[String] = []
var _entry_opening_frame_requests: Dictionary[String, String] = {}
var _entry_opening_portrait_requests: Array[String] = []
var _entry_previous_max_fps := -1
var _waiting_autostart := false
var _campaign_reentry_level_id := ""
var _campaign_reentry_show_briefing := false


func prepare_campaign_reentry(level_id: String, show_briefing := false, retry_choice := "") -> void:
	if not retry_choice.is_empty():
		_campaign_orders = {"level":level_id, "choice":retry_choice, "owner":Campaign.cloud_owner, "remember":false}
	_campaign_reentry_level_id = level_id
	_campaign_reentry_show_briefing = show_briefing


func _ready() -> void:
	theme = UITheme.shared()
	Engine.time_scale = 1.0   # 回到主菜单复位全局节奏（战斗内放慢到 0.6）
	if not _campaign_reentry_level_id.is_empty():
		if _campaign_reentry_show_briefing:
			var level_id := _campaign_reentry_level_id
			var target_idx := Campaign.index_for_id(level_id)
			_campaign_reentry_show_briefing = false
			_show_campaign_reentry_picker([level_id])
			if target_idx >= 0:
				_open_campaign_briefing(target_idx)
			return
		# Enter through the existing loader without drawing the main menu in between.
		launch_campaign_chapter(_campaign_reentry_level_id)
		if _entry_overlay == null:
			_show_campaign_reentry_picker()
		return
	Music.set_mood("calm")    # 主菜单/选关时放经营曲
	if OS.get_environment("SMOKE_TEST") == "1" or OS.get_environment("SCREENSHOT_DIR") != "" \
			or OS.get_environment("LEVEL") != "" or OS.get_environment("SKIRMISH") == "1" \
			or OS.get_environment("SKIRMISH_AI") == "1" or Campaign.scenario:
		_waiting_autostart = true
		_launch()
		return
	_build()
	var presence := get_node_or_null("/root/SteamPresence")
	if presence != null:
		presence.set_presence({"mode": "menu"})
	if bool(Campaign.get_meta(&"open_story_map_on_menu", false)):
		Campaign.remove_meta(&"open_story_map_on_menu")
		call_deferred("_show_story")
	if OS.get_name() == "Windows" and not OS.has_feature("editor") \
			and DisplayServer.get_name() != "headless" and not AndroidUpdater.enabled:
		_prewarm_battle_identity.call_deferred()


func _prewarm_battle_identity() -> void:
	await RenderingServer.frame_post_draw
	var flow := get_node_or_null("/root/ContinueFlow")
	if _entry_overlay != null or _entry_scan != null or AppLifecycle.quit_started():
		return
	# Overlap the two shared Huangnigang surfaces with the startup identity scan.
	Art.prefetch_menu_surfaces(["level1"])
	if flow != null and flow.busy():
		return
	if flow != null and flow.has_prepared_entry_identity():
		return # A new battle can revalidate the already mounted Windows executable.
	_begin_battle_scan(true)


## 主菜单按安卓「返回键」=退出游戏（quit_on_go_back 已关，需自己处理；否则按返回毫无反应）
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		AppLifecycle.request_quit("menu_back")


func launch_campaign_chapter(level_id: String) -> void:
	var idx := Campaign.index_for_id(level_id)
	if idx < 0:
		return
	Campaign.current = idx
	Campaign.arena = false
	Campaign.skirmish = false
	Campaign.skirmish_ai = false
	Campaign.custom_defense = false
	Campaign.scenario = false
	Campaign.ai_friendly = false
	_launch(level_id)


func _launch(campaign_level_id := "") -> void:
	if not get_node("/root/ContinueFlow").can_launch():
		if _waiting_autostart: get_tree().process_frame.connect(_retry_autostart, CONNECT_ONE_SHOT)
		return
	var direct_start := _waiting_autostart
	_waiting_autostart = false
	var flow := get_node_or_null("/root/ContinueFlow")
	if _entry_overlay != null or AppLifecycle.quit_started() or (flow != null and flow.busy()):
		return
	if direct_start or DisplayServer.get_name() == "headless" or AndroidUpdater.enabled:
		_launch_immediately()
		return
	_show_battle_loading(campaign_level_id)
	_entry_attempt += 1
	var attempt := _entry_attempt
	if _entry_back != null:
		var load_timeout := BATTLE_LOADING_TIMEOUT_MSEC if OS.has_feature("standalone") else 90_000
		_watch_battle_loading.call_deferred(attempt, Time.get_ticks_msec() + load_timeout)
	if OS.get_name() == "Windows" and (not campaign_level_id.is_empty() or Campaign.skirmish \
			or Campaign.custom_defense or Campaign.skirmish_ai):
		# Resource workers can begin decoding as soon as requests are submitted.
		# Draw the loading overlay before the first batch competes for time.
		await RenderingServer.frame_post_draw
		if not _battle_launch_active(attempt):
			return
		_request_battle_environment(campaign_level_id)
		if campaign_level_id in ["level1", "level2", "level3", "level4", "level5", "level6", "level7", "level8"]:
			_entry_opening_frame_requests = Art.request_campaign_opening_frames(campaign_level_id)
			if campaign_level_id == "level1":
				_entry_opening_portrait_requests = Art.request_huangnigang_opening_portraits()
			elif campaign_level_id == "level5":
				Art.prefetch_gao_opening_art()
	# Continue on the main thread. The worker returns only verified file data.
	_finish_battle_launch.call_deferred(campaign_level_id, attempt)


func _launch_immediately() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


func _show_battle_loading(campaign_level_id: String) -> void:
	# Cap rendering so the loading view does not compete with file verification.
	# On Windows, leave room for frame-pacing jitter around the 60 Hz budget.
	var loading_max_fps := 72 if OS.get_name() == "Windows" else 60
	_entry_previous_max_fps = Engine.max_fps
	if Engine.max_fps == 0 or Engine.max_fps > loading_max_fps:
		Engine.max_fps = loading_max_fps
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	_entry_overlay = ColorRect.new()
	_entry_overlay.name = "BattleLoading"
	_entry_overlay.color = Color(UITheme.INK, 0.97)
	_entry_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_entry_overlay)
	if OS.get_name() == "Windows":
		_watch_picker_focus(_entry_overlay, focused)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_entry_overlay.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	var label := Label.new()
	var destination := _battle_loading_destination(campaign_level_id)
	if destination.is_empty():
		Localize.bind_text(label, "正在读取战斗，请稍候…")
	else:
		Localize.bind_format(label, "正在准备战斗 · %s", destination)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	column.add_child(label)
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(360, 12)
	progress.show_percentage = false
	progress.indeterminate = true
	column.add_child(progress)
	if OS.get_name() == "Windows":
		_entry_overlay.mouse_force_pass_scroll_events = false
		_entry_message = label
		_entry_progress = progress
		_entry_back = Button.new()
		_entry_back.name = "CancelBattleLoading"
		Localize.bind_text(_entry_back, "取消")
		_entry_back.pressed.connect(_close_battle_loading)
		column.add_child(_entry_back)
		_entry_back.grab_focus()


func _battle_loading_destination(campaign_level_id: String) -> String:
	if Campaign.scenario:
		return "自定义关卡"
	if Campaign.custom_defense:
		return "自定义据守"
	if Campaign.arena:
		return "竞技场"
	if Campaign.skirmish_ai:
		return "1v1 对战"
	if Campaign.skirmish:
		return "驻守战"
	var index := Campaign.index_for_id(campaign_level_id)
	return String(Campaign.LEVELS[index]["title"]) if index >= 0 else ""


func _input(event: InputEvent) -> void:
	if _entry_overlay == null:
		return
	if _entry_back != null:
		if event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			_close_battle_loading()
		# The modal receives mouse and keyboard input while the picker is disabled.
		return
	get_viewport().set_input_as_handled()


func _battle_launch_active(attempt: int) -> bool:
	return _entry_attempt == attempt and _entry_overlay != null and is_inside_tree() and not AppLifecycle.quit_started()


func _watch_battle_loading(attempt: int, deadline_msec: int) -> void:
	# A loading frame can be delayed or never drawn. Measure elapsed wall time
	# independently of scaled and clamped engine frame deltas.
	while _battle_launch_active(attempt):
		if Time.get_ticks_msec() >= deadline_msec:
			_show_battle_loading_failure(attempt)
			return
		await get_tree().process_frame


func _stop_battle_preparation() -> void:
	_campaign_orders = {}
	_entry_attempt += 1
	if is_instance_valid(_entry_prepared_battle):
		_entry_prepared_battle.free()
	_entry_prepared_battle = null
	_cancel_battle_scan()
	var pending := _entry_environment_requests.duplicate()
	pending.append_array(_entry_opening_frame_requests.keys())
	pending.append_array(_entry_opening_portrait_requests)
	Art.discard_battle_opening_requests(pending)
	_entry_environment_requests.clear()
	_entry_opening_frame_requests.clear()
	_entry_opening_portrait_requests.clear()


func _close_battle_loading() -> void:
	_stop_battle_preparation()
	_entry_overlay.hide()
	_entry_overlay.queue_free()
	_entry_overlay = null
	_entry_back = null
	_entry_message = null
	_entry_progress = null
	_restore_battle_loading_frame_limit()
	if not _campaign_reentry_level_id.is_empty():
		_show_campaign_reentry_picker()


func _show_campaign_reentry_picker(prefetch_ids: Array = []) -> void:
	var chapter := Campaign.index_for_id(_campaign_reentry_level_id)
	_campaign_reentry_level_id = ""
	_campaign_reentry_show_briefing = false
	Music.set_mood("calm")
	_build()
	var presence := get_node_or_null("/root/SteamPresence")
	if presence != null:
		presence.set_presence({"mode": "menu"})
	_show_story(chapter, prefetch_ids)


func _show_battle_loading_failure(attempt: int) -> void:
	if not _battle_launch_active(attempt):
		return
	_stop_battle_preparation()
	_entry_progress.hide()
	Localize.bind_text(_entry_message, "战斗未能载入，请返回重试。")
	Localize.bind_text(_entry_back, "返回选关")
	_restore_battle_loading_frame_limit()


func _begin_battle_scan(prewarm := false) -> void:
	var provider: Script = load("res://scripts/run_content_identity.gd")
	if provider == null:
		return
	_entry_scan = provider.new()
	if _entry_scan.begin_runtime_identity_scan(prewarm) != OK:
		_entry_scan = null


func _request_battle_environment(campaign_level_id: String) -> void:
	var surface_level := "level5" if Campaign.skirmish or Campaign.custom_defense else campaign_level_id
	if surface_level.is_empty():
		return
	var baseline := "LIANGSHAN_VISUAL_BASELINE" if surface_level == "level5" else "CAMPAIGN_ENV_BASELINE"
	if OS.get_environment(baseline) == "1":
		return
	var paths := CampaignEnvironmentArt.surface_texture_paths(surface_level)
	if Campaign.index_for_id(surface_level) >= 0:
		var environment := load("res://scripts/campaign_environment.gd")
		paths.append_array(environment.opening_scenery_texture_paths(surface_level))
	if surface_level == "level1":
		paths.append_array(CampaignEnvironmentArt.huangnigang_opening_object_texture_paths())
	for path in paths:
		if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			_entry_environment_requests.append(path)


func _finish_battle_launch(campaign_level_id: String, attempt: int) -> void:
	if not _battle_launch_active(attempt):
		return
	var identity: Dictionary = {}
	if _entry_scan == null:
		var flow := get_node("/root/ContinueFlow")
		identity = flow.take_startup_entry_identity()
		if identity.is_empty() and OS.get_name() == "Windows":
			identity = flow.revalidate_startup_identity()
	if _entry_scan == null and identity.is_empty():
		_begin_battle_scan()
	if _entry_scan != null:
		while _entry_scan.runtime_identity_scan_pending():
			await get_tree().process_frame
			if not _battle_launch_active(attempt): return
		identity = _entry_scan.finish_runtime_identity_scan()
		_entry_scan = null
		if identity.get("code") == "PREWARM_EXECUTABLE_CHANGED" and not AppLifecycle.quit_started():
			_finish_battle_launch.call_deferred(campaign_level_id, attempt)
			return
	var environment_textures: Array[Texture2D] = []
	var calibrate_liangshan := campaign_level_id == "level5" or Campaign.skirmish or Campaign.custom_defense
	var calibration_frame := Engine.get_process_frames()
	var calibration_us := 0
	for path in _entry_environment_requests.duplicate():
		var texture := (await _wait_for_battle_resource(path, attempt)) as Texture2D
		if not _battle_launch_active(attempt):
			return
		_entry_environment_requests.erase(path)
		if texture == null:
			continue
		environment_textures.append(texture)
		if not calibrate_liangshan:
			continue
		if Engine.get_process_frames() != calibration_frame:
			calibration_frame = Engine.get_process_frames()
			calibration_us = 0
		# A quick sortie can miss the picker's preview. Keep using the verified
		# pixel cache and draw the loading view between batches of cold textures.
		var started := Time.get_ticks_usec()
		if CampaignEnvironmentArt.prepare_png_calibration(texture):
			calibration_us += Time.get_ticks_usec() - started
			if calibration_us >= SCENERY_CALIBRATION_SLICE_US:
				await RenderingServer.frame_post_draw
				if not _battle_launch_active(attempt):
					return
				calibration_frame = Engine.get_process_frames()
				calibration_us = 0
	var entry_actions: Array[Resource] = []
	for path in _entry_opening_frame_requests.keys():
		var frames := await _wait_for_battle_resource(path, attempt)
		if not _battle_launch_active(attempt):
			return
		if _entry_opening_frame_requests[path] == "entry_action":
			if frames != null: entry_actions.append(frames)
		else:
			Art.cache_prepared_opening_frames(_entry_opening_frame_requests[path], frames)
		_entry_opening_frame_requests.erase(path)
	for path in _entry_opening_portrait_requests.duplicate():
		var texture := (await _wait_for_battle_resource(path, attempt)) as Texture2D
		if not _battle_launch_active(attempt):
			return
		_entry_opening_portrait_requests.erase(path)
		Art.cache_prepared_opening_texture(path, texture)
	if OS.get_name() == "Windows" and DisplayServer.get_name() != "headless" and campaign_level_id == "level1":
		var huangnigang := load("res://scripts/levels/level1_huangnigang_short.gd")
		if not await huangnigang.prepare_entry_transport_phrases(_battle_launch_active.bind(attempt)):
			return
	# These maps are ready to prepare while the last loading frame is still visible.
	var prepared_level_id := ""
	if OS.get_name() == "Windows":
		if Campaign.custom_defense:
			prepared_level_id = "custom_defense"
		elif Campaign.skirmish:
			prepared_level_id = "skirmish"
		elif Campaign.skirmish_ai:
			prepared_level_id = "skirmish_ai"
		elif Campaign.index_for_id(campaign_level_id) >= 0:
			prepared_level_id = campaign_level_id
	if prepared_level_id.is_empty():
		await RenderingServer.frame_post_draw
	if not _battle_launch_active(attempt):
		return
	_install_battle.call_deferred(identity, environment_textures, prepared_level_id, attempt, entry_actions)


func _wait_for_battle_resource(path: String, attempt: int) -> Resource:
	var status := ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not _battle_launch_active(attempt):
			return null
		status = ResourceLoader.load_threaded_get_status(path)
	return ResourceLoader.load_threaded_get(path) if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else null


func _install_battle(identity: Dictionary, environment_textures: Array[Texture2D],
		prepared_level_id: String, attempt: int, entry_actions: Array[Resource]) -> void:
	if not _battle_launch_active(attempt):
		return
	var changed_installation := String(identity.get("code", "")).begins_with("SPLIT_PACK_")
	if not changed_installation:
		var scene: PackedScene = load("res://scenes/main.tscn")
		if scene != null:
			var battle := scene.instantiate()
			battle.prepare_new_gameplay_identity(identity)
			Art.retain_entry_actions(battle, entry_actions)
			if not _campaign_orders.is_empty():
				battle.set_meta(&"campaign_orders", _campaign_orders.duplicate())
			if not environment_textures.is_empty():
				# Keep Godot's cached textures alive through the battle's _ready.
				battle.ready.connect(func(): environment_textures.clear(), CONNECT_ONE_SHOT)
			if not prepared_level_id.is_empty():
				# Finish the loading frame with the prepared world still detached.
				battle.prepare_entry_map(prepared_level_id)
				_entry_prepared_battle = battle
				await RenderingServer.frame_post_draw
				if not _battle_launch_active(attempt):
					return
				_entry_prepared_battle = null
			if get_tree().change_scene_to_node(battle) == OK:
				return
			battle.free()
	if changed_installation:
		_close_battle_loading()
		get_node("/root/ContinueFlow").report_installation_failure(identity)
	elif _entry_back != null:
		_show_battle_loading_failure(attempt)
	else:
		_close_battle_loading()
		push_error("Could not enter battle")


func _restore_battle_loading_frame_limit() -> void:
	if _entry_previous_max_fps >= 0:
		Engine.max_fps = _entry_previous_max_fps
		_entry_previous_max_fps = -1


func _cancel_battle_scan() -> void:
	if _entry_scan != null:
		_entry_scan.cancel_runtime_identity_scan()
		_entry_scan = null


func take_battle_prewarm() -> RefCounted:
	if _entry_overlay != null:
		return null
	var scan := _entry_scan
	_entry_scan = null
	return scan


func _exit_tree() -> void:
	_stop_battle_preparation()
	_restore_battle_loading_frame_limit()


# ======================================================================
# 主菜单：背景 + 标题 + 四个大模块入口
# ======================================================================
func _build() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.texture = load("res://assets/ui/boot_splash.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.035, 0.028, 0.022, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# 标题/副标题/模块列的竖向档位重排：原来 标题46+字号52 压到 副标题112，
	# 模块列居中后又顶进副标题区——「主菜单显示错位」。现在三段各留净空、互不侵入。
	var title := Label.new()
	title.text = "水浒英雄传"
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 24.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	add_child(title)

	var sub := Label.new()
	sub.text = "替天行道 · 八方共域，异姓一家"
	sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 98.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	add_child(sub)

	# 全屏切换（右上角，亦可 F11 / Alt+Enter）
	var fs := Button.new()
	fs.text = "⛶ 全屏"
	fs.tooltip_text = "切换全屏 / 窗口（F11 或 Alt+Enter）"
	fs.focus_mode = Control.FOCUS_NONE
	fs.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fs.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fs.offset_left = -170.0
	fs.offset_right = -16.0
	fs.offset_top = 14.0
	fs.offset_bottom = 46.0
	fs.add_theme_font_size_override("font_size", 16)
	fs.pressed.connect(func() -> void:
		Screen.toggle_fullscreen()
		fs.text = "⛶ 窗口" if Screen.is_fullscreen() else "⛶ 全屏")
	add_child(fs)

	# 大模块入口（竖排，居中在「副标题以下 ~ 版本号以上」的带内，绝不再顶进标题区）
	var module_scroll := ScrollContainer.new()
	module_scroll.name = "ModuleScroll"
	module_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	module_scroll.offset_top = 128.0
	module_scroll.offset_bottom = -64.0
	module_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	module_scroll.follow_focus = OS.get_name() == "Windows"
	add_child(module_scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	module_scroll.add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	center.add_child(col)
	var pc := OS.get_name() == "Windows"
	var campaign_title := "📜  开始战役" if pc else "📜  剧情模式"
	var campaign_entry := _mk_module(campaign_title, "八幕全开放 · 自由通关，依原著完成可收录演义印", UITheme.PAPER_DARK, _show_story)
	campaign_entry.name = "CampaignMenuEntry"
	col.add_child(campaign_entry)
	var flow := get_node_or_null("/root/ContinueFlow")
	if flow != null:
		flow.add_continue_entry(col, self)
	col.add_child(_mk_module("🛡  驻守战", "波次防守 · 20 / 30 / 60 关，亦可加载自定义配置", UITheme.COMPLETE, _show_defense, not pc))
	col.add_child(_mk_module("⚔  1v1 对战", "同规则经济 · 真实生产与升代，两种胜利条件、三档 AI", UITheme.COPPER_LIGHT, _show_1v1))
	col.add_child(_mk_module("🏟  竞技场", "百八好汉技能试演场 · 自由点将放技能、一键刷敌", UITheme.VERMILION, func() -> void:
		Campaign.arena = true
		Campaign.skirmish = false
		Campaign.skirmish_ai = false
		Campaign.custom_defense = false
		Campaign.scenario = false
		_launch()))
	col.add_child(_mk_module("📖  英雄图鉴", "108 将 · 立绘 / 技能 / 生平", UITheme.WARNING, func() -> void: get_tree().change_scene_to_file.call_deferred("res://scenes/codex.tscn")))
	col.add_child(_mk_module("🛠  更多", "关卡编辑器 · 设置", UITheme.COPPER, _show_more))

	# 当前生效内容版本：右下角常驻、保持足够对比度，方便玩家报错时直接查看。
	# 安装过热更新时显示 1.6.4 这类内容版本，而不是仍然显示完整包的 1.6。
	var ver_panel := PanelContainer.new()
	ver_panel.name = "VersionBadge"
	ver_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ver_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver_panel.offset_left = -410.0
	ver_panel.offset_top = -54.0
	ver_panel.offset_right = -16.0
	ver_panel.offset_bottom = -12.0
	var ver_bg := StyleBoxFlat.new()
	ver_bg.bg_color = Color(UITheme.INK_SOFT, 0.92)
	ver_bg.border_color = Color(UITheme.COPPER, 0.80)
	ver_bg.set_border_width_all(1)
	ver_bg.set_corner_radius_all(3)
	ver_bg.content_margin_left = 14.0
	ver_bg.content_margin_right = 14.0
	ver_bg.content_margin_top = 6.0
	ver_bg.content_margin_bottom = 6.0
	ver_panel.add_theme_stylebox_override("panel", ver_bg)
	add_child(ver_panel)

	var ver := Label.new()
	var content_version := Campaign.VERSION
	if AndroidUpdater.enabled:
		content_version = String(AndroidUpdater.active_content_version)
		if content_version == "":
			content_version = Campaign.VERSION
	Localize.bind_format(ver, "战役重做 · 八幕战役（v%s）", content_version)
	Localize.bind_format(ver, "完整安装包 v%s · 当前内容 v%s", [Campaign.VERSION, content_version], &"tooltip_text")
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 14)
	ver.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	ver_panel.add_child(ver)

	if AndroidUpdater.enabled:
		_update_label = Label.new()
		_update_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_update_label.offset_left = 16.0
		_update_label.offset_top = -36.0
		_update_label.offset_right = 620.0
		_update_label.offset_bottom = -12.0
		_update_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_update_label.add_theme_font_size_override("font_size", 15)
		add_child(_update_label)
		_setup_content_update_ui()

	var language := Localize.create_selector()
	language.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	language.position = Vector2(16, 14)
	add_child(language)
	if pc:
		_focus_initial_module(campaign_entry.get_child(0), col.get_node_or_null("ContinueBattle"))


func _focus_initial_module(campaign: Button, resume: Button) -> void:
	if ContinueFlow.busy():
		focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		while ContinueFlow.busy():
			await ContinueFlow.operation_finished
		focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	# Let the slot reader validate and sort Continue before selecting the first action.
	while is_instance_valid(resume) and not resume.has_meta(&"continue_slot_context"):
		await get_tree().process_frame
	if get_viewport().gui_get_focus_owner() != null or ContinueFlow.busy():
		return
	var initial := campaign
	if is_instance_valid(resume) and not resume.is_queued_for_deletion() and resume.get_index() == 0:
		initial = resume
	if initial.get_focus_mode_with_override() != Control.FOCUS_NONE:
		initial.grab_focus()


## 主菜单大模块：整块为一个带图标(emoji)的大按钮 + 下方小字副标题。
func _mk_module(title_text: String, subtitle: String, accent: Color, cb: Callable, recommended := false) -> Control:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)

	var btn := Button.new()
	Localize.bind_render(btn, func() -> String: return Localize.text(title_text) + ("       " + Localize.text("★ 推荐") if recommended else ""))
	btn.custom_minimum_size = Vector2(650, 52)
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override("font_size", 28)
	btn.add_theme_color_override("font_color", accent)
	btn.focus_mode = Control.FOCUS_ALL if OS.get_name() == "Windows" else Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.INK_SOFT, 0.95)
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(UITheme.WOOD, 0.97)
	btn.add_theme_stylebox_override("hover", sbh)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(UITheme.WOOD_LIGHT, 0.98)
	btn.add_theme_stylebox_override("pressed", sbp)
	btn.pressed.connect(cb)
	vb.add_child(btn)

	var s := Label.new()
	s.text = subtitle
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(650, 0)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 14)
	s.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	vb.add_child(s)

	return vb


# ======================================================================
# 覆盖层工具：建一个半透明居中弹层，返回 [overlay, 内容VBox]
# ======================================================================

## 二级菜单弹层：Esc 一键返回（关闭自毁）
class MenuOverlay extends ColorRect:
	func _unhandled_key_input(event: InputEvent) -> void:
		if focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
			return
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			queue_free()


func _mk_overlay(title_text: String, format_args: Variant = null, content_width := 760.0) -> Array:
	var overlay := MenuOverlay.new()
	overlay.color = UITheme.INK
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var scroll := ScrollContainer.new()
	scroll.name = "OverlayScroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 24; scroll.offset_right = -24
	scroll.offset_top = 76; scroll.offset_bottom = -24
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = content_width
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := Label.new()
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if format_args == null:
		title.text = title_text
	else:
		Localize.bind_format(title, title_text, format_args)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	# 常驻左上角「返回」：内容再高也永远看得见（底部那颗返回可能被挤出屏外）；Esc 同效
	var backfix := Button.new()
	backfix.text = "←  返回 (Esc)"
	backfix.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	backfix.offset_left = 20.0
	backfix.offset_top = 16.0
	backfix.custom_minimum_size = Vector2(160.0, 42.0)

	backfix.focus_mode = Control.FOCUS_NONE
	backfix.add_theme_font_size_override("font_size", 18)
	backfix.pressed.connect(overlay.queue_free)
	overlay.add_child(backfix)
	return [overlay, box]


func _focus_mode_picker(overlay: ColorRect, initial: Control) -> void:
	if OS.get_name() != "Windows":
		return
	var scroll := overlay.get_node("OverlayScroll") as ScrollContainer
	scroll.follow_focus = true
	_watch_picker_focus(overlay, get_viewport().gui_get_focus_owner())
	if initial != null and overlay.is_ancestor_of(initial):
		initial.grab_focus()
		await get_tree().process_frame
		if is_instance_valid(initial) and initial.has_focus() and is_instance_valid(scroll):
			scroll.ensure_control_visible(initial)


func _watch_picker_focus(overlay: Control, previous: Control) -> void:
	overlay.set_meta(&"picker_focus_scope", true)
	overlay.tree_exited.connect(_restore_picker_focus.bind(weakref(previous) if previous != null else null))
	_update_picker_focus_scope()


func _update_picker_focus_scope() -> void:
	var active: Control
	for child in get_children():
		if not child.is_queued_for_deletion() and child.is_inside_tree() and child.has_meta(&"picker_focus_scope"):
			active = child as Control
	# Mouse input already stops at the overlay. Keep Tab and arrow focus there too.
	for child in get_children():
		if child is Control and not child.is_queued_for_deletion():
			child.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if active != null and child != active \
				else Control.FOCUS_BEHAVIOR_INHERITED


func _restore_picker_focus(previous: WeakRef) -> void:
	if not is_inside_tree() or is_queued_for_deletion() or AppLifecycle.quit_started():
		return
	_update_picker_focus_scope()
	if previous == null or get_viewport().gui_get_focus_owner() != null:
		return
	var control := previous.get_ref() as Control
	if control != null and control.is_inside_tree() and control.is_visible_in_tree() \
			and control.get_focus_mode_with_override() != Control.FOCUS_NONE:
		control.grab_focus()


func _add_back(box: VBoxContainer, overlay: ColorRect) -> Button:
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	box.add_child(sp)
	var back := Button.new()
	back.text = "←  返回"
	back.custom_minimum_size = Vector2(220, 44)
	back.add_theme_font_size_override("font_size", 19)
	back.pressed.connect(overlay.queue_free)
	box.add_child(back)
	return back


## 大号入口按钮（弹层内的选项）。
func _mk_big_btn(text: String, col: Color, format_args: Variant = null) -> Button:
	var b := Button.new()
	if format_args == null:
		b.text = text
	else:
		Localize.bind_format(b, text, format_args)
	b.custom_minimum_size = Vector2(440, 56)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", col)
	return b


# ======================================================================
# 模块一：剧情模式（八幕战役卡片）
# ======================================================================
func _prefetch_picker_surfaces(overlay: Control, level_ids: Array, scenery_level_id := "") -> void:
	if OS.get_name() != "Windows" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(overlay) or overlay.is_queued_for_deletion():
		return
	if not overlay.is_visible_in_tree() or _entry_overlay != null or AppLifecycle.quit_started():
		return
	Art.prefetch_menu_surfaces(level_ids)
	if scenery_level_id.is_empty():
		return
	var baseline := "LIANGSHAN_VISUAL_BASELINE" if scenery_level_id == "level5" else "CAMPAIGN_ENV_BASELINE"
	if OS.get_environment(baseline) == "1":
		return
	var active := _scenery_preview_active(overlay)
	var preview_after := Time.get_ticks_usec() + OPENING_PREVIEW_DELAY_US
	while Time.get_ticks_usec() < preview_after:
		await RenderingServer.frame_post_draw
		if AppLifecycle.quit_started() or not active.call():
			return
	Art.prefetch_scenery_preview(scenery_level_id, active)


func _scenery_preview_active(control: Control, require_attention := false) -> Callable:
	var menu_ref: WeakRef = weakref(self)
	var control_ref: WeakRef = weakref(control)
	return func() -> bool:
		var menu: Control = menu_ref.get_ref()
		var target: Control = control_ref.get_ref()
		if menu == null or not menu.is_inside_tree() or menu.get("_entry_overlay") != null:
			return false
		if target == null or target.is_queued_for_deletion() or not target.is_visible_in_tree():
			return false
		if require_attention:
			var button := target as Button
			return button != null and (button.is_hovered() or button.has_focus())
		return true


func _prefetch_campaign_card(button: Button, level_id: String) -> void:
	# A quick click can use the normal loading sequence without competing
	# with speculative animation and portrait requests.
	var preview_after := Time.get_ticks_usec() + OPENING_PREVIEW_DELAY_US
	while true:
		await RenderingServer.frame_post_draw
		if _entry_overlay != null or AppLifecycle.quit_started() or not is_instance_valid(button):
			return
		if not button.is_visible_in_tree() or not (button.is_hovered() or button.has_focus()):
			return
		if button.has_meta(&"opening_preview"):
			return
		if Time.get_ticks_usec() >= preview_after:
			break
	if level_id == "level1":
		var preview: Array[Resource] = []
		button.set_meta(&"opening_preview", preview)
		Art.prefetch_huangnigang_preview(preview)
		return
	if OS.get_environment("LIANGSHAN_VISUAL_BASELINE") == "1":
		return
	button.set_meta(&"opening_preview", true)
	var active := _scenery_preview_active(button, true)
	var completed := await Art.prefetch_scenery_preview("level5", active)
	if not completed and is_instance_valid(button):
		button.remove_meta(&"opening_preview")


func _recommended_story_index() -> int:
	var order: Array = Campaign.story_indices()
	for idx in order:
		if Campaign.is_unlocked(idx) and Campaign.implemented(idx):
			var rec: Dictionary = Campaign.level_record(String(Campaign.LEVELS[idx]["id"]))
			if not bool(rec.get("cleared", false)):
				return idx
	for idx in order:
		if Campaign.is_unlocked(idx) and Campaign.implemented(idx):
			var rec: Dictionary = Campaign.level_record(String(Campaign.LEVELS[idx]["id"]))
			if not bool(rec.get("story_complete", false)):
				return idx
	return order[0] if not order.is_empty() else 0


func _open_campaign_briefing(i: int) -> void:
	if i < 0 or i >= Campaign.LEVELS.size():
		return
	Campaign.current = i
	Campaign.arena = false
	Campaign.skirmish = false
	Campaign.skirmish_ai = false
	Campaign.custom_defense = false
	Campaign.scenario = false
	Campaign.ai_friendly = false
	var flow := get_node_or_null("/root/ContinueFlow")
	if _entry_overlay != null or AppLifecycle.quit_started() or (flow != null and flow.busy()):
		return
	var prev_briefing := get_node_or_null("CampaignBriefing")
	if prev_briefing != null and is_instance_valid(prev_briefing):
		prev_briefing.queue_free()
	var briefing = load("res://scripts/campaign_briefing.gd").new()
	briefing.setup(i)
	var prev_focus := get_viewport().gui_get_focus_owner()
	var map_view := get_node_or_null("CampaignMapView") as Control
	if map_view != null and is_instance_valid(map_view) and map_view.has_method("selected_focus_control"):
		if prev_focus == null or not map_view.is_ancestor_of(prev_focus):
			prev_focus = map_view.selected_focus_control()
	add_child(briefing)
	if OS.get_name() == "Windows":
		_watch_picker_focus(briefing, prev_focus)
		if Campaign.LEVELS[i].id == "level7":
			_prefetch_picker_surfaces(briefing, ["level7"], "level7")
	briefing.launch_requested.connect(func(level_id: String) -> void:
		if OS.get_name() == "Windows":
			_update_picker_focus_scope()
			var current_map := get_node_or_null("CampaignMapView") as Control
			if current_map != null and is_instance_valid(current_map) and current_map.has_method("selected_focus_control"):
				var fallback_focus: Control = current_map.selected_focus_control()
				if fallback_focus != null and is_instance_valid(fallback_focus) and fallback_focus.is_visible_in_tree():
					fallback_focus.grab_focus()
		_campaign_orders = briefing.sortie_order()
		_launch(level_id)
		if _entry_overlay == null:
			_campaign_orders = {}
		Campaign.save_sortie_preferences(_entry_overlay != null))


func _show_story(selected_index := -1, prefetch_ids: Array = []) -> void:
	var prev_map := get_node_or_null("CampaignMapView")
	if prev_map != null and is_instance_valid(prev_map):
		prev_map.queue_free()
	var map_view = load("res://scripts/campaign_map_view.gd").new()
	map_view.setup(self, _recommended_story_index(), selected_index)
	var prev_focus := get_viewport().gui_get_focus_owner()
	add_child(map_view)
	if OS.get_name() == "Windows":
		_watch_picker_focus(map_view, prev_focus)
	map_view.chapter_selected.connect(_open_campaign_briefing)
	map_view.card_grid_requested.connect(_show_story_cards.bind(map_view))
	_prefetch_picker_surfaces(map_view, Campaign.STORY_ORDER if prefetch_ids.is_empty() else prefetch_ids)


func _show_story_cards(selected_slot: int, map_view: Control) -> void:
	var ov := _mk_overlay("剧情模式 · 八幕战役", null, 1080.0)
	var overlay: ColorRect = ov[0]
	var box: VBoxContainer = ov[1]
	var flow := get_node_or_null("/root/ContinueFlow")
	if flow != null:
		flow.add_campaign_continue_entry(box, self)
	var rec_idx := _recommended_story_index()
	var top_actions := HBoxContainer.new()
	top_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	top_actions.add_theme_constant_override("separation", 14)
	box.add_child(top_actions)
	if rec_idx >= 0 and rec_idx < Campaign.LEVELS.size():
		var rec_info: Dictionary = Campaign.LEVELS[rec_idx]
		var rec_btn := Button.new()
		rec_btn.name = "RecommendedChapterBtn"
		rec_btn.custom_minimum_size = Vector2(420, 40)
		rec_btn.add_theme_font_size_override("font_size", 17)
		rec_btn.add_theme_color_override("font_color", UITheme.COMPLETE)
		Localize.bind_format(rec_btn, "▶ 推荐下一幕 · 第 %d 幕 %s", [Campaign.story_number(rec_idx), rec_info["title"]])
		rec_btn.pressed.connect(func() -> void:
			map_view._select_slot(Campaign.STORY_ORDER.find(String(rec_info["id"])))
			_open_campaign_briefing(rec_idx))
		top_actions.add_child(rec_btn)
	var to_map := Button.new()
	to_map.name = "OpenStoryMapBtn"
	to_map.custom_minimum_size = Vector2(200, 40)
	to_map.add_theme_font_size_override("font_size", 16)
	Localize.bind_text(to_map, "🗺 切换战役舆图")
	to_map.pressed.connect(overlay.queue_free)
	top_actions.add_child(to_map)

	var rule := Label.new()
	rule.text = "完成核心目标即可通关；依原著完成可选目标，可收录「演义印」"
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.custom_minimum_size = Vector2(1080, 0)
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule.add_theme_font_size_override("font_size", 16)
	rule.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	box.add_child(rule)
	var adaptation := Label.new()
	adaptation.text = "剧情根据原著改编；关卡顺序、对白及技能为游戏设计。"
	adaptation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	adaptation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	adaptation.add_theme_font_size_override("font_size", 14)
	adaptation.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	box.add_child(adaptation)

	var grid := VBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 12)
	var mission_scroll := ScrollContainer.new()
	mission_scroll.name = "CampaignCardsScroll"
	mission_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mission_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mission_scroll.custom_minimum_size = Vector2(1080, 0)
	box.add_child(mission_scroll)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_scroll.add_child(grid)

	var per_row := 4
	var n := Campaign.LEVELS.size()
	var selected_card: Button
	var i := 0
	while i < n:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		grid.add_child(row)
		for _k in range(per_row):
			if i >= n:
				break
			var card := _make_card(Campaign.story_indices()[i], rec_idx)
			row.add_child(card)
			var action := card.find_child("ChapterAction", true, false) as Button
			action.focus_entered.connect(map_view._select_slot.bind(i))
			if i == selected_slot:
				selected_card = action
			i += 1

	_add_back(box, overlay)
	_focus_mode_picker(overlay, selected_card)
	map_view.hide()
	overlay.tree_exiting.connect(map_view.show)
	_prefetch_picker_surfaces(overlay, Campaign.STORY_ORDER)


# ======================================================================
# 模块二：驻守战（20 / 30 / 60 关 + 自定义）
# ======================================================================
func _show_defense() -> void:
	var ov := _mk_overlay("驻守战 · 据守梁山大寨")
	var overlay: ColorRect = ov[0]
	var box: VBoxContainer = ov[1]
	_prefetch_picker_surfaces(overlay, ["level5"], "level5")

	var tip := Label.new()
	tip.text = "守住忠义堂，击退一波波官军围剿"
	tip.add_theme_font_size_override("font_size", 16)
	tip.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tip)

	# Wide PC windows show the battle choices alongside their modifiers.
	var modifiers := box
	var battles := box
	if OS.get_name() == "Windows":
		var columns := HFlowContainer.new()
		columns.add_theme_constant_override("h_separation", 28)
		columns.add_theme_constant_override("v_separation", 12)
		box.add_child(columns)
		modifiers = VBoxContainer.new()
		battles = VBoxContainer.new()
		for column: VBoxContainer in [modifiers, battles]:
			column.custom_minimum_size.x = 520
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.add_theme_constant_override("separation", 10)
			columns.add_child(column)
		var scroll := overlay.get_node("OverlayScroll") as ScrollContainer
		var fit_width := func() -> void:
			box.custom_minimum_size.x = clampf(overlay.size.x - 2.0 * scroll.offset_left - scroll.get_v_scroll_bar().get_combined_minimum_size().x, 0.0, 1160.0)
		overlay.resized.connect(fit_width)
		fit_width.call()

	# AI友好模式：全自动（全员英雄托管 + 可开自动镜头）。独立开关，与倍率无关。
	var afb := Button.new()
	afb.toggle_mode = true
	afb.button_pressed = Campaign.ai_friendly
	afb.custom_minimum_size = Vector2(420, 44)
	afb.add_theme_font_size_override("font_size", 17)
	Localize.bind_format(afb, "🤖 AI友好模式（全自动）：%s", "开" if Campaign.ai_friendly else "关")
	afb.add_theme_color_override("font_color", UITheme.PAPER_DARK if Campaign.ai_friendly else UITheme.PAPER_MUTED)
	modifiers.add_child(afb)
	afb.toggled.connect(func(on: bool) -> void:
		Campaign.ai_friendly = on
		Localize.bind_format(afb, "🤖 AI友好模式（全自动）：%s", "开" if on else "关")
		afb.add_theme_color_override("font_color", UITheme.PAPER_DARK if on else UITheme.PAPER_MUTED))
	var aftip := Label.new()
	aftip.text = "（开启=全员英雄自动托管、可开自动镜头观战。和下面的倍率互不影响）"
	aftip.add_theme_font_size_override("font_size", 13)
	aftip.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	aftip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aftip.custom_minimum_size = Vector2(520, 0)
	aftip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modifiers.add_child(aftip)

	# 改变倍率：独立开关。开后出现 敌方倍率(1~5) + 英雄倍率(1~3)，英雄默认=敌方(封顶3)、可单独改。
	var scb := Button.new()
	scb.toggle_mode = true
	scb.button_pressed = Campaign.scale_on
	scb.custom_minimum_size = Vector2(420, 44)
	scb.add_theme_font_size_override("font_size", 17)
	Localize.bind_format(scb, "⚖ 改变倍率：%s", "开" if Campaign.scale_on else "关")
	scb.add_theme_color_override("font_color", UITheme.PAPER_DARK if Campaign.scale_on else UITheme.PAPER_MUTED)
	modifiers.add_child(scb)
	var hsp := SpinBox.new()   # 英雄倍率框(先建引用，敌方回调里同步)
	# 敌方倍率行
	var erow := HBoxContainer.new()
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 8)
	erow.visible = Campaign.scale_on
	modifiers.add_child(erow)
	var elbl := Label.new()
	elbl.text = "敌方倍率 (1~5) ×"
	elbl.add_theme_font_size_override("font_size", 16)
	elbl.add_theme_color_override("font_color", Color("ff9a7a"))
	erow.add_child(elbl)
	var esp := SpinBox.new()
	esp.min_value = 1.0; esp.max_value = 5.0; esp.step = 0.5
	esp.value = Campaign.enemy_mult
	esp.custom_minimum_size = Vector2(112, 40)
	esp.update_on_text_changed = true
	esp.add_theme_font_size_override("font_size", 18)
	esp.value_changed.connect(func(v: float) -> void:
		Campaign.set_enemy_mult(v)
		if not Campaign.hero_mult_touched:
			hsp.set_value_no_signal(Campaign.hero_mult))   # 英雄默认跟随敌方
	erow.add_child(esp)
	# 英雄倍率行
	var hrow := HBoxContainer.new()
	hrow.alignment = BoxContainer.ALIGNMENT_CENTER
	hrow.add_theme_constant_override("separation", 8)
	hrow.visible = Campaign.scale_on
	modifiers.add_child(hrow)
	var hlbl := Label.new()
	hlbl.text = "英雄倍率 (1~3) ×"
	hlbl.add_theme_font_size_override("font_size", 16)
	hlbl.add_theme_color_override("font_color", Color("a9e34b"))
	hrow.add_child(hlbl)
	hsp.min_value = 1.0; hsp.max_value = 3.0; hsp.step = 0.5
	hsp.value = Campaign.hero_mult
	hsp.custom_minimum_size = Vector2(112, 40)
	hsp.update_on_text_changed = true
	hsp.add_theme_font_size_override("font_size", 18)
	hsp.value_changed.connect(func(v: float) -> void:
		Campaign.set_hero_mult(v))   # 手动改英雄 → 脱钩、不再跟随敌方
	hrow.add_child(hsp)
	scb.toggled.connect(func(on: bool) -> void:
		Campaign.scale_on = on
		Localize.bind_format(scb, "⚖ 改变倍率：%s", "开" if on else "关")
		scb.add_theme_color_override("font_color", UITheme.PAPER_DARK if on else UITheme.PAPER_MUTED)
		erow.visible = on
		hrow.visible = on)
	var sctip := Label.new()
	sctip.text = "（敌方倍率 e：小兵数量×e、血×(1+(e-1)/3)、攻×(1+(e-1)/4)，大将只乘血/攻。英雄倍率 n：你方英雄范围/CD/伤害/血量按 n 放大。默认英雄=敌方，可单独改；e=1/n=1 即原版）"
	sctip.add_theme_font_size_override("font_size", 13)
	sctip.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	sctip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sctip.custom_minimum_size = Vector2(520, 0)
	sctip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modifiers.add_child(sctip)

	# [波数, 英雄上限, 文案, 配色]
	var opts := [
		[20, 4, "⚡  20 关 · 速战", Color("ffe9a8")],
		[30, 4, "🛡  30 关 · 经典（推荐）", Color("a9e34b")],
		[60, 6, "🔥  60 关 · 史诗（可用 6 员英雄）", Color("ff9a6a")],
	]
	var classic: Button
	for o in opts:
		var waves: int = o[0]
		var hcap: int = o[1]
		var b := _mk_big_btn(String(o[2]), o[3])
		b.pressed.connect(func() -> void:
			Campaign.defense_waves = waves
			Campaign.defense_hero_cap = hcap
			Campaign.defense_random = false
			Campaign.skirmish = true
			Campaign.skirmish_ai = false
			Campaign.arena = false
			Campaign.custom_defense = false
			Campaign.scenario = false
			_launch())
		battles.add_child(b)
		if waves == 30:
			classic = b

	# 自定义随机波次：任意波数 + 每波固定间隔(秒)，每波随机敌军(数量随波次增长)、受敌方倍率影响
	var rndlbl := Label.new()
	rndlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rndlbl.text = "🎲 自定义随机波次（任意波数 · 随机敌军 · 数量随波次增长）"
	rndlbl.add_theme_font_size_override("font_size", 15)
	rndlbl.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	rndlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battles.add_child(rndlbl)
	var rrow := HBoxContainer.new()
	rrow.alignment = BoxContainer.ALIGNMENT_CENTER
	rrow.add_theme_constant_override("separation", 10)
	battles.add_child(rrow)
	var rwl := Label.new()
	rwl.text = "波次"
	rwl.add_theme_font_size_override("font_size", 16)
	rwl.add_theme_color_override("font_color", UITheme.PAPER)
	rrow.add_child(rwl)
	var rwsp := SpinBox.new()
	rwsp.min_value = 1.0; rwsp.max_value = 999.0; rwsp.step = 1.0
	rwsp.value = Campaign.defense_rand_waves
	rwsp.custom_minimum_size = Vector2(110, 40)
	rwsp.update_on_text_changed = true
	rwsp.add_theme_font_size_override("font_size", 18)
	rrow.add_child(rwsp)
	var ril := Label.new()
	ril.text = "每波间隔(秒)"
	ril.add_theme_font_size_override("font_size", 16)
	ril.add_theme_color_override("font_color", UITheme.PAPER)
	rrow.add_child(ril)
	var risp := SpinBox.new()
	risp.min_value = 1.0; risp.max_value = 600.0; risp.step = 1.0
	risp.value = Campaign.defense_interval
	risp.custom_minimum_size = Vector2(110, 40)
	risp.update_on_text_changed = true
	risp.add_theme_font_size_override("font_size", 18)
	rrow.add_child(risp)
	var rtip := Label.new()
	rtip.text = "（第 1 波固定 120 秒备战；之后每波间隔 = 你填的秒数，越小越急、建议 20~30。数量随波次增长、并受敌方倍率放大）"
	rtip.add_theme_font_size_override("font_size", 13)
	rtip.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	rtip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtip.custom_minimum_size = Vector2(520, 0)
	rtip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battles.add_child(rtip)
	var rbtn := _mk_big_btn("🎲  随机波次 · 开战", UITheme.COPPER_LIGHT)
	rbtn.pressed.connect(func() -> void:
		Campaign.defense_rand_waves = clampi(int(rwsp.value), 1, 999)
		Campaign.defense_interval = clampf(risp.value, 1.0, 600.0)
		Campaign.defense_waves = Campaign.defense_rand_waves
		Campaign.defense_hero_cap = 6
		Campaign.defense_random = true
		Campaign.skirmish = true
		Campaign.skirmish_ai = false
		Campaign.arena = false
		Campaign.custom_defense = false
		Campaign.scenario = false
		_launch()
		Campaign.save_prefs(_entry_overlay != null))
	battles.add_child(rbtn)

	var trial_btn := _mk_big_btn("⚔  梁山试炼 · 双滩告急（8波）", Color("f0c66e"))
	trial_btn.name = "TwinShoalsTrialBtn"
	trial_btn.custom_minimum_size = Vector2(440, 50)
	trial_btn.add_theme_font_size_override("font_size", 18 if Localize.is_wide_locale() else 20)
	trial_btn.pressed.connect(func() -> void:
		Campaign.custom_config = preload("res://scripts/trial_challenges.gd").twin_shoals_config()
		Campaign.custom_defense = true
		Campaign.skirmish = false
		Campaign.skirmish_ai = false
		Campaign.arena = false
		Campaign.scenario = false
		_launch())
	modifiers.add_child(trial_btn)
	var trialtip := Label.new()
	trialtip.text = "（8波固定试炼 · 2员英雄 · 双滩换边攻防 · 约10-12分钟，不受倍率影响）"
	trialtip.add_theme_font_size_override("font_size", 13)
	trialtip.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	trialtip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trialtip.custom_minimum_size = Vector2(520, 0)
	trialtip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modifiers.add_child(trialtip)

	var cb := _mk_big_btn("📂  加载自定义配置", UITheme.COPPER)
	cb.pressed.connect(func() -> void:
		if OS.get_name() != "Windows":
			overlay.queue_free()
		_show_custom_picker())
	modifiers.add_child(cb)

	_add_back(box, overlay)
	_focus_mode_picker(overlay, classic)


# ======================================================================
# 模块三：1v1 对战（难度 + 胜利条件）
# ======================================================================
func _show_1v1() -> void:
	var ov := _mk_overlay("1v1 对战 · 同规则经济")
	var overlay: ColorRect = ov[0]
	var box: VBoxContainer = ov[1]

	# 胜利条件选择
	var vrow := HBoxContainer.new()
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.add_theme_constant_override("separation", 10)
	box.add_child(vrow)
	var vlbl := Label.new()
	vlbl.text = "胜利条件："
	vlbl.add_theme_font_size_override("font_size", 18)
	vlbl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	vrow.add_child(vlbl)
	var vnames := {"conquest": "征服·破营", "regicide": "斩首·杀主帅"}
	var vstat := Label.new()
	vstat.add_theme_font_size_override("font_size", 18)
	vstat.add_theme_color_override("font_color", Color("a9e34b"))
	Localize.bind_render(vstat, func() -> String: return "▶ " + Localize.text(String(vnames.get(Campaign.victory_mode, "征服·破营"))))
	for vc in [["征服", "conquest"], ["斩首", "regicide"]]:
		var vb := Button.new()
		vb.text = vc[0]
		vb.custom_minimum_size = Vector2(108, 42)
		vb.add_theme_font_size_override("font_size", 18)
		var vkey: String = vc[1]
		vb.pressed.connect(func() -> void:
			Campaign.victory_mode = vkey
			Localize.bind_render(vstat, func() -> String: return "▶ " + Localize.text(String(vnames.get(Campaign.victory_mode, "")))))
		vrow.add_child(vb)
	vrow.add_child(vstat)

	var dtip := Label.new()
	dtip.text = "选好胜利条件，再点难度开战"
	dtip.add_theme_font_size_override("font_size", 15)
	dtip.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	dtip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(dtip)

	var intel := CheckButton.new()
	intel.name = "TrainingIntelToggle"
	intel.text = "训练情报：公开敌军经济、兵力与突击计时"
	intel.button_pressed = bool(Campaign.get_meta("rts_training_intel", false))
	intel.custom_minimum_size.y = 48
	intel.add_theme_font_size_override("font_size", 17)
	intel.toggled.connect(func(on: bool) -> void: Campaign.set_meta("rts_training_intel", on))
	box.add_child(intel)
	var intel_note := Label.new()
	intel_note.text = "默认关闭；开启后为观察练习局，不计正式对战奖励。"
	intel_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intel_note.custom_minimum_size.x = 520
	intel_note.add_theme_font_size_override("font_size", 15)
	box.add_child(intel_note)

	var rules := Label.new()
	rules.name = "DifficultyRules"
	Localize.bind_render(rules, func() -> String:
		return preload("res://scripts/levels/skirmish_ai.gd").difficulty_rules_text())
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.custom_minimum_size.x = 520
	rules.add_theme_font_size_override("font_size", 15)
	box.add_child(rules)
	var guide := Button.new()
	guide.text = "经济与兵种入门"
	guide.custom_minimum_size.y = 44
	guide.add_theme_font_size_override("font_size", 18)
	guide.pressed.connect(_show_economy_guide)
	box.add_child(guide)

	# 难度（即开战）
	var drow := HBoxContainer.new()
	drow.alignment = BoxContainer.ALIGNMENT_CENTER
	drow.add_theme_constant_override("separation", 16)
	box.add_child(drow)
	var normal: Button
	for diff in [["简单", "easy", Color("a9e34b")], ["普通", "normal", Color("ffe9a8")], ["困难", "hard", Color("ff8a6a")]]:
		var ab := Button.new()
		ab.text = diff[0]
		ab.custom_minimum_size = Vector2(130, 58)
		ab.add_theme_font_size_override("font_size", 22)
		ab.add_theme_color_override("font_color", diff[2])
		var key: String = diff[1]
		ab.pressed.connect(func() -> void:
			Campaign.skirmish_ai = true
			Campaign.arena = false
			Campaign.skirmish = false
			Campaign.custom_defense = false
			Campaign.scenario = false
			Campaign.ai_friendly = false   # AI友好模式仅限驻守战
			Campaign.ai_difficulty = key
			_launch())
		drow.add_child(ab)
		if key == "normal":
			normal = ab

	_add_back(box, overlay)
	_focus_mode_picker(overlay, normal)


func _show_economy_guide() -> void:
	var ov := _mk_overlay("经济与兵种入门")
	var box: VBoxContainer = ov[1]
	var guide := Label.new()
	Localize.bind_render(guide, func() -> String:
		return preload("res://scripts/levels/skirmish_ai.gd").economy_guide_text())
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.custom_minimum_size.x = 520
	guide.add_theme_font_size_override("font_size", 18)
	box.add_child(guide)
	var back := _add_back(box, ov[0])
	_focus_mode_picker(ov[0], back)


# ======================================================================
# 模块四：更多（编辑器 / 图鉴）
# ======================================================================
func _show_more() -> void:
	var ov := _mk_overlay("更多")
	var overlay: ColorRect = ov[0]
	var box: VBoxContainer = ov[1]

	var achievements := _mk_big_btn("成就 · 30 项", UITheme.COPPER_LIGHT)
	achievements.pressed.connect(func() -> void: _focus_menu_panel(SteamPanels.show_achievements(self)))
	box.add_child(achievements)
	var workshop := _mk_big_btn("创意工坊 · 订阅关卡", UITheme.COPPER_LIGHT)
	workshop.pressed.connect(func() -> void: _focus_menu_panel(SteamPanels.show_workshop(self)))
	box.add_child(workshop)
	var sed := _mk_big_btn("🗺  场景编辑器（造关）", Color("9fe06f"))
	sed.pressed.connect(func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://scenes/scenario_editor.tscn"))
	box.add_child(sed)

	var splay := _mk_big_btn("▶  玩自定义关卡", UITheme.COPPER_LIGHT)
	splay.pressed.connect(func() -> void:
		if OS.get_name() != "Windows":
			overlay.queue_free()
		_show_scenario_picker())
	box.add_child(splay)

	var ed := _mk_big_btn("🛠  据守数值编辑器", Color("ffe9a8"))
	ed.pressed.connect(func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://scenes/editor.tscn"))
	box.add_child(ed)

	var st := _mk_big_btn("⚙  设置", Color("a9e34b"))
	st.pressed.connect(func() -> void:
		if OS.get_name() != "Windows":
			overlay.queue_free()
		_show_settings())
	box.add_child(st)

	if AndroidUpdater.enabled:
		var update_btn := _mk_big_btn("↻  检查%s更新", UITheme.COPPER_LIGHT, _update_platform_name())
		update_btn.pressed.connect(func() -> void:
			overlay.queue_free()
			AndroidUpdater.check_now())
		box.add_child(update_btn)

	_add_back(box, overlay)
	_focus_mode_picker(overlay, achievements)


# ======================================================================
# 自定义关卡·选存档（场景编辑器做的关，存在 user://scenarios）
# ======================================================================
func _show_scenario_picker() -> void:
	var saved: Array = ScenarioStore.list_saved()
	var ov := _mk_overlay("玩自定义关卡" if not saved.is_empty() else "还没有自定义关卡——先去「更多 → 场景编辑器」做一个")
	var overlay: ColorRect = ov[0]
	var box: VBoxContainer = ov[1]
	var first_saved: Button
	for name in saved:
		var nm: String = name
		var b := _mk_big_btn("▶  " + nm, Color("9fe06f"))
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = nm
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.pressed.connect(func() -> void:
			var d: Dictionary = ScenarioStore.load_by_name(nm)
			if not d.is_empty():
				Campaign.scenario_data = d
				Campaign.scenario = true
				Campaign.custom_defense = false
				Campaign.skirmish = false
				Campaign.skirmish_ai = false
				Campaign.arena = false
				Campaign.ai_friendly = false   # AI友好模式仅限驻守战
				_launch())
		box.add_child(b)
		if first_saved == null:
			first_saved = b
	var back := _add_back(box, overlay)
	_focus_mode_picker(overlay, first_saved if first_saved != null else back)


# ======================================================================
# 自定义据守·选存档（由「驻守战 → 加载自定义配置」进入）
# ======================================================================
func _show_custom_picker() -> void:
	var saved: Array = CustomConfig.list_saved()
	var ov := _mk_overlay("选择自定义据守配置" if not saved.is_empty() else "还没有保存的配置——先去「更多 → 据守数值编辑器」做一个并保存")
	var overlay: ColorRect = ov[0]
	var box: VBoxContainer = ov[1]
	if not saved.is_empty():
		_prefetch_picker_surfaces(overlay, ["level5"], "level5")
	var first_saved: Button
	for name in saved:
		var b := Button.new()
		b.text = "▶  " + String(name)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = String(name)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size = Vector2(340, 46)
		b.add_theme_font_size_override("font_size", 20)
		var nm: String = name
		b.pressed.connect(func() -> void:
			var cfg: Dictionary = CustomConfig.load_by_name(nm)
			if not cfg.is_empty():
				Campaign.custom_config = cfg
				Campaign.custom_defense = true
				Campaign.scenario = false
				Campaign.skirmish = false
				Campaign.skirmish_ai = false
				Campaign.arena = false
				_launch())
		box.add_child(b)
		if first_saved == null:
			first_saved = b
	var back := _add_back(box, overlay)
	_focus_mode_picker(overlay, first_saved if first_saved != null else back)


# ======================================================================
# 剧情模式的关卡卡片
# ======================================================================
func _make_card(i: int, recommended_idx := -1) -> Control:
	var info: Dictionary = Campaign.LEVELS[i]
	var unlocked := Campaign.is_unlocked(i)
	var is_rec := unlocked and i == recommended_idx

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(248, 236)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.INK_SOFT, 0.97) if unlocked else UITheme.PANEL_DISABLED
	sb.border_color = UITheme.COMPLETE if is_rec else (UITheme.COPPER if unlocked else Color(0.25, 0.22, 0.18, 0.72))
	sb.set_border_width_all(2 if is_rec else 1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var num := Label.new()
	if is_rec:
		Localize.bind_format(num, "★ 推荐 · 第 %d 幕", Campaign.story_number(i))
	else:
		Localize.bind_format(num, "第 %d 幕", Campaign.story_number(i))
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.add_theme_font_size_override("font_size", 15 if is_rec else 16)
	num.add_theme_color_override("font_color", UITheme.COMPLETE if is_rec else (UITheme.COPPER_LIGHT if unlocked else Color(0.38, 0.34, 0.29)))
	vb.add_child(num)

	var nm := Label.new()
	nm.text = info["title"]
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.add_theme_font_size_override("font_size", 20 if Localize.is_wide_locale() else 24)
	nm.add_theme_color_override("font_color", UITheme.PAPER_DARK if unlocked else Color(0.42, 0.38, 0.32))
	vb.add_child(nm)

	var ds := Label.new()
	var caption: String = info["sub"]
	match info["id"]:
		"level6": caption = "潜伏拦棍 · 鲁林双雄破伏突围"
		"level3": caption = "经典即时战略 · 扎营扩军，断援攻城"
	Localize.bind_text(ds, caption)
	ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ds.add_theme_font_size_override("font_size", 14)
	ds.add_theme_color_override("font_color", UITheme.PAPER_MUTED if unlocked else Color(0.38, 0.34, 0.29))
	vb.add_child(ds)

	var record: Dictionary = Campaign.level_record(String(info["id"]))
	if bool(record.get("cleared", false)):
		var cleared := Label.new()
		cleared.text = "✓ 基础通关"
		cleared.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cleared.add_theme_font_size_override("font_size", 14)
		cleared.add_theme_color_override("font_color", UITheme.COMPLETE)
		vb.add_child(cleared)
		var seal := Label.new()
		seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seal.add_theme_font_size_override("font_size", 14)
		if bool(record.get("story_complete", false)):
			seal.text = "◆ 演义印已收录"
			seal.add_theme_color_override("font_color", UITheme.VERMILION)
		else:
			var total := int(record.get("story_total", 0))
			if total > 0:
				Localize.bind_format(seal, "演义复现 %d/%d", [int(record.get("best_done", 0)), total])
			else:
				seal.text = "演义印尚未收录"
			seal.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
		vb.add_child(seal)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var btn := Button.new()
	btn.name = "ChapterAction"
	if not Campaign.implemented(i):
		btn.text = "敬请期待"
		btn.disabled = true
	elif not unlocked:
		btn.text = "🔒 未解锁"
		btn.disabled = true
	else:
		btn.text = "出 征"
		if info["id"] in ["level1", "level5"] and OS.get_name() == "Windows" and DisplayServer.get_name() != "headless":
			var prefetch := _prefetch_campaign_card.bind(btn, String(info["id"]))
			btn.mouse_entered.connect(prefetch)
			btn.focus_entered.connect(prefetch)
		btn.pressed.connect(func() -> void:
			_open_campaign_briefing(i))
	btn.add_theme_font_size_override("font_size", 18)
	vb.add_child(btn)

	return panel


# 设置面板：复用 SettingsPanel（与战斗内 Esc 菜单同一套 UI）
func _show_settings() -> void:
	var panel := preload("res://scripts/settings_panel.gd").new()
	add_child(panel)
	_focus_menu_panel(panel)


func _focus_menu_panel(panel: Control) -> void:
	if OS.get_name() != "Windows":
		return
	_watch_picker_focus(panel, get_viewport().gui_get_focus_owner())
	var first := panel.find_next_valid_focus()
	if first != null and panel.is_ancestor_of(first):
		first.grab_focus()


# ======================================================================
# Android / Windows / macOS 内容热更新界面
# ======================================================================
func _setup_content_update_ui() -> void:
	AndroidUpdater.status_changed.connect(_on_content_update_status)
	AndroidUpdater.update_available.connect(_on_content_update_available)
	AndroidUpdater.full_update_required.connect(_on_full_package_update)
	AndroidUpdater.update_ready.connect(_on_content_update_ready)
	_on_content_update_status(AndroidUpdater.state, AndroidUpdater.status_text, AndroidUpdater.progress)
	match AndroidUpdater.state:
		"available":
			var p: Dictionary = AndroidUpdater.available_manifest.get("patch", {})
			_on_content_update_available.call_deferred(
				String(AndroidUpdater.available_manifest.get("content_version", "")), int(p.get("size", 0)))
		"full_update":
			var f := _full_update_package()
			var version := String(f.get("version", f.get("version_name", "")))
			_on_full_package_update.call_deferred(version)
		"ready":
			_on_content_update_ready.call_deferred(
				String(AndroidUpdater.available_manifest.get("content_version", "")))


func _on_content_update_status(update_state: String, text: String, _progress: float) -> void:
	if _update_label == null or not is_instance_valid(_update_label):
		return
	_update_label.text = text
	var color := UITheme.PAPER_MUTED
	if update_state in ["available", "ready", "full_update"]:
		color = Color("ffd866")
	elif update_state == "error":
		color = Color("ff9a7a")
	elif update_state == "current":
		color = Color("7fa879")
	_update_label.add_theme_color_override("font_color", color)


func _on_content_update_available(version: String, size_bytes: int) -> void:
	if _update_overlay != null and is_instance_valid(_update_overlay):
		return
	var ov := _mk_overlay("发现%s内容更新", _update_platform_name())
	var overlay: Control = ov[0]
	var box: VBoxContainer = ov[1]
	_update_overlay = overlay
	overlay.tree_exited.connect(func() -> void: _update_overlay = null)
	var info := Label.new()
	Localize.bind_format(info, "内容版本 v%s\n差异包大小：%s\n\n只更新游戏脚本、关卡和素材，不需要重新安装完整包。", [
		version, AndroidUpdater.format_bytes(size_bytes)])
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 19)
	info.add_theme_color_override("font_color", UITheme.PAPER)
	box.add_child(info)
	var download := _mk_big_btn("下载更新", Color("a9e34b"))
	download.pressed.connect(func() -> void:
		overlay.queue_free()
		AndroidUpdater.begin_download())
	box.add_child(download)
	var back := _add_back(box, overlay)
	_focus_mode_picker(overlay, back)


func _on_content_update_ready(version: String) -> void:
	if _update_overlay != null and is_instance_valid(_update_overlay):
		_update_overlay.queue_free()
	var ov := _mk_overlay("%s更新已下载", _update_platform_name())
	var overlay: Control = ov[0]
	var box: VBoxContainer = ov[1]
	_update_overlay = overlay
	overlay.tree_exited.connect(func() -> void: _update_overlay = null)
	var info := Label.new()
	Localize.bind_format(info, "内容版本 v%s 已通过签名和完整性校验。\n退出后重新打开游戏即可生效。", version)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_color", Color("c8e6b4"))
	box.add_child(info)
	var restart := _mk_big_btn("退出游戏，稍后重新打开", Color("ffd866"))
	restart.pressed.connect(AndroidUpdater.quit_for_restart)
	box.add_child(restart)
	var back := _add_back(box, overlay)
	_focus_mode_picker(overlay, back)


func _on_full_package_update(version: String) -> void:
	if _update_overlay != null and is_instance_valid(_update_overlay):
		return
	var ov := _mk_overlay("需要更新完整包")
	var overlay: Control = ov[0]
	var box: VBoxContainer = ov[1]
	_update_overlay = overlay
	overlay.tree_exited.connect(func() -> void: _update_overlay = null)
	var info := Label.new()
	Localize.bind_format(info, "新版 v%s 包含%s程序层变更，无法使用差异包。\n请下载对应的完整包进行更新。", [
		version, _update_platform_name()])
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_color", Color("ffd0a0"))
	box.add_child(info)
	var open := _mk_big_btn("打开完整包下载页", UITheme.COPPER_LIGHT)
	open.pressed.connect(_open_full_update_package)
	box.add_child(open)
	var back := _add_back(box, overlay)
	_focus_mode_picker(overlay, back)


# v1.4.0 Android 引导器没有下列泛化方法；菜单可能由 PCK 更新，必须动态降级调用。
func _update_platform_name() -> String:
	if AndroidUpdater.has_method("platform_display_name"):
		return String(AndroidUpdater.call("platform_display_name"))
	return "安卓"


func _full_update_package() -> Dictionary:
	if AndroidUpdater.has_method("get_full_package"):
		var full: Variant = AndroidUpdater.call("get_full_package")
		return full if full is Dictionary else {}
	var legacy: Variant = AndroidUpdater.available_manifest.get("full_apk", {})
	return legacy if legacy is Dictionary else {}


func _open_full_update_package() -> void:
	if AndroidUpdater.has_method("open_full_package"):
		AndroidUpdater.call("open_full_package")
	else:
		AndroidUpdater.open_full_apk()

func _retry_autostart() -> void:
	if _waiting_autostart: _launch()
