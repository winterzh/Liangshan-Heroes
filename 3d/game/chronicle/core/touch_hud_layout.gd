extends RefCounted
## 横屏战斗使用逻辑画布坐标。只布置控件和解释按钮手势，战斗规则仍由 SagaBattle 执行。

const Touch = preload("res://scripts/touch_shell.gd")
const DOCK_WIDTH := 164.0
const STRIP_H := 72.0
const RAIL_GAP := 4.0
const PAGE_H := 50.0

var pager: HBoxContainer
var cycle: Button
var _page_label: Label
var _page := 0
var _page_count := 1
var _active_id := 0
var _desktop := {}
var _roster_rows := 0
var _roster_start := 0


func install(h) -> void:
	pager = HBoxContainer.new()
	pager.name = "TouchSkillPages"
	pager.add_theme_constant_override("separation", 6)
	pager.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pager.hide()
	h.add_child(pager)
	_page_label = Label.new()
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_label.add_theme_font_size_override("font_size", 18)
	for step in [-1, 1]:
		var button := Button.new()
		button.text = "◀" if step < 0 else "▶"
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(78, PAGE_H)
		UITheme.action_style(button)
		button.pressed.connect(_page_by.bind(h, step))
		pager.add_child(button)
		if step < 0:
			pager.add_child(_page_label)
	cycle = Button.new()
	cycle.name = "CycleMembers"
	cycle.focus_mode = Control.FOCUS_NONE
	cycle.custom_minimum_size = Vector2(68, 68)
	cycle.text = "⇄"
	cycle.add_theme_font_size_override("font_size", 28)
	UITheme.action_style(cycle)
	cycle.pressed.connect(func() -> void:
		if h.battle and not h.get_tree().paused:
			h.battle._cycle_subgroup())
	h._touch_groups.add_child(cycle)
	h._touch_groups.move_child(cycle, 4)
	cycle.hide()
	# A Windows tablet can switch back to a mouse in the middle of the battle.
	# Save the original per-control overrides, including those inherited from a theme.
	var controls := [h.start_btn, h._intro_text, h._intro_name, h._intro_port_char, h._intro_btn,
		h._info_toggle, h._combat_stats_toggle, h._inventory_toggle, h._autocam_btn,
		h._tip_title, h._tip_body, h._tip_warning, h._tip_foot, h._info_name,
		h._res_gold, h._res_wood, h._res_pop, h._res_idle, h._bottom_hint]
	controls.append_array(h._inventory_popup_grid.get_children())
	controls.append_array(h._info_latest.get_parent().get_children())
	for control: Control in controls:
		_desktop[control] = {
			"minimum": control.custom_minimum_size,
			"font": control.get_theme_font_size("font_size") if control.has_theme_font_size_override("font_size") else -1,
		}


