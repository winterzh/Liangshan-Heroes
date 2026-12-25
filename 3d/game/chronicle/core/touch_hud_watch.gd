extends RefCounted
## Keep one clock in the top strip. Gate shortcuts and the dispatch appear to
## the left, leaving both the casting column and the current selection usable.

const POPUP_WIDTH := 472.0
const ROW_HEIGHT := 54.0

var scroll: ScrollContainer
var menu: HBoxContainer
var _old_fonts: Array[int] = []


func enter(w) -> void:
	w.z_index = 95
	w.panel.hide()
	var box: VBoxContainer = w.detail.get_parent()
	menu = box.get_child(-1)
	scroll = ScrollContainer.new()
	scroll.name = "ReportRows"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	box.move_child(scroll, 0)
	w.detail.reparent(scroll, false)
	w.detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.detail.custom_minimum_size.x = 380.0
	w.detail.mouse_filter = Control.MOUSE_FILTER_PASS
	w.coast.custom_minimum_size.y = ROW_HEIGHT
	w.coast.add_theme_font_size_override("font_size", 18)
	for button: Button in menu.get_children():
		_old_fonts.append(button.get_theme_font_size("font_size"))
		button.custom_minimum_size = Vector2(128, ROW_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 18 if not Localize.is_wide_locale() else 16)
	for bar in w.lines:
		bar.position.y = ROW_HEIGHT - 6.0
	w.shore_page = false


func leave(w) -> void:
	w.z_index = 0
	w.panel.hide()
	w.shore_page = false
	var box: VBoxContainer = scroll.get_parent()
	w.detail.reparent(box, false)
	box.move_child(w.detail, 0)
	w.detail.size_flags_horizontal = Control.SIZE_FILL
	w.detail.custom_minimum_size.x = 300.0
	w.detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.free()
	w.coast.custom_minimum_size.y = 32.0
	w.coast.add_theme_font_size_override("font_size", 15)
	for button: Button in menu.get_children():
		button.custom_minimum_size = Vector2(96, 33)
		button.size_flags_horizontal = Control.SIZE_FILL
		button.add_theme_font_size_override("font_size", _old_fonts[button.get_index()])
	for bar in w.lines:
		bar.position.y = 31.0
	for button in w.gate_buttons:
		button.show()


func frame(w) -> void:
	var h = w.hud
	var safe: Vector4 = h._logical_safe_insets()
	var width: float = w.TOUCH_TIME_WIDTH
	w.position = Vector2(h._fps_label.position.x - width - 8.0, safe.y + 8.0).round()
	w.size = Vector2(width, ROW_HEIGHT)
	var clock: Button = w.tiles[2]
	clock.position = Vector2.ZERO
	clock.size = Vector2(width - 77., ROW_HEIGHT)
	w.tempo.position = Vector2(width - 71., 0.)
	w.tempo.size = Vector2(71., ROW_HEIGHT)
	var count: int = w.gate_buttons.size()
	var part := floorf((POPUP_WIDTH - 6.0 * (count - 1)) / count)
	for tile in w.gate_buttons:
		tile.visible = w.panel.visible
		tile.size = Vector2(part, ROW_HEIGHT)
	if not w.panel.visible:
		return
	var left := safe.x + 12.0
	if h._hero_bar.visible and h._hero_bar.get_child_count():
		left = maxf(left, h._hero_bar.get_global_rect().end.x + 12.0)
	var top := safe.y + 78.0
	var bottom: float = h.command_panel_top() - 96.0
	if h._autocam_btn.visible:
		bottom = minf(bottom, h._autocam_btn.position.y - 8.0)
	var origin := Vector2(left, top)
	var index := 0
	for i in w.order:
		if i == 2:
			continue
		w.tiles[i].position = origin + Vector2(index * (part + 6.0), 0) - w.position
		index += 1
	var body := top + ROW_HEIGHT + 6.0
	var chrome := 30.0 + ROW_HEIGHT + 9.0
	if w.commands.visible:
		chrome += ROW_HEIGHT + 9.0
	if w.coast.visible:
		chrome += ROW_HEIGHT + 9.0
	var available := maxf(72.0, bottom - body - chrome)
	scroll.custom_minimum_size.y = minf(available, 338.0 if w.shore_page else 322.0)
	w.panel.position = Vector2(left, body) - w.position
	w.panel.size = Vector2(POPUP_WIDTH, scroll.custom_minimum_size.y + chrome)


func hits(w, point: Vector2) -> bool:
	if w.get_global_rect().has_point(point):
		return true
	if w.panel.visible:
		if w.panel.get_global_rect().has_point(point):
			return true
		for gate in w.gate_buttons:
			if gate.get_global_rect().has_point(point):
				return true
	return false
