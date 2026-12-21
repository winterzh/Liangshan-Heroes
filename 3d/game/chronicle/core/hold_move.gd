extends RefCounted
## One ordinary ground press can steer the original selection. Keep only
## the newest cursor sample, never the stream of raw OS mouse packets.
const ARM_TIME:=.18
const START_PIXELS:=7.
const STABLE_PIXELS:=3.
var anchor:=Vector2.INF
var pointer:=Vector2.INF
var last_pixel:=Vector2.INF
var destination:=Vector2.INF
var last_camera:=Transform3D.IDENTITY
var slots: Array = []
var members: Array = []
var serials:=PackedInt64Array()
var elapsed:=.0
var wait:=.0
var interval:=.0
var active:=false

func _init(pixel:Vector2, actors:Array, goal:Vector2)->void:
	anchor=pixel
	last_pixel=pixel
	pointer=pixel
	destination=goal
	members=actors.duplicate()
	serials.resize(members.size())
	# Cost scales with a full party, even though the cursor is a single point.
	interval=1./15. if members.size()<=12 else .1 if members.size()<=40 else 1./7. if members.size()<=90 else .2

func remember()->void:
	for i in members.size():serials[i]=members[i]._order_serial

func valid(b)->bool:
	if not Settings.hold_to_move or not b._desktop_picker() or b.touch_orders or b.is_armed() or b._dragging \
			or b.get_tree().paused or b.phase!=b.Phase.FIGHT or b._run_capture_input_closed() \
			or not b._gameplay_rng_issue.is_empty() or b.selection!=members:
		return false
	var vp:Viewport=b.get_viewport()
	if not vp.get_visible_rect().has_point(pointer) or vp.gui_get_hovered_control()!=null:return false
	for i in members.size():
		var u=members[i]
		if not is_instance_valid(u) or u.is_queued_for_deletion() or u.hp<=.0 or u.garrisoned \
				or not u.story_outcome.is_empty() or u._order_serial!=serials[i] or not u._queue.is_empty():
			return false
	return true

func sample(b,delta:float,finish:=false)->bool:
	if not valid(b):return false
	elapsed+=maxf(.0,delta)
	wait-=delta
	if elapsed<ARM_TIME or (wait>.000001 and not finish):return true
	var threshold:=1. if finish and active else STABLE_PIXELS if active else START_PIXELS
	# Edge-pan can move the terrain under a stationary pointer. Only an
	# intentional turn arms this behavior, never the original click.
	var camera=b.viewport_bridge
	if pointer.distance_squared_to(last_pixel)<threshold*threshold:
		if not active or not camera is Camera3D or last_camera==camera.global_transform:return true
	# Reproject the ground only. Moving the pointer across a unit, mine,
	# mission flag or friendly building must never change the action verb.
	if camera is Camera3D:
		last_camera=camera.global_transform
	var where:Vector2=b.pointer_point(pointer,false)
	var dest:Vector2=b.to_logic(where)
	if not b.valid_order_ground(pointer,dest):
		return false
	if dest.distance_squared_to(destination)<(1. if finish else 9.):return true
	if not active:
		active=true
		b._stamp_manual(members,false)
	for u in members:
		u.manual_order_t=b.MANUAL_ORDER_PROTECT
		u.manual_order_active=true
	b._issue_ground_order(members,dest,false,null,null,false,slots)
	remember()
	destination=dest
	last_pixel=pointer
	wait=interval
	# A stationary, quiet receipt while dragging, then one final release pulse.
	b._mark_order(where)
	b._click_fx_t=.29 if finish else .26
	return true

func accept(b,event:InputEvent)->bool:
	if event is InputEventMouse:
		if event.device==InputEvent.DEVICE_ID_EMULATION or event.alt_pressed or event.shift_pressed or event.ctrl_pressed or event.meta_pressed:
			return false
		pointer=event.position
		if event is InputEventMouseMotion:
			return (event.button_mask&MOUSE_BUTTON_MASK_RIGHT)!=0
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed and not event.canceled:
				sample(b,.0,true)
			return false
	elif event is InputEventKey:
		if event.pressed and not event.echo:return false
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:return false
	return true
