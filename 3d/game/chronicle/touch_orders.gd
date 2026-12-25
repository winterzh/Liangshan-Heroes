extends RefCounted
## Battle touches start only after GUI has declined the press. Track by index,
## not by finger zero: tablets may start a gesture while the other hand is on UI.
const Touch=preload("res://scripts/touch_shell.gd")
enum Mode { WAIT, PAN, BOX, AIM, LINE, PINCH, CONSUMED }
const HOLD_MS:=350
const TAP_MS:=360
const DRAG:=12.
var b:SagaBattle
var fingers:={}
var mode:=Mode.WAIT
var anchor:=Vector2.ZERO
var pointer:=Vector2.INF
var current:=-1
var since:=0
var _last_stamp:=-1000
var _last_id:=-1
var _last_pixel:=Vector2.ZERO
var _armed:=""
var _owner:=0
var _story_down:=""
var _ignore_emulated:=false

func _init(battle:SagaBattle)->void:
	b=battle
	b._touch_mode=true
	b._allow_touch=true

func _ground()->bool:
	return not b.sealed and not b.get_tree().paused and b.phase in [b.Phase.DEPLOY,b.Phase.FIGHT] \
		and is_instance_valid(b.viewport_bridge) and not b._run_capture_input_closed() and b._gameplay_rng_issue.is_empty()

func _cursor(at:Vector2)->void:
	pointer=at
	b.overlay.pointer=at
	b._drag_cur=b.pointer_point(at)
	b.overlay.queue_redraw()

func _clear()->void:
	b._dragging=false
	b._panning=false
	b._box_mode=false
	if mode==Mode.LINE and b.level.has_method("cancel_hook_line"):b.level.cancel_hook_line()

func reset()->void:
	if not fingers.is_empty():_clear()
	mode=Mode.WAIT
	current=-1
	fingers.clear()
	pointer=Vector2.INF
	_last_stamp=-1000
	_armed=""
	_owner=0
	_ignore_emulated=false
	if b.overlay:b.overlay.pointer=Vector2.INF

func cancel_order()->void:
	if not fingers.is_empty():
		_clear()
		mode=Mode.CONSUMED

func _arm_key()->String:
	return str([b._ability_armed,b._item_armed,b._build_armed,b._trap_armed,b._field_order_armed,
		b._amove_armed,b._patrol_armed,b._repair_armed,b._garrison_armed])

func _owner_id()->int:
	return b._active.entity_id if is_instance_valid(b._active) else 0

func start(event:InputEventScreenTouch)->bool:
	if not event.pressed or event.canceled or not _ground():return false
	if not fingers.is_empty():return _add(event)
	if b._dragging:return false
	if not b._touch_mode:
		b._touch_mode=true
		b.camera.touch_mode=true
		b.hud.set_touch_ui(true)
	current=event.index
	fingers[current]=event.position
	anchor=event.position
	since=Time.get_ticks_msec()
	mode=Mode.WAIT
	_armed=""
	_owner=_owner_id()
	_story_down=""
	_ignore_emulated=true
	_cursor(anchor)
	b._drag_from=b._drag_cur
	b._dragging=true
	b._box_mode=false
	b._panning=false
	b.camera.hold_manual_view()
	if b.phase==b.Phase.FIGHT:
		if b.is_armed():
			_armed=_arm_key()
			mode=Mode.AIM
		else:
			if b.mission and b.viewport_bridge.has_method("story_press"):
				_story_down=b.viewport_bridge.story_press(anchor,b.selection.is_empty() and not b.viewport_bridge.pick_actor(anchor))
			if b.level.has_method("begin_armed_hook_line") and not _story_down.ends_with("/do/" + b.level.HOOK_FORMATION_BUTTON):
				if b.level.begin_armed_hook_line(b,b._drag_from):
					_story_down=""
					mode=Mode.LINE
	return true

func _add(event:InputEventScreenTouch)->bool:
	if fingers.has(event.index):return true
	fingers[event.index]=event.position
	_clear()
	_last_stamp=-1000
	mode=Mode.PINCH
	return true

