extends PanelContainer
## 战内情境操作提示（纯表现层，0 玩法/存档/云同步字段）：
## 仅覆盖 2 类最高回报操作：1) 战役任务旗面右键派遣；2) 双兵营双击选中与 Shift 每座各排一名。
## 同屏最多显示 1 条、不暂停游戏、支持手动关闭与真实操作完成自动消失，独立轻偏好持久化。

const PREFS_PATH := "user://battle_hints.cfg"
const HINT_PENNANT_DISPATCH := "pennant_dispatch"
const HINT_MULTI_BARRACKS := "multi_barracks"

const HINT_TEXTS := {
	HINT_PENNANT_DISPATCH: "让对应人物到圈内停下，也可右键任务旗",
	HINT_MULTI_BARRACKS: "双击兵营选中同屏同类建筑；按住 Shift 每座可用兵营各排一名",
}

static var _cache_loaded := false
static var _cache_user_dir := ""
static var _dismissed: Dictionary = {}

var _row: Control
var _badge: Label
var _text_label: Label
var _dismiss_btn: Button
var _active_hint_id := ""
var _last_locale := ""


static func _ensure_loaded() -> void:
	var user_dir := OS.get_user_data_dir()
	if _cache_loaded and _cache_user_dir == user_dir:
		return
	_cache_user_dir = user_dir
	_cache_loaded = true
	_dismissed.clear()
	var cfg := ConfigFile.new()
	if cfg.load(PREFS_PATH) == OK:
		for hint_id in HINT_TEXTS.keys():
			if bool(cfg.get_value("hints", hint_id, false)):
				_dismissed[hint_id] = true


static func reload_prefs() -> void:
	_cache_loaded = false
	_ensure_loaded()


static func is_dismissed(hint_id: String) -> bool:
	_ensure_loaded()
	return bool(_dismissed.get(hint_id, false))


static func mark_dismissed(hint_id: String) -> void:
	if not HINT_TEXTS.has(hint_id):
		return
	_ensure_loaded()
	if bool(_dismissed.get(hint_id, false)):
		return
	_dismissed[hint_id] = true
	_save_prefs()


static func reset_all() -> void:
	_ensure_loaded()
	_dismissed.clear()
	_save_prefs()


static func _save_prefs() -> void:
	var cfg := ConfigFile.new()
	for hint_id in HINT_TEXTS.keys():
		cfg.set_value("hints", hint_id, bool(_dismissed.get(hint_id, false)))
	cfg.save(PREFS_PATH)


static func evaluate_active_hint(battle, touch_ui: bool, ui_blocked: bool) -> String:
	if touch_ui or ui_blocked or not DesktopHost.supported:
		return ""
	if battle == null or not is_instance_valid(battle):
		return ""
	if battle.phase != battle.Phase.FIGHT or not battle.gameplay_rng_fault().is_empty() or battle._run_capture_input_closed():
		return ""
	# 1. 战役任务旗面右键提示（仅当选中了可执行当前未阻塞/可见/已探索任务旗的好汉时触发）
	if not is_dismissed(HINT_PENNANT_DISPATCH) and battle.mission != null \
			and battle.mission.has_method("has_eligible_pennant_for"):
		var movers: Array = battle._selected_movers()
		if not movers.is_empty() and battle.mission.has_eligible_pennant_for(movers):
			return HINT_PENNANT_DISPATCH
	# 2. 双兵营/双生产建筑提示（仅当场上存在 >=2 座已建成、可批量生产的同类己方建筑时触发）
	if not is_dismissed(HINT_MULTI_BARRACKS) and _has_multi_finished_producers(battle):
		return HINT_MULTI_BARRACKS
	return ""


static func _has_multi_finished_producers(battle) -> bool:
	var counts: Dictionary = {}
	for u in battle.units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0:
			continue
		if not u.is_building or u.is_constructing or not String(u.story_outcome).is_empty():
			continue
		var keys: Array = battle._trainable_keys(u)
		var batchable := false
		for k in keys:
			if battle._can_batch_train(String(k)):
				batchable = true
				break
		if not batchable:
			continue
		var count := int(counts.get(u.key, 0)) + 1
		if count >= 2:
			return true
		counts[u.key] = count
	return false


func _ready() -> void:
	name = "BattleContextualHint"
	theme = UITheme.shared()
	z_index = 92
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.INK_SOFT, 0.94)
	sb.border_color = Color("d9b468")
	sb.border_width_left = 3
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 5
	add_theme_stylebox_override("panel", sb)

	# A wrapped Label inside an HBox reports a stale minimum height before its
	# first width allocation. Lay out this small row from its final width before
	# showing it, so first appearance cannot briefly cover the battlefield.
	_row = Control.new()
	add_child(_row)

	_badge = Label.new()
	_badge.name = "HintBadge"
	_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge.add_theme_font_size_override("font_size", 13)
	_badge.add_theme_color_override("font_color", Color("f0c66e"))
	Localize.bind_text(_badge, "◆ 提示")
	_row.add_child(_badge)

	_text_label = Label.new()
	_text_label.name = "HintText"
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 手动计算行高。首帧尚未分配宽度时不采用 Label 以单字换行计算的最小高度。
	_text_label.clip_text = true
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 13 if Localize.is_wide_locale() else 14)
	_text_label.add_theme_color_override("font_color", UITheme.PAPER)
	_row.add_child(_text_label)

	_dismiss_btn = Button.new()
	_dismiss_btn.name = "HintDismissBtn"
	_dismiss_btn.text = "×"
	_dismiss_btn.custom_minimum_size = Vector2(26, 26)
	_dismiss_btn.focus_mode = Control.FOCUS_NONE
	_dismiss_btn.add_theme_font_size_override("font_size", 16)
	_dismiss_btn.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_dismiss_btn.add_theme_color_override("font_hover_color", Color("f0c66e"))
	Localize.bind_text(_dismiss_btn, "关闭提示", &"tooltip_text")
	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(UITheme.PANEL, 0.75)
	btn_norm.border_color = Color(UITheme.COPPER, 0.7)
	btn_norm.set_border_width_all(1)
	btn_norm.set_corner_radius_all(3)
	var btn_hov := btn_norm.duplicate()
	btn_hov.bg_color = Color(UITheme.WOOD, 0.95)
	btn_hov.border_color = Color("f0c66e")
	_dismiss_btn.add_theme_stylebox_override("normal", btn_norm)
	_dismiss_btn.add_theme_stylebox_override("hover", btn_hov)
	_dismiss_btn.add_theme_stylebox_override("pressed", btn_hov)
	_dismiss_btn.pressed.connect(_on_dismiss_pressed)
	_row.add_child(_dismiss_btn)


