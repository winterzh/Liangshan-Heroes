extends PanelContainer

var _heading: Label
var _advice: Label
var _fronts: Array[Button] = []
var _battle: Node
var _data: Array[Dictionary] = []
var _wave := -1
var _scale := -1.0
var _locale := ""
var _marker_lane := -1
var _marker_time := 0.0


func _ready() -> void:
	name = "DefenseWaveForecast"
	set_process(false)
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(UITheme.INK_SOFT, 0.94)
	panel_style.border_color = Color(UITheme.COPPER, 0.78)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	panel_style.content_margin_left = 8
	panel_style.content_margin_right = 8
	panel_style.content_margin_top = 5
	panel_style.content_margin_bottom = 5
	add_theme_stylebox_override("panel", panel_style)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	_heading = Label.new()
	_heading.add_theme_font_size_override("font_size", 13)
	_heading.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	column.add_child(_heading)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	for i in range(3):
		var button := Button.new()
		button.name = "Front%d" % i
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 30.0
		button.add_theme_font_size_override("font_size", 14)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_locate.bind(i))
		row.add_child(button)
		_fronts.append(button)
	_advice = Label.new()
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_advice.add_theme_font_size_override("font_size", 14)
	_advice.add_theme_color_override("font_color", Color("f2c287"))
	column.add_child(_advice)


func refresh(battle: Node, status: Rect2, enabled: bool) -> void:
	if not enabled or battle.phase != battle.Phase.FIGHT or not battle.gameplay_rng_fault().is_empty():
		hide()
		return
	var wave: int = battle.level.presence_wave() + 1
	if wave > battle.level.presence_wave_total():
		hide()
		return
	# The resource strip only occupies the row above this panel. Use a
	# little more horizontal space so translated front names stay legible.
	var left := minf(status.position.x, maxf(224.0, status.end.x - 720.0))
	# A hidden autowrapped Label can still have zero width on its first
	# advice wave. Measure at the final width before showing its text.
	var panel_width := status.end.x - left
	_advice.size.x = maxf(1.0, panel_width - get_theme_stylebox("panel").get_minimum_size().x)
	var scale: float = battle.enemy_count_mult()
	var locale := Localize.locale
	if _wave != wave or _scale != scale or _locale != locale:
		_clear_marker()
		_battle = battle
		_data = battle.level.next_wave_forecast(scale)
		_wave = wave
		_scale = scale
		_locale = locale
		_update_text()
	if _data.is_empty():
		hide()
		return
	position = Vector2(left, status.end.y + 5.0)
	size = Vector2(panel_width, 0.0)
	show()


func _update_text() -> void:
	_heading.text = Localize.format_text("第 %d 波侦报", _wave) + "  ·  " + Localize.text("点击定位")
	var advice := ""
	match _wave:
		12:
			advice = Localize.text("鸭嘴滩有投弹手。散开守军，用远程先打投弹手。")
		24:
			advice = Localize.text("山前大路和鸭嘴滩有骑兵。用长枪或钩镰守口，留一队看金沙滩。")
	_advice.text = advice
	_advice.visible = not advice.is_empty()
	for i in _fronts.size():
		var button := _fronts[i]
		button.visible = i < _data.size() and not _data[i].groups.is_empty()
		if not button.visible:
			continue
		var front := _data[i]
		var detail: Array[String] = [Localize.text("点击定位")]
		var total := 0
		for key in front.groups:
			var count: int = front.groups[key]
			var unit_name := Localize.text(String(Defs.UNITS[key].name))
			total += count
			detail.append("%s ×%d" % [unit_name, count])
		button.text = "%s · %d" % [Localize.text(front.name), total]
		button.tooltip_text = "\n".join(detail)


func _locate(index: int) -> void:
	if not is_instance_valid(_battle) or _battle.phase != _battle.Phase.FIGHT \
			or _battle._run_capture_input_closed() or get_tree().paused \
			or not is_visible_in_tree() or _wave != _battle.level.presence_wave() + 1 \
			or index < 0 or index >= _data.size() or _data[index].groups.is_empty():
		return
	_battle.camera.hold_manual_view()
	_battle.center_camera_cell(_data[index].cell)
	_marker_lane = index
	_marker_time = RTSCamera.USER_HOLD
	set_process(true)
	queue_redraw()


func _clear_marker() -> void:
	if _marker_lane < 0:
		return
	_marker_lane = -1
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_marker_time -= delta
	if _marker_time <= 0.0 or not is_visible_in_tree() or not is_instance_valid(_battle) \
			or _battle.phase != _battle.Phase.FIGHT or _battle.level.presence_wave() + 1 != _wave:
		_clear_marker()
	else:
		queue_redraw()


# Show only the announced entrance, even if it is in fog. Draw in HUD space
# so the cue never changes visibility or intercepts the player's next order.
func _draw() -> void:
	if _marker_lane < 0 or not is_instance_valid(_battle):
		return
	var front := _data[_marker_lane]
	var world: Vector2 = _battle.map.cell_to_world(front.cell)
	var screen: Vector2 = _battle.get_canvas_transform() * _battle.to_screen(world)
	var label := Localize.text(front.name)
	var font := get_theme_font("font", "Label")
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var inset := maxf(width * 0.5 + 10.0, 32.0)
	var vp := get_viewport_rect().size
	if screen.x < inset or screen.x > vp.x - inset or screen.y < global_position.y + size.y + 70.0 \
			or screen.y > vp.y - RTSCamera.PANEL_H - 32.0:
		return
	var pos := screen - global_position
	var alpha := clampf(_marker_time * 2.5, 0.0, 1.0)
	var amber := Color("ffcf70", alpha)
	var ink := Color(UITheme.INK, alpha * 0.96)
	var radius := 18.0 + 4.0 * sin(_marker_time * TAU)
	draw_arc(pos, radius, 0, TAU, 48, ink, 5.0, true)
	draw_arc(pos, radius, 0, TAU, 48, amber, 2.0, true)
	var plaque := Rect2(pos.x - width * 0.5 - 9.0, pos.y - 62.0, width + 18.0, 29.0)
	draw_rect(plaque, ink)
	draw_rect(plaque, Color(UITheme.COPPER_LIGHT, alpha), false, 1.0)
	draw_string(font, pos + Vector2(-width * 0.5, -41.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, amber)