func _pinch(id:int,at:Vector2)->void:
	if fingers.size()!=2:
		fingers[id]=at
		return
	var ids:=fingers.keys()
	var other:Vector2=fingers[ids[0] if ids[1]==id else ids[1]]
	var before:Vector2=fingers[id]
	fingers[id]=at
	var a:=before.distance_to(other)
	var z:=at.distance_to(other)
	if minf(a,z)<32.:return
	# Translation invalidates an earlier zoom anchor. Pick the new anchor last.
	b.viewport_bridge.pan_fingers((at-before)*.5)
	if absf(z-a)>.05:
		b.viewport_bridge.zoom_about((at+other)*.5,clampf(log(z/a),-.45,.45)/.161)
	b.overlay.pointer=(at+other)*.5

func _shift(at:Vector2)->void:
	var previous:=pointer
	if at.is_equal_approx(previous):return
	if mode==Mode.WAIT and anchor.distance_to(at)>=DRAG:
		mode=Mode.PAN
		b._panning=true
		_last_stamp=-1000
		previous=anchor
	if mode==Mode.PAN:
		b.viewport_bridge.pan_fingers(at-previous)
	elif mode==Mode.LINE:
		b.level._track_hook_line(b,at)
	_cursor(at)

func motion_or_end(event:InputEvent)->bool:
	# A press from a real mouse still belongs to the desktop path.
	if event is InputEventMouse:
		if event.device!=InputEvent.DEVICE_ID_EMULATION:return false
		if event is InputEventMouseButton and event.pressed and fingers.is_empty():_ignore_emulated=false
		return _ignore_emulated
	if fingers.is_empty():return false
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		cancel_order()
		return false
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):return false
	if not _ground():
		reset()
		return false
	if event is InputEventScreenTouch and event.pressed and not event.canceled:return _add(event)
	if not fingers.has(event.index):return false
	if event is InputEventScreenDrag:
		if mode==Mode.PINCH:_pinch(event.index,event.position)
		elif event.index==current and mode!=Mode.CONSUMED:
			fingers[event.index]=event.position
			_shift(event.position)
		return true
	fingers.erase(event.index)
	# Both pinch fingers must be up before any tap can be committed.
	if event.canceled or mode in [Mode.PINCH,Mode.CONSUMED] or event.index!=current:
		_clear()
		mode=Mode.CONSUMED
	elif b.phase==b.Phase.FIGHT:
		_shift(event.position)
		_lift(event.position)
		_clear()
	else:_clear()
	if fingers.is_empty():
		current=-1
		mode=Mode.WAIT
		pointer=Vector2.INF
		b.overlay.pointer=Vector2.INF
	return true

func _hold()->void:
	if mode!=Mode.WAIT or b.phase!=b.Phase.FIGHT or b.is_armed() or anchor.distance_to(pointer)>=DRAG:return
	var hit:SagaUnit=b.viewport_bridge.pick_actor(anchor)
	if is_instance_valid(hit) and hit.is_building and hit.faction==SagaUnit.FACTION_LIANG and not hit.is_constructing \
			and hit.garrison_cap>hit.passengers.size() and not b._selected_movers().is_empty():
		b._order_garrison_at(b.to_screen(hit.position),false,true,hit)
		_clear()
		mode=Mode.CONSUMED
		return
	mode=Mode.BOX
	b._box_mode=true
	_last_stamp=-1000
	Sfx.play("click")

func tick(dt:float)->void:
	if fingers.is_empty():return
	if not _ground():
		reset()
		return
	if mode==Mode.WAIT and Time.get_ticks_msec()-since>=HOLD_MS:_hold()
	if mode!=Mode.AIM or not b.is_armed():return
	if b._ability_armed=="" and b._item_armed=="" and b._build_armed=="" and b._trap_armed=="":return
	var vp:=b.get_viewport()
	var size:=vp.get_visible_rect().size
	var pad:=Touch.safe(vp)
	var edge:=58.
	var dir:=Vector2.ZERO
	var bottom:=minf(size.y-pad.w,b.hud.command_panel_top())
	if pointer.x<pad.x+edge:dir.x=-1.
	elif pointer.x>size.x-pad.z-edge:dir.x=1.
	if pointer.y<pad.y+edge:dir.y=-1.
	elif pointer.y>bottom-edge and pointer.y<bottom:dir.y=1.
	if not dir.is_zero_approx():
		b.viewport_bridge.pan_fingers(-dir.normalized()*minf(dt,.08)*535.)
		_cursor(pointer)

