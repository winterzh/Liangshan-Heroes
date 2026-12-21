extends RefCounted
## Map gestures own the raw screen events only inside the chart. Buttons,
## scroll panes and physical mice continue to use Godot's ordinary GUI path.
const SLOP_SQUARED:=81.
const MIN_SPAN:=12.
var fingers:={}
var _phase:=""
var _first:=Vector2.ZERO
var _last:=Vector2.ZERO
var _double:=false
var _span:=0.
var _pixels:=0.
var _world:=Vector2.ZERO

func active()->bool:
	return not fingers.is_empty()

func navigating()->bool:
	return _phase in ["pan","pinch","locked"]

func reset()->bool:
	var had_input:=active()
	fingers.clear()
	_phase=""
	return had_input

func route(chart,event:InputEvent)->bool:
	if event is InputEventMouse:
		return event.device==InputEvent.DEVICE_ID_EMULATION
	if event is InputEventScreenTouch:
		if event.canceled:
			chart.cancel()
		elif event.pressed:
			_press(chart,event)
		elif fingers.has(event.index):
			_release(chart,event)
		return true
	if event is InputEventScreenDrag:
		if fingers.has(event.index):_move(chart,event.index,event.position)
		return true
	return false

func _press(c,event:InputEventScreenTouch)->void:
	if fingers.has(event.index):c.cancel()
	fingers[event.index]=event.position
	if fingers.size()==1:
		c.grab_focus()
		c._point(event.position)
		_first=event.position
		_last=_first
		_double=event.double_tap
		_phase="tap"
		if c.touch_pan or not c.atlas.contains(c.hover):
			_phase="pan"
		elif c.tool=="terrain" and c.brush in ["pen","rect"]:
			# A pen may show feedback immediately. Its grid snapshot remains
			# private until release. Flood, erase and placement wait for a tap.
			_phase="brush"
			c._down(false,false)
		return
	if fingers.size()>2 or _phase=="locked":
		_phase="locked"
		return
	# A second finger converts the whole gesture to navigation, even if the
	# first has already painted several squares. Preserve both history stacks.
	c._cancel_drag()
	var pair:=fingers.values()
	var midpoint:Vector2=(pair[0]+pair[1])*.5
	_world=(midpoint-c.plane.position)/c.pixels
	_span=maxf(MIN_SPAN,pair[0].distance_to(pair[1]))
	_pixels=c.pixels
	_phase="pinch"
	c._point(midpoint)

func _move(c,id:int,at:Vector2)->void:
	fingers[id]=at
	if _phase=="locked":return
	if _phase=="pinch":
		var pair:=fingers.values()
		var midpoint:Vector2=(pair[0]+pair[1])*.5
		var factor:float=maxf(MIN_SPAN,pair[0].distance_to(pair[1]))/_span
		c.pixels=c.clamped_pixels(_pixels*factor)
		c.center=_world-(midpoint-c.size*.5)/c.pixels
		c._first=false
		c.update_view()
		c._point(midpoint)
		return
	if _phase=="tap":
		if _first.distance_squared_to(at)<SLOP_SQUARED:return
		if c.tool=="select" and not c.surface(c.hover).is_empty():
			_phase="move"
			c._down(false,false)
		else:
			_phase="pan"
	if _phase=="pan" and at!=_last:
		c.center-=(at-_last)/c.pixels
		c._first=false
		c.update_view()
	_last=at
	c._trace(at)

func _release(c,event:InputEventScreenTouch)->void:
	if _phase in ["pinch","locked"]:
		fingers.erase(event.index)
		# Lifting the second finger must not paint or drop a marker.
		_phase="locked" if active() else ""
		return
	_move(c,event.index,event.position)
	var phase:=_phase
	reset()
	if phase=="tap":
		if not Rect2(Vector2.ZERO,c.size).has_point(event.position):return
		c._point(_first)
		c._down(c.tool=="terrain" and c.brush=="sample",_double)
	if c._drag!="":c._up()
