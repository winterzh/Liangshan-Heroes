extends "res://chronicle/front/page.gd"
## Modal touch sheets capture their own taps, including a system Back event.
const Surface = preload("res://chronicle/front/touch_surface.gd")
var gestures := Surface.new()
var finished := false

func _ready() -> void:
	touch_ui = true
	touch_phone = Touch.phone()
	current = "dialog"
	locale = get_node_or_null("/root/Localize")
	process_mode = Node.PROCESS_MODE_ALWAYS
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	z_index = 10
	mouse_force_pass_scroll_events = false
	super()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("041316ec"))

func _activate(click: Callable) -> void:
	if not finished and is_visible_in_tree():click.call()

func _close() -> void:
	if finished:return
	finished = true
	gestures.reset()
	hide()
	queue_free()

func _input(event: InputEvent) -> void:
	if finished or not is_visible_in_tree():return
	# Applying an edited wave number replaces its owning page synchronously.
	var viewport := get_viewport()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		viewport.set_input_as_handled()
		_close()
	elif gestures.handle(self,event) or event is InputEventScreenTouch or event is InputEventScreenDrag:
		viewport.set_input_as_handled()