func _lift(at:Vector2)->void:
	if mode==Mode.PAN:return
	var area:=b.get_viewport_rect()
	if mode==Mode.LINE:
		var up:=InputEventMouseButton.new()
		up.button_index=MOUSE_BUTTON_LEFT
		up.position=at
		b.level.continue_hook_line(b,up)
		return
	if mode==Mode.BOX:
		var bound:=Vector2(area.size.x,b.hud.command_panel_top())
		var tip:=at.clamp(Vector2.ZERO,bound)
		if anchor.distance_to(tip)>=8.:b._box_select(Rect2(anchor,tip-anchor).abs(),false,true)
		return
	if not area.has_point(at) or at.y>=b.hud.command_panel_top():return
	if _owner!=_owner_id():return
	var aimed:=mode==Mode.AIM
	if aimed and not preload("res://chronicle/core/touch_hud_card.gd")._over_field(b.hud,at):return
	if b.is_armed()!=aimed or (aimed and _arm_key()!=_armed):return
	var snap:=b._build_armed=="" and b._trap_armed=="" and not b._patrol_armed and b._field_order_armed!="move"
	var hit:SagaUnit=b.viewport_bridge.pick_actor(at) if snap else null
	var point:=b.to_screen(hit.position) if hit else b.pointer_point(at)
	b._dragging=false
	if aimed:
		_last_stamp=-1000
		if b._build_armed!="":b._try_place_building(point)
		elif b._trap_armed!="":b._try_place_trap(point)
		elif b._ability_armed!="":b._cast_armed_at(point)
		elif b._item_armed!="":b._cast_item_armed_at(point)
		elif b._repair_armed:
			b._order_repair_at(point,false,true,hit)
			b._disarm_repair()
		elif b._garrison_armed:
			b._order_garrison_at(point,false,true,hit)
			b._disarm_garrison()
		elif b._field_order_armed=="follow" and hit and hit.key=="siege_ram" and b.level.has_method("try_ram_escort") \
				and b.level.try_ram_escort(b,point,b._selected_movers(),hit):
			b._mark_order(point,"follow")
			b._order_sound(false,"follow")
			b.cancel_armed()
		else:b.confirm_armed_march(point,false)
		return
	if not _story_down.is_empty():
		_last_stamp=-1000
		b.viewport_bridge.story_release(at,_story_down)
		return
	_tap(at,point,hit)

func _tap(at:Vector2,point:Vector2,hit:SagaUnit)->void:
	var ally:=is_instance_valid(hit) and hit.faction==SagaUnit.FACTION_LIANG and not hit.is_resource and hit.story_outcome==""
	var team:=b._selected_movers()
	var now:=Time.get_ticks_msec()
	var repeat:=ally and not hit.is_building and _last_id==hit.entity_id and now-_last_stamp<TAP_MS and _last_pixel.distance_to(at)<56.
	_last_stamp=-1000
	# Physical 3D pennants extend above the interaction tile. Honour their screen
	# handle first if the selected party can act, without stealing another ally.
	if b.mission and not team.is_empty() and (not ally or hit.is_captive or hit in b.selection):
		var goal:Vector2=b.mission.clicked_pennant_target(team,point,at)
		if goal.is_finite():
			b._issue_context_order(point,false,true,null,false,at,true,hit)
			return
	if repeat:
		b._select_all_type(hit,false)
		return
	if ally:
		if hit.is_constructing and team.any(func(unit):return unit.is_worker):
			b._issue_context_order(point,false,false,null,false,at,true,hit)
			return
		_last_id=hit.entity_id
		_last_stamp=now
		_last_pixel=at
		b._tap_command(point,false,hit)
	elif not b.selection.is_empty():
		var resource:=hit if hit and hit.is_resource else null
		b._issue_context_order(point,false,false,resource,false,at,true,hit)
	elif hit and hit.faction==SagaUnit.FACTION_GUAN and not hit.is_resource and hit.story_outcome=="":
		b._set_inspect(hit)
	elif is_instance_valid(b._inspect_unit):
		b._set_selection([])

func box()->Rect2:
	if mode!=Mode.BOX:return Rect2()
	var bound:=Vector2(b.get_viewport_rect().size.x,b.hud.command_panel_top())
	return Rect2(anchor,pointer.clamp(Vector2.ZERO,bound)-anchor).abs()
