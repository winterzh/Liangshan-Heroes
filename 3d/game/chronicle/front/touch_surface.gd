extends RefCounted
## Keep a swipe on the row where it started. A new page under the finger never
## receives the release. Text fields keep Godot's native Android keyboard/IME.
const SLOP := 13.
var finger := -1
var second := -1
var origin := Vector2.ZERO
var point := Vector2.ZERO
var other := Vector2.ZERO
var button: Button
var slider: HSlider
var amount: SpinBox
var text_box: Control
var scroll: ScrollContainer
var model: Control
var scrub: Control
var scrub_live := false
var scroll_start := 0.
var slider_start := 0.
var velocity := 0.
var residue := 0.
var dragged := false
var marked := false
var last_usec := 0
var last_release := 0

func reset() -> void:
	_mark(false)
	if scrub_live:_scrub("end",point)
	scrub_live = false
	scrub = null
	button = null
	slider = null
	amount = null
	text_box = null
	model = null
	scroll = null
	finger = -1
	second = -1
	velocity = 0.
	residue = 0.

func _inside(c: Control, p: Vector2) -> bool:
	var local := c.get_global_transform_with_canvas().affine_inverse() * p
	return Rect2(Vector2.ZERO,c.size).has_point(local)

func _target(c: Control, p: Vector2) -> Control:
	if not c.visible:return null
	var inside := _inside(c,p)
	if not inside and c.clip_contents:return null
	if inside and (c.has_meta("touch_model") or c.has_meta("touch_scrub")):return c
	if inside and (c is LineEdit or c is TextEdit or c is SpinBox):return c
	for i in range(c.get_child_count()-1,-1,-1):
		var child := c.get_child(i)
		if child is Control:
			var found := _target(child,p)
			if found:return found
	if inside and (c is ScrollContainer or
			((c is Button or c is HSlider) and c.mouse_filter!=Control.MOUSE_FILTER_IGNORE)):
		return c
	return null

func _mark(on: bool) -> void:
	if marked==on:return
	marked = on
	if is_instance_valid(button):
		button.set_meta("touch_held",on)
		button.queue_redraw()

func _slide(pos: Vector2) -> void:
	if not is_instance_valid(slider) or not slider.editable:return
	var local := slider.get_global_transform_with_canvas().affine_inverse() * pos
	var ratio := clampf((local.x-12.)/maxf(1.,slider.size.x-24.),0.,1.)
	if slider.is_layout_rtl():ratio = 1.-ratio
	slider.ratio = ratio

func _scrub(phase: String, pos: Vector2) -> void:
	if not is_instance_valid(scrub) or not scrub.is_visible_in_tree():return
	var local := scrub.get_global_transform_with_canvas().affine_inverse()*pos
	scrub.get_meta("touch_scrub").call(phase,local)

func _start(page: Control, event: InputEventScreenTouch) -> bool:
	reset()
	var hit := _target(page,event.position)
	if not hit or ((hit is LineEdit or hit is TextEdit) and not hit.has_meta("touch_text")) or (hit is SpinBox and not hit.has_meta("touch_number")):
		last_release = 0
		return false
	if hit.has_meta("touch_model"):
		model = hit
	elif hit.has_meta("touch_scrub"):
		scrub = hit
	elif hit is SpinBox and hit.editable:
		amount = hit
	elif hit.has_meta("touch_text") and hit.editable:
		text_box = hit
	elif hit is HSlider:
		slider = hit
		slider_start = slider.value
	elif hit is Button and not hit.disabled:
		button = hit
	var holder: Node = hit
	while holder!=null and holder!=page:
		if holder is ScrollContainer:
			scroll = holder
			scroll_start = scroll.scroll_vertical
			break
		holder = holder.get_parent()
	if not (button or model or slider or scroll or amount or scrub or text_box):
		return false
	var focused := page.get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		focused.release_focus()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()
	finger = event.index
	origin = event.position
	point = origin
	last_usec = Time.get_ticks_usec()
	dragged = false
	_mark(true)
	if is_instance_valid(slider):
		slider.drag_started.emit()
		_slide(point)
	if is_instance_valid(scrub) and not scroll:
		scrub_live = true
		_scrub("begin",point)
	return true

