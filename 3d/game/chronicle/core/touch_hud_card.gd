extends RefCounted
## GUI receives the emulated left button for the primary finger. Do not also
## consume raw ScreenTouch here. The battlefield owns gestures that start there.

const HOLD_MS := 400
const DRAG_PX := 24.0


static func held(source) -> void:
	if not source._held or source._aiming or source._touch_dragging or source._tip_shown:
		return
	if Time.get_ticks_msec() - source._press_ms >= HOLD_MS:
		source._tip_shown = true
		source._on_hover_in()


static func cancel(source) -> void:
	if source._aiming and is_instance_valid(source.hud) and is_instance_valid(source.hud.minimap):
		source.hud.minimap.preview_drag()
	if source._tip_shown and is_instance_valid(source.hud):
		source.hud.hide_skill_tip(source)
	source._held = false
	source._tip_shown = false
	source._aiming = false
	source._touch_dragging = false


static func _over_field(h, point: Vector2) -> bool:
	var size: Vector2 = h.get_viewport().get_visible_rect().size
	var safe: Vector4 = h._logical_safe_insets()
	if point.x < safe.x or point.x >= size.x - safe.z or point.y < safe.y or point.y >= h.command_panel_top():
		return false
	if is_instance_valid(h.defense_watch) and h.defense_watch.covers_touch(point):
		return false
	# During capture gui_get_hovered_control can still be the original card.
	# Test the actual destination, including non-blocking parent containers.
	for node in h.get_children():
		if not node is Control or not node.is_visible_in_tree():
			continue
		if node.mouse_filter == Control.MOUSE_FILTER_IGNORE and node not in [h._skill_rail, h._touch_actions, h._touch_groups, h._hero_bar, h._mobile.pager]:
			continue
		if node.get_global_rect().has_point(point):
			return false
	return true


static func _owns_aim(source, skill: bool) -> bool:
	var b = source.hud.battle
	if skill:
		return b._ability_armed != "" and b._ability_caster == source.hero and b._ability_slot == source.slot
	var key := String(source.spec.get("key", ""))
	if key.is_empty():
		return false
	# build_menu() supplies the original key and price, omitting its default kind.
	var kind := String(source.spec.get("kind", "build"))
	return (kind == "build" and b._build_armed == key) or (kind == "trap" and b._trap_armed == key)


static func interrupt(source, skill: bool) -> void:
	# A system interruption while dragging is not a normal release. Only
	# disarm the target acquired by this gesture. An earlier tap stays armed.
	if source._aiming and is_instance_valid(source.hud) and is_instance_valid(source.hud.battle):
		var b = source.hud.battle
		if not b._run_capture_input_closed() and _owns_aim(source, skill):
			b.cancel_armed()
	cancel(source)


static func _begin(source, skill: bool) -> void:
	if skill:
		if not source._can_aim_cast():
			return
		source.hud.battle.cast_ability(source.hero, source.slot, true)
	else:
		if source.spec.get("kind", "build") not in ["build", "trap"]:
			return
		source._execute()
	source._aiming = _owns_aim(source, skill)


static func _update(source, global_position: Vector2, skill: bool, release: bool) -> void:
	var h = source.hud
	var b = h.battle
	if skill and is_instance_valid(h.minimap):
		if h.minimap.contains_pixel(global_position):
			if not source._aiming:_begin(source,true)
			if source._aiming and _owns_aim(source,true):
				if is_instance_valid(b.overlay):
					b.overlay.pointer=global_position
					b.overlay.queue_redraw()
				if release:
					h.minimap.cast_pixel(global_position)
				else:
					h.minimap.preview_drag(global_position)
			return
		h.minimap.preview_drag()
	if not _over_field(h, global_position):
		if release and source._aiming and _owns_aim(source, skill):
			b.cancel_armed()
		return
	if not source._aiming:
		_begin(source, skill)
	if not source._aiming or not _owns_aim(source, skill):
		return
	var snap: bool = skill and b.ability_def(b._ability_armed).get("target", "point") == "unit"
	var point: Vector2 = b.pointer_point(global_position, snap)
	b._drag_cur = point
	if is_instance_valid(b.overlay):
		b.overlay.pointer = global_position
		b.overlay.queue_redraw()
	if not release:
		return
	if skill:
		b._cast_armed_at(point)
	elif source.spec.get("kind", "build") == "build":
		b._try_place_building(point)
	else:
		b._try_place_trap(point)


static func input(source, event: InputEvent, skill: bool) -> void:
	var left: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not left and not (event is InputEventMouseMotion and source._held):
		return
	source.accept_event()
	var h = source.hud
	if not is_instance_valid(h.battle) or h.get_tree().paused or h._intro_root.visible or h._end_root.visible \
			or h.battle._run_capture_input_closed() or (left and event.canceled):
		interrupt(source, skill)
		return
	if left and event.pressed:
		interrupt(source, skill)
		source._held = true
		source._press_ms = Time.get_ticks_msec()
		source._press_pos = event.position
		return
	if not source._held:
		return
	# Holding a targeted skill must not switch the selection or cancel a queued
	# cast just to read its description. Arm on a deliberate drag or a short tap.
	held(source)
	if source._tip_shown:
		if left:
			cancel(source)
		return
	var outside := not Rect2(Vector2.ZERO, source.size).grow(4.0).has_point(event.position)
	if outside and source._press_pos.distance_to(event.position) > DRAG_PX:
		source._touch_dragging = true
	if source._touch_dragging:
		_update(source, event.global_position, skill, left)
	elif left and not outside:
		if skill:
			source._execute(source._press_pos)
		else:
			source._execute()
	if left:
		cancel(source)