func active_hint_id() -> String:
	return _active_hint_id


func _on_dismiss_pressed() -> void:
	if not _active_hint_id.is_empty():
		mark_dismissed(_active_hint_id)
	_active_hint_id = ""
	hide()


func notify_completed(hint_id: String) -> void:
	mark_dismissed(hint_id)
	if _active_hint_id == hint_id:
		_active_hint_id = ""
		hide()


func refresh(battle, touch_ui: bool, ui_blocked: bool, status_rect: Rect2, forecast_rect: Rect2,
		objectives_rect: Rect2, safe_insets: Vector4) -> void:
	var candidate := evaluate_active_hint(battle, touch_ui, ui_blocked)
	if candidate.is_empty():
		if visible or not _active_hint_id.is_empty():
			_active_hint_id = ""
			hide()
		return

	var locale := Localize.locale
	if _active_hint_id != candidate or _last_locale != locale:
		_active_hint_id = candidate
		_last_locale = locale
		_text_label.add_theme_font_size_override("font_size", 13 if Localize.is_wide_locale() else 14)
		_badge.add_theme_font_size_override("font_size", 12 if Localize.is_wide_locale() else 13)
		Localize.bind_text(_text_label, String(HINT_TEXTS[candidate]))

	var vp := get_viewport().get_visible_rect().size
	var left_guard := maxf(84.0 + safe_insets.x, status_rect.position.x)
	if objectives_rect.size.x > 0.0 and objectives_rect.size.y > 0.0:
		left_guard = maxf(left_guard, objectives_rect.end.x + 12.0)
	var right_guard := minf(vp.x - safe_insets.z - 128.0, status_rect.end.x)
	if right_guard - left_guard < 300.0:
		right_guard = vp.x - safe_insets.z - 20.0
	var avail_w := maxf(260.0, right_guard - left_guard)
	var max_w := minf(avail_w, 640.0 if Localize.is_wide_locale() else 540.0)
	var top_y := status_rect.end.y + 8.0
	if forecast_rect.size.x > 0.0 and forecast_rect.size.y > 0.0:
		top_y = maxf(top_y, forecast_rect.end.y + 8.0)

	# Fit pill tightly to single-line text when short, wrap gracefully up to max_w when long.
	var text_font: Font = _text_label.get_theme_font("font")
	var badge_font: Font = _badge.get_theme_font("font")
	var text_w := text_font.get_string_size(_text_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_text_label.get_theme_font_size("font_size")).x if text_font != null else 300.0
	var badge_w := badge_font.get_string_size(_badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_badge.get_theme_font_size("font_size")).x if badge_font != null else 56.0
	var ideal_w := ceilf(badge_w + text_w + 84.0)
	var target_w := clampf(ideal_w, minf(260.0, avail_w), max_w)

	var panel_style := get_theme_stylebox("panel")
	var padding := panel_style.get_minimum_size()
	var button_w := maxf(26.0, _dismiss_btn.get_combined_minimum_size().x)
	var label_w := maxf(1.0, floorf(target_w - padding.x - badge_w - button_w - 20.0))
	var font_size := _text_label.get_theme_font_size("font_size")
	var text_h := text_font.get_multiline_string_size(_text_label.text, HORIZONTAL_ALIGNMENT_LEFT,
			label_w, font_size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	var row_h := ceilf(maxf(text_h + 4.0, maxf(_badge.get_minimum_size().y, _dismiss_btn.get_combined_minimum_size().y)))
	_row.custom_minimum_size = Vector2(0.0, row_h)
	_badge.position = Vector2.ZERO
	_badge.size = Vector2(ceilf(badge_w), row_h)
	_text_label.position = Vector2(ceilf(badge_w) + 10.0, 0.0)
	_text_label.size = Vector2(label_w, row_h)
	_dismiss_btn.position = Vector2(ceilf(badge_w) + 20.0 + label_w, 0.0)
	_dismiss_btn.size = Vector2(button_w, row_h)

	set_anchors_preset(Control.PRESET_TOP_LEFT)
	custom_minimum_size = Vector2(target_w, row_h + padding.y)
	var final_x := left_guard + maxf(0.0, (avail_w - target_w) * 0.5)
	position = Vector2(roundf(final_x), roundf(top_y))
	size = Vector2(roundf(target_w), ceilf(row_h + padding.y))
	show()