func switch_mode(h, enabled: bool) -> void:
	h._menu_btn.visible = enabled
	h._touch_groups.visible = enabled
	h._touch_actions.hide()
	h._skill_rail.visible = enabled
	h._bottom_hint.text = h._empty_hint()
	h._bottom_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if enabled else TextServer.AUTOWRAP_OFF
	pager.hide()
	h._intro_root.z_index = 300 if enabled else 0
	for item in h._field_bar.get_children():
		item.refresh_label()
	if enabled:
		# Prevent a tap or drag over the mini-map from summoning desktop button hints.
		Localize.unbind(h.minimap, &"tooltip_text")
		h.minimap.tooltip_text = ""
		h._res_idle.custom_minimum_size.y = 48.0
		h._bottom_hint.add_theme_font_size_override("font_size", 18)
		h._intro_btn.custom_minimum_size = Vector2(200, 62)
		h._menu_btn.custom_minimum_size = Vector2(120, 60)
		h._autocam_btn.custom_minimum_size = Vector2(148, 52)
		h._autocam_btn.add_theme_font_size_override("font_size", 18)
		h._tip_title.add_theme_font_size_override("font_size", 22)
		h._tip_title.custom_minimum_size.x = 422.0
		h._tip_body.add_theme_font_size_override("font_size", 18)
		h._tip_warning.add_theme_font_size_override("font_size", 17)
		for label in [h._tip_body, h._tip_warning, h._tip_foot]:
			label.custom_minimum_size.x = 470.0
		for slot in h._inventory_popup_grid.get_children():
			slot.custom_minimum_size = Vector2(74, 74)
		for item in h._info_latest.get_parent().get_children():
			if item is Button:
				item.custom_minimum_size = Vector2(52, 50)
				item.add_theme_font_size_override("font_size", 22)
		for item in [h._info_toggle, h._inventory_toggle, h._combat_stats_toggle]:
			item.clip_text = true
			item.add_theme_font_size_override("font_size", 17 if Localize.is_wide_locale() else 19)
		if h._intro_root.visible:
			h._intro_root.move_to_front()
		return
	if is_instance_valid(h._info_dock_reserve):
		var index: int = h._info_dock_reserve.get_index()
		h._info_dock.reparent(h._bottom_row, false)
		h._bottom_row.move_child(h._info_dock, index)
		h._info_dock.z_index = 0
		h._info_dock_reserve.free()
		h._info_dock_reserve = null
	for control: Control in _desktop:
		control.custom_minimum_size = _desktop[control].minimum
		if _desktop[control].font < 0:
			control.remove_theme_font_size_override("font_size")
		else:
			control.add_theme_font_size_override("font_size", _desktop[control].font)
	h._res_bar.position = Vector2(10, 8)
	for control in [h._res_gold, h._res_wood, h._res_pop, h._res_idle, h._inventory_toggle, h._combat_stats_toggle]:
		control.clip_text = false
	for label: Label in [h._res_gold, h._res_wood, h._res_pop]:
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	h._info_stats.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	h._info_stats.clip_text = false
	h._info_stats.custom_minimum_size.y = 0.0
	h._inventory_dock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h._command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h._command_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h._skill_bar.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h._intro_root.get_child(0).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h._autocam_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	h._autocam_btn.offset_left = 12.0
	h._autocam_btn.offset_right = 168.0
	h._autocam_btn.offset_bottom = -RTSCamera.PANEL_H - 12.0
	h._autocam_btn.offset_top = h._autocam_btn.offset_bottom - 40.0
	h.start_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h.start_btn.offset_left = -100.0
	h.start_btn.offset_right = 100.0
	h.start_btn.offset_top = -226.0
	h.start_btn.offset_bottom = -170.0
	for chip in h._hero_bar.get_children():
		chip.show()
	for child in h._queue_bar.get_children():
		if child is Label and not child.is_queued_for_deletion():
			child.show()
	Localize.bind_text(h.minimap, "左键移镜 · 右键下令　瞄准时左键施放 · 右键移镜", &"tooltip_text")


func insets(h, safe: Vector4) -> void:
	var size: Vector2 = h.get_viewport().get_visible_rect().size
	var menu: Button = h._menu_btn
	menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	menu.reset_size()
	menu.position = Vector2(size.x - safe.z - 12.0 - menu.size.x, safe.y + 10.0)
	if h._frame_details != null:
		h._frame_details.place(size, safe)
	for scrim in [h._intro_root, h._pause_root, h._end_root]:
		if scrim.get_child_count() == 0:
			continue
		var center := scrim.get_child(0) as Control
		center.offset_left = safe.x + 12.0
		center.offset_right = -safe.z - 12.0
		center.offset_top = safe.y + 12.0
		center.offset_bottom = -safe.w - 12.0


func dock(h, safe: Vector4) -> void:
	var size: Vector2 = h.get_viewport().get_visible_rect().size
	var buttons: Array = [h._info_toggle]
	if h._inventory_dock.visible and h._inventory_toggle.visible:
		buttons.append(h._inventory_toggle)
	if h._combat_stats_toggle.visible:
		buttons.append(h._combat_stats_toggle)
	var height := 46.0 if buttons.size() == 3 else 64.0
	h._inventory_dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in buttons:
		item.custom_minimum_size = Vector2(0, height)
	var used := height * buttons.size() + float((buttons.size() - 1) * 2)
	var top := size.y - safe.w - RTSCamera.PANEL_H_FULL
	h._info_dock.position = Vector2(size.x - safe.z - 10.0 - DOCK_WIDTH,
		top + floorf((RTSCamera.PANEL_H_FULL - used) * 0.5))
	h._info_dock.size = Vector2(DOCK_WIDTH, used)


func utility(h, safe: Vector4, bottom: float) -> void:
	var wide: float = h.get_viewport().get_visible_rect().size.x - safe.x - safe.z
	var camera: Button = h._autocam_btn
	camera.set_anchors_preset(Control.PRESET_TOP_LEFT)
	camera.reset_size()
	camera.position = Vector2(safe.x + 12.0, bottom - STRIP_H - 8.0 - camera.size.y)
	# Deploy is a separate phase. Leave the buttons in each thumb zone available
	# even if the translated start label is wider than the gap between them.
	var start: Button = h.start_btn
	start.set_anchors_preset(Control.PRESET_TOP_LEFT)
	start.size = start.get_combined_minimum_size().max(Vector2(264, 74))
	var x := floorf(safe.x + (wide - start.size.x) * 0.5)
	var y := bottom - start.size.y
	if x < h._touch_groups.get_global_rect().end.x + 8.0 or (h._touch_actions.visible and x + start.size.x > h._touch_actions.position.x - 8.0):
		y -= STRIP_H + 8.0
	start.position = Vector2(x, y)