func _move(pos: Vector2) -> void:
	var now := Time.get_ticks_usec()
	var dt := clampf((now-last_usec)*.000001,.004,.16)
	last_usec = now
	var step := pos-point
	point = pos
	if (point-origin).length_squared()>=SLOP*SLOP:
		dragged = true
	if is_instance_valid(scrub):
		if not scrub_live and dragged:
			if absf(point.x-origin.x)>absf(point.y-origin.y):
				scrub_live = true
				_scrub("begin",origin)
			else:
				scrub = null
		if scrub_live:
			_scrub("drag",point)
			return
	if is_instance_valid(model):
		if second>=0:
			var before := maxf(24.,(point-step).distance_to(other))
			var after := maxf(24.,point.distance_to(other))
			model.get_meta("touch_model").call(Vector2.ZERO,clampf(after/before,.72,1.38))
		else:
			model.get_meta("touch_model").call(step,1.)
	elif is_instance_valid(slider):
		_slide(point)
	elif is_instance_valid(scroll) and dragged:
		_mark(false)
		var factor := maxf(.1,scroll.get_global_transform_with_canvas().y.length())
		scroll.scroll_vertical = roundi(scroll_start-(point.y-origin.y)/factor)
		velocity = lerpf(velocity,clampf(-step.y/dt/factor,-2250.,2250.),.5)
	elif is_instance_valid(button):
		_mark(_inside(button,point))

func _end(event: InputEventScreenTouch) -> void:
	var now := Time.get_ticks_usec()
	if is_instance_valid(scrub) and not scrub_live and not dragged and not event.canceled:
		scrub_live = true
		_scrub("begin",point)
	var tap: bool = is_instance_valid(button) and not event.canceled and not button.disabled and \
			button.is_visible_in_tree() and _inside(button,event.position)
	var entry := amount
	var field := text_box
	var edit_text: bool = is_instance_valid(field) and not event.canceled and not dragged and \
			field.is_visible_in_tree() and _inside(field,event.position) and origin.distance_to(event.position)<SLOP
	var edit_number: bool = is_instance_valid(entry) and not event.canceled and not dragged and entry.editable and \
			entry.is_visible_in_tree() and _inside(entry,event.position) and origin.distance_to(event.position)<SLOP
	if is_instance_valid(scroll):
		tap = tap and not dragged and _inside(scroll,event.position) and origin.distance_to(event.position)<SLOP
	var chosen := button
	var changed := slider
	var was := slider_start
	var coast := scroll
	var speed := velocity if not event.canceled and dragged and now-last_usec<90000 else 0.
	reset()
	last_release = now
	if absf(speed)>140. and is_instance_valid(coast):
		scroll = coast
		velocity = speed
	if is_instance_valid(changed):
		changed.drag_ended.emit(not is_equal_approx(was,changed.value))
	elif edit_number:
		entry.get_meta("touch_number").call()
	elif edit_text:
		field.get_meta("touch_text").call()
	elif tap:
		chosen.pressed.emit()

func handle(page: Control, event: InputEvent) -> bool:
	# Some Android backends also dispatch a synthesized mouse event after
	# the finger event. Only suppress the copy of a gesture we own.
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.pressed and finger<0:
			var hit := _target(page,event.position)
			if not hit:return false
			if hit is LineEdit or hit is TextEdit:return hit.has_meta("touch_text")
			if hit is SpinBox:return hit.has_meta("touch_number")
			return true
		return finger>=0 or (last_release!=0 and Time.get_ticks_usec()-last_release<90000)
	if event is InputEventScreenTouch:
		if finger<0:return _start(page,event) if event.pressed else false
		if event.index==finger:
			if not event.pressed:_end(event)
		elif event.pressed and second<0 and is_instance_valid(model) and _inside(model,event.position):
			second = event.index
			other = event.position
		elif not event.pressed and event.index==second:
			second = -1
		return true
	if event is InputEventScreenDrag and finger>=0:
		if event.index==finger:_move(event.position)
		elif event.index==second and is_instance_valid(model):
			var before := maxf(24.,point.distance_to(other))
			other = event.position
			var after := maxf(24.,point.distance_to(other))
			model.get_meta("touch_model").call(Vector2.ZERO,clampf(after/before,.72,1.38))
		return true
	return false

func coast(dt: float) -> void:
	if finger>=0 or absf(velocity)<18. or not is_instance_valid(scroll) or not scroll.is_visible_in_tree():return
	var move := velocity*minf(dt,.05)+residue
	var offset := roundi(move)
	residue = move-offset
	var old := scroll.scroll_vertical
	scroll.scroll_vertical += offset
	velocity = velocity*exp(-7.5*dt) if offset==0 or scroll.scroll_vertical!=old else 0.
