extends HBoxContainer
## An optional inline summary between Back and Launch. Keep the original launch
## focus; selecting a tactic closes just the picker, never dispatches the army.
const Support := preload("res://scripts/campaign_support.gd")
var chosen := ""
var manual := false
var _choices: Array[String] = []
var _parent: Control
var _overlay: ColorRect
var _name: Label
var _reason: Label
var _detail: Label
var _options: Array[Button] = []
var _change: Button


func setup(parent_panel: Control, level_id: String) -> void:
	_choices = Support.available(level_id)
	if _choices.is_empty():
		hide()
		return
	name = "TacticSummary"
	_parent = parent_panel
	chosen = Support.preferred(level_id)
	custom_minimum_size = Vector2(611 if Localize.is_wide_locale() else 502, 46)
	add_theme_constant_override("separation", 12)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 1)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(lines)
	_name = Label.new()
	_name.name = "SelectedTactic"
	_name.add_theme_font_size_override("font_size", 15)
	_name.add_theme_color_override("font_color", Color("a9c98e"))
	lines.add_child(_name)
	_reason = Label.new()
	_reason.name = "TacticReason"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.add_theme_font_size_override("font_size", 13)
	_reason.add_theme_color_override("font_color", UITheme.PAPER)
	lines.add_child(_reason)
	_render()
	if _choices.size() == 1: return
	_change = Button.new()
	_change.name = "ChangeTactic"
	Localize.bind_text(_change, "更换支援")
	_change.custom_minimum_size = Vector2(92, 38)
	_change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_change.pressed.connect(open)
	add_child(_change)


func _render() -> void:
	Localize.bind_text(_name, Support.LABELS[chosen][0])
	Localize.bind_text(_reason, Support.LABELS[chosen][1])


func is_open() -> bool:
	return is_instance_valid(_overlay) and _overlay.visible


func open() -> void:
	if is_open() or _parent._launching: return
	var overlay := ColorRect.new()
	_overlay = overlay
	overlay.name = "TacticOptions"
	overlay.color = Color(0.03, 0.024, 0.017, 0.97)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parent.add_child(overlay)
	_parent.get_node("BriefingScroll").hide()
	get_parent().hide()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UITheme.INK_SOFT, 1)
	style.border_color = UITheme.COPPER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = 650
	rows.add_theme_constant_override("separation", 12)
	card.add_child(rows)
	var title := Label.new()
	Localize.bind_text(title, "本役支援 · 任选一项")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	title.add_theme_font_size_override("font_size", 23)
	rows.add_child(title)
	rows.add_child(HSeparator.new())
	_options.clear()
	for key in _choices:
		var btn := Button.new()
		btn.name = "Tactic_" + key
		btn.custom_minimum_size.y = 42
		btn.add_theme_font_size_override("font_size", 17)
		Localize.bind_text(btn, Support.LABELS[key][0], &"text", "   ◆" if key == chosen else "")
		var focus := StyleBoxFlat.new()
		focus.bg_color = Color(UITheme.COPPER_LIGHT, 0.14)
		focus.border_color = UITheme.COPPER_LIGHT
		focus.set_border_width_all(2)
		focus.set_corner_radius_all(3)
		btn.add_theme_stylebox_override("focus", focus)
		if key == chosen:
			btn.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
		btn.focus_entered.connect(_preview.bind(key))
		btn.mouse_entered.connect(_preview.bind(key))
		btn.pressed.connect(_pick.bind(key))
		rows.add_child(btn)
		_options.append(btn)
	_detail = Label.new()
	_detail.name = "TacticDetail"
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 55
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail.add_theme_font_size_override("font_size", 16)
	_detail.add_theme_color_override("font_color", UITheme.PAPER)
	rows.add_child(_detail)
	var back := Button.new()
	back.name = "TacticCancel"
	Localize.bind_text(back, "返回简报")
	back.pressed.connect(close)
	rows.add_child(back)
	_options[_choices.find(chosen)].grab_focus()
	_preview(chosen)


func _preview(key: String) -> void:
	if is_instance_valid(_detail): Localize.bind_text(_detail, Support.LABELS[key][1])


func _pick(key: String) -> void:
	if not is_open(): return
	chosen = key
	manual = true
	_render()
	close()


func close() -> void:
	if not is_open(): return
	_overlay.hide()
	_overlay.queue_free()
	_overlay = null
	_options.clear()
	_parent.get_node("BriefingScroll").show()
	get_parent().show()
	_parent._wait_accept_release = _parent._is_accept_key_held()
	_parent._launch_btn.grab_focus()