func fit_button(button: Button, points: int, minimum: int, maximum: int) -> void:
	var font := button.get_theme_font("font")
	var padding := maxf(12.0, button.get_theme_stylebox("normal").get_minimum_size().x + 4.0)
	var width := ceilf(font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + padding)
	while width > maximum and points > 15:
		points -= 1
		width = ceilf(font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + padding)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size.x = clampf(width, minimum, maximum)
	button.add_theme_font_size_override("font_size", points)


func end_actions(h) -> void:
	var safe: Vector4 = h._logical_safe_insets()
	var width: float = h.get_viewport().get_visible_rect().size.x - safe.x - safe.z - 90.0
	var actions := h._end_next.get_parent() as HBoxContainer
	var visible_buttons := actions.get_children().filter(func(c): return c is Button and c.visible)
	var n := maxi(1, visible_buttons.size())
	var limit := floori((width - float(n - 1) * actions.get_theme_constant("separation")) / n)
	for item: Button in visible_buttons:
		fit_button(item, 21, 168, mini(356, limit))


func panel(h, actor: SagaUnit, multiple: bool, safe: Vector4) -> void:
	var width: float = h.get_viewport().get_visible_rect().size.x - safe.x - safe.z
	var info_width := 248.0 if width >= 1480.0 else 220.0
	h._bottom_row.add_theme_constant_override("separation", 12)
	h._info_box.custom_minimum_size.x = info_width
	h._info_name.size_flags_horizontal = Control.SIZE_FILL
	for label: Label in [h._info_name, h._info_hp, h._info_stats]:
		label.custom_minimum_size.x = info_width
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h._info_hp.add_theme_font_size_override("font_size", 17)
	h._info_stats.add_theme_font_size_override("font_size", 16)
	# An autowrapped label with clip_text has no intrinsic height. Reserve its
	# lines independently of the text so a training tick cannot shift orders.
	var stats: Label = h._info_stats
	var line_height := stats.get_theme_font("font").get_height(16)
	stats.custom_minimum_size.y = minf(76.0, ceilf(line_height * 3.0 + 2.0 * stats.get_theme_constant("line_spacing")))
	h._info_stats.max_lines_visible = 3
	name_font(h)
	# Training is capped at eight. Two rows fit all eight cancellation targets
	# without relying on a scrollbar or a keyboard to reach the last one.
	var queue := h._queue_bar.get_parent() as ScrollContainer
	queue.visible = h._queue_bar.visible
	queue.custom_minimum_size = Vector2.ZERO
	queue.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var queue_width := 0.0
	for child in h._queue_bar.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Label:
			child.hide()
		elif child is GridContainer:
			child.columns = 4
			for item in child.get_children():
				item._measure()
			queue_width = float(mini(child.get_child_count(), 4) * 77 - 3) if queue.visible else 0.0
	# Only the extra commands absent from the thumb strip go here. The worker
	# submenus own both rows until the player returns to the root tools.
	var busy: bool = actor != null and actor.is_worker and h.battle._worker_cat != ""
	var field: GridContainer = h._field_bar
	field.visible = actor != null and not actor.is_building and not actor.is_captive and not actor.is_resource \
			and actor.story_outcome == "" and not busy
	field.columns = 4 if actor and (actor.is_hero or actor.is_worker) else 2
	# The order row must stay fixed even while Godot remeasures a new card
	# or an outgoing command is still queued for deletion.
	var align := Control.SIZE_SHRINK_BEGIN if field.visible else Control.SIZE_SHRINK_CENTER
	h._command_scroll.size_flags_vertical = align
	h._skill_bar.get_parent().size_flags_vertical = align
	for button in field.get_children():
		button.visible = button.action in ["move", "follow"] or (actor and not actor.is_worker and button.action in ["hold", "patrol"])
		button.short = false
		button.custom_minimum_size = Vector2(88, 64)
		button.queue_redraw()
	var commands: Array = h._skill_bar.get_children().filter(func(c): return not c.is_queued_for_deletion())
	var count := commands.size()
	var room := width - (20.0 + 12.0 * 6.0 + 132.0 + info_width + DOCK_WIDTH + queue_width)
	room -= 146.0 if multiple else 118.0
	var compact: bool = field.visible or count * 94.0 - 6.0 > room or (actor and actor.is_building and count > 1)
	for item in commands:
		if not item.has_meta("desktop_wide_compact"):
			item.set_meta("desktop_wide_compact", item.compact)
		item.compact = compact or bool(item.get_meta("desktop_wide_compact"))
		item._measure()
	# Count in 74x68 cards with 6 px gaps. A custom hall can add more than
	# two rows, so its fallback scroll view also leaves room for the scroll bar.
	var columns := maxi(1, floori((room - 14.0) / 80.0))
	var scroll := compact and count > 2 * columns
	var target := maxi(1, ceili(float(count) * 0.5)) if compact and not field.visible else maxi(1, count)
	h._skill_bar.columns = mini(columns, target) if compact else target
	h._command_scroll.custom_minimum_size = Vector2(0, 138) if scroll else Vector2.ZERO
	h._command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if scroll else ScrollContainer.SCROLL_MODE_DISABLED
	if not scroll:
		h._command_scroll.scroll_vertical = 0


