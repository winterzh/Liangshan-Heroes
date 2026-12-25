extends PanelContainer

const Tally = preload("res://chronicle/interface/tally90.gd")
const SHORT_ROUTE := {"山前大路":"山前道", "鸭嘴滩":"鸭嘴", "金沙滩":"金沙"}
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
	var panel_style := Tally.band()
	panel_style.content_margin_left = 16
	panel_style.content_margin_right = 8
	panel_style.content_margin_top = 5
	panel_style.content_margin_bottom = 5
	add_theme_stylebox_override("panel", panel_style)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	_heading = Label.new()
	_heading.add_theme_font_size_override("font_size", 16)
	_heading.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	row.add_child(_heading)
	for i in range(3):
		var button := Button.new()
		button.name = "Front%d" % i
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(133,32)
		button.add_theme_font_size_override("font_size", 16)
		Tally.tile(button)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_locate.bind(i))
		row.add_child(button)
		_fronts.append(button)
	_advice = Label.new()
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_advice.add_theme_font_size_override("font_size", 16)
	_advice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	var count := 0
	for button in _fronts:
		count+=int(button.visible)
	if count==0:
		hide()
		return
	var vp := get_viewport_rect().size
	var width_per_front := 173. if Localize.is_wide_locale() else 132.
	var panel_width := _heading.get_combined_minimum_size().x+32.+count*(width_per_front+10.)
	if _advice.visible:
		panel_width = maxf(panel_width,624.)
	panel_width = minf(vp.x-252.,panel_width)
	_advice.size.x = maxf(1.,panel_width-26.)
	var left := clampf(status.get_center().x-panel_width*.5,132.,vp.x-panel_width-120.)
	position = Vector2(roundf(left),status.end.y+5.)
	size = Vector2(panel_width, 0.0)
	show()


func _update_text() -> void:
	_heading.text = Localize.format_text("第 %d 波侦报", _wave)
	var advice := ""
	match _wave if _battle.level.id()=="skirmish" and not _battle.options.get("defense_random",false) else -1:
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
		var elite := false
		for key in front.groups:
			var count: int = front.groups[key]
			var definition:Dictionary = _battle._defs.get(key,{})
			var unit_name := Localize.text(String(definition.get("name",key)))
			if definition.get("hero",false):elite=true
			total += count
			detail.append("%s ×%d" % [unit_name, count])
		var lane:=Localize.text(front.name)
		var badge:="◆ " if elite else ""
		var prefix:=badge+str(total)+" · "
		var caption:=badge+lane+" · "+str(total)
		var font:=button.get_theme_font("font")
		var pt:=button.get_theme_font_size("font_size")
		var wide:=Localize.is_wide_locale()
		var budget:=(173. if wide else 132.)-button.get_theme_stylebox("normal").get_minimum_size().x
		if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>budget:
			var brief:=Localize.text(SHORT_ROUTE.get(front.name,front.name))
			caption=badge+brief+" · "+str(total)
			# 在特殊字体或第三方语言包中，优先保留精锐标记和来敌人数。
			if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>budget:
				caption=prefix+brief
		button.text=caption
		detail.push_front(badge+lane+" · "+str(total))
		button.add_theme_color_override("font_color",UITheme.WARNING if elite else UITheme.PAPER)
		button.tooltip_text = "\n".join(detail)


func _locate(index: int) -> void:
	if not is_instance_valid(_battle) or _battle.phase != _battle.Phase.FIGHT \
			or _battle._run_capture_input_closed() or get_tree().paused \
			or not is_visible_in_tree() or _wave != _battle.level.presence_wave() + 1 \
			or index < 0 or index >= _data.size() or _data[index].groups.is_empty():
		return
	_battle.camera.hold_manual_view()
	_battle.center_camera_cell(_data[index].get("entrance",_data[index].cell))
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


# Show only the announced entrance, even if it is in fog. Draw in SagaHUD space
# so the cue never changes visibility or intercepts the player's next order.
func _draw() -> void:
	if _marker_lane < 0 or not is_instance_valid(_battle):
		return
	var front := _data[_marker_lane]
	var world: Vector2 = _battle.map.cell_to_world(front.get("entrance",front.cell))
	var screen: Vector2 = _battle.view_point(world,.85)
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
