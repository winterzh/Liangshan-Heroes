extends RefCounted
## Campaign presentation only. Keep save strings, stage rules and action IDs intact.
const Surface = preload("res://chronicle/front/touch_surface.gd")
const Shell = preload("res://scripts/touch_shell.gd")
var swipe := Surface.new()
var compact := false

func setup(m) -> void:
	compact = Shell.phone()
	m._panel.custom_minimum_size.x = tab_width()
	m._toggle.custom_minimum_size.y = 62.0 if compact else 56.0
	m._toggle.add_theme_font_size_override("font_size", 22 if compact else 20)
	m._details.add_theme_constant_override("separation", 12)
	m._buttons.add_theme_constant_override("separation", 7)
	m._buttons.child_entered_tree.connect(_row)
	m._detail_scroll.get_v_scroll_bar().custom_minimum_size.x = 16.0
	for label in [m._story, m._objective, m._status]:
		label.add_theme_font_size_override("font_size", 20 if compact else 18)
	m._core.add_theme_font_size_override("font_size", 21 if compact else 19)
	m._title.add_theme_font_size_override("font_size", 24 if compact else 22)

func _row(node: Node) -> void:
	if not node is Button:return
	node.custom_minimum_size.y = 64.0 if compact else 56.0
	node.add_theme_font_size_override("font_size", 20 if compact else 18)
	node.focus_mode = Control.FOCUS_NONE
	node.tooltip_text = ""

func tab_width() -> float:
	return 230.0 if Localize.is_wide_locale() else 178.0

func width() -> float:
	var extra := 64.0 if Localize.is_wide_locale() else 0.0
	return (480.0 if compact else 424.0) + extra

func bottom(hud) -> float:
	var edge: float = hud.command_panel_top()
	if hud._touch_groups.visible and hud._touch_groups.position.y > 0.0:
		edge = minf(edge, hud._touch_groups.position.y)
	return edge

func input(m, event: InputEvent) -> bool:
	if not m._expanded:return false
	if not m._panel.is_visible_in_tree() or m.battle.get_tree().paused:
		swipe.reset()
		return false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		m._toggle.button_pressed = false
		return true
	# Only take gestures that began in the text or rows. Leave the native
	# toggle, other HUD panels and two-finger battlefield gestures alone.
	if swipe.finger < 0:
		if event is not InputEventScreenTouch and event is not InputEventMouseButton:return false
		if not event.pressed or not m._detail_scroll.get_global_rect().has_point(event.position):return false
		if not m.battle.touch_orders.fingers.is_empty():return false
	return swipe.handle(m._panel, event)

static func objective(source: String) -> String:
	var text := Localize.text(source)
	if not source.contains("右键"):return text
	# Translate first, then replace pointer directions in authored objectives.
	# Text typed by players never goes through this formatter.
	for old: String in POINTERS:
		if old in text:text = text.replace(old, POINTERS[old])
	return text

const POINTERS := {
	"右键":"轻点", "右鍵":"輕點", "right-click":"tap",
	"右クリック":"タップ", "우클릭":"탭", "нажмите ПКМ":"нажмите",
	"щёлкните правой кнопкой":"нажмите", "rechtsklicke":"tippe auf",
	"klickt rechts auf":"tippt auf", "haz clic derecho en":"toca"
}