func name_font(h) -> void:
	var title: Label = h._info_name
	var font := title.get_theme_font("font")
	var pixels := 18 if h._deck.active else 23
	while pixels > (13 if h._deck.active else 16) and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > title.custom_minimum_size.x:
		pixels -= 1
	if title.get_theme_font_size("font_size") != pixels:
		title.add_theme_font_size_override("font_size", pixels)


func _page_by(h, step: int) -> void:
	_page = posmod(_page + step, _page_count)
	h.hide_skill_tip(null)
	h._layout_skill_rail()
	h._layout_hero_bar()


func rail(h, safe: Vector4) -> void:
	var size: Vector2 = h.get_viewport().get_visible_rect().size
	var strip: VBoxContainer = h._skill_rail
	var count := strip.get_child_count()
	if count == 0:
		strip.size = Vector2.ZERO
		pager.hide()
		_roster_rows = 0
		return
	var top := maxf(70.0 + safe.y, h._menu_btn.get_global_rect().end.y + h.SKILL_RAIL_AVOID_GAP)
	var bottom: float = size.y - safe.w - RTSCamera.PANEL_H_FULL - 8.0 - STRIP_H - h.SKILL_RAIL_AVOID_GAP
	var room: float = bottom - top
	var min_height := 66.0 if Touch.phone() else 60.0
	var per_page := maxi(1, floori((room + RAIL_GAP) / (min_height + RAIL_GAP)))
	if count > per_page:
		room -= PAGE_H + RAIL_GAP
		per_page = maxi(1, floori((room + RAIL_GAP) / (min_height + RAIL_GAP)))
	_page_count = ceili(float(count) / per_page)
	pager.visible = _page_count > 1
	var selected = h.battle.active_unit() if h.battle else null
	var active_id: int = selected.get_instance_id() if is_instance_valid(selected) else 0
	var columns := 5
	for row in strip.get_children():
		columns = maxi(columns, row.get_child_count())
		var current:bool=active_id!=0 and row.get_child(0).hero==selected
		if current != bool(row.get_meta("current_member",false)):
			row.set_meta("current_member",current)
			row.queue_redraw()
		if active_id != _active_id and current:
			_page = floori(float(row.get_index()) / per_page)
	_active_id = active_id
	_page = clampi(_page, 0, _page_count - 1)
	_roster_start = _page * per_page
	_roster_rows = mini(per_page, count - _roster_start)
	var wanted := mini(per_page, maxi(count, 6))
	var width: float = (size.x - safe.x - safe.z) * h.SKILL_RAIL_MAX_WIDTH_RATIO
	var gap := (columns - 1) * RAIL_GAP - 4.0
	var cell := clampf(floorf((room + RAIL_GAP) / wanted - RAIL_GAP), 48.0, 84.0 if Touch.phone() else 78.0)
	cell = minf(cell, maxf(48.0, floorf((width - gap) / columns)))
	h._skill_rail_cell = Vector2.ONE * cell
	for row in strip.get_children():
		row.visible = row.get_index() >= _roster_start and row.get_index() < _roster_start + _roster_rows
		for child in row.get_children():
			child.custom_minimum_size = Vector2.ONE * (cell - 4.0) if child.get_index() == 0 else h._skill_rail_cell
	var extent := Vector2(cell * columns + gap, _roster_rows * (cell + RAIL_GAP) - RAIL_GAP)
	strip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	strip.position = Vector2(size.x - safe.z - 10.0 - extent.x, top)
	strip.size = extent
	if pager.visible:
		_page_label.text = "%d / %d" % [_page + 1, _page_count]
		pager.position = Vector2(strip.position.x, top + wanted * (cell + RAIL_GAP))
		pager.size = Vector2(extent.x, PAGE_H)


func stats_page(grid: GridContainer) -> int:
	var used := 0
	for item in grid.get_children():
		item.visible = not pager.visible or (item.get_index() >= _roster_start and item.get_index() < _roster_start + _roster_rows)
		if item.visible:
			used += 1
	return used
