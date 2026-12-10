extends PanelContainer

var _heading: Label
var _advice: Label
var _fronts: Array[Button] = []
var _battle: Node
var _data: Array[Dictionary] = []
var _wave := -1
var _scale := -1.0
var _locale := ""


func _ready() -> void:
	name = "DefenseWaveForecast"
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
	if wave > 30:
		hide()
		return
	var scale: float = battle.enemy_count_mult()
	var locale := Localize.locale
	if _wave != wave or _scale != scale or _locale != locale:
		_battle = battle
		_data = battle.level.next_wave_forecast(scale)
		_wave = wave
		_scale = scale
		_locale = locale
		_update_text()
	if _data.is_empty():
		hide()
		return
	# The resource strip only occupies the row above this panel. Use a
	# little more horizontal space so translated front names stay legible.
	var left := minf(status.position.x, maxf(224.0, status.end.x - 720.0))
	position = Vector2(left, status.end.y + 5.0)
	size = Vector2(status.end.x - left, 0.0)
	show()


func _update_text() -> void:
	_heading.text = Localize.format_text("第 %d 波侦报", _wave)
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
			or _wave != _battle.level.presence_wave() + 1 or index >= _data.size():
		return
	_battle.center_camera_cell(_data[index].cell)
