extends RefCounted
## Transient, visible-world feedback. No damage aggregation or target tracking.
## Keyed only by the current objects. Discard a row on the first missed draw.
const BAND:=31.
const CELL:=116.
var _stride:=1
var _rows:=1
var _dirty:=PackedInt32Array()
const HOLD:=.078
const CLEAR:=.435
var _bounds:=Rect2()
var _bands:Array=[]
var _fixed:=PackedInt32Array()
var _slots:Dictionary={}
var _old_slots:Dictionary={}
var _held:Dictionary={}
var _old_held:Dictionary={}
var _health:Dictionary={}
var _old_health:Dictionary={}
var _clock:=.0
var enabled:=false
var crowded:=0

func begin(area:Rect2,clock:float,numbers:bool)->void:
	_bounds=area.grow(-3.)
	var swap:=_old_health
	_old_health=_health
	_health=swap
	_health.clear()
	if clock<_clock:_old_health.clear()
	_clock=clock
	swap=_old_slots
	_old_slots=_slots
	_slots=swap
	_slots.clear()
	swap=_old_held
	_old_held=_held
	_held=swap
	_held.clear()
	crowded=0
	enabled=numbers
	if not enabled:return
	_stride=maxi(1,ceili(area.end.x/CELL))
	_rows=maxi(1,ceili(area.end.y/BAND))
	var size:=_rows*_stride
	while _bands.size()<size:_bands.append([])
	for i in _dirty:_bands[i].clear()
	_dirty.clear()
	if _fixed.size()!=_bands.size():_fixed.resize(_bands.size())
	_fixed.fill(0)

func reset()->void:
	_old_health.clear()
	_health.clear()
	_slots.clear()
	_old_slots.clear()
	_held.clear()
	_old_held.clear()
	enabled=false

# x = last visible ratio, y = ratio when this hit landed, z = time, w = cap.
# A heal, a different maximum, or leaving sight cancels the delayed strip.
func trail(id:int,hp:float,cap:float)->float:
	var ratio:=clampf(hp/cap,.0,1.)
	var last:Vector4=_old_health.get(id,Vector4.ZERO)
	if not is_equal_approx(last.w,cap) or ratio>last.x+.00001 or _clock<last.z-.001:
		last=Vector4(ratio,ratio,_clock,cap)
	var falling:=lerpf(last.y,last.x,smoothstep(HOLD,CLEAR,_clock-last.z))
	if ratio<last.x-.00001:
		last=Vector4(ratio,maxf(last.x,falling),_clock,cap)
	_health[id]=last
	return maxf(ratio,falling)

func reserve(r:Rect2)->void:
	if not enabled:return
	var first:=maxi(0,floori(r.position.y/BAND))
	var stop:=mini(_rows,floori(r.end.y/BAND)+1)
	var x:=maxi(0,floori(r.position.x/CELL))
	var xmax:=mini(_stride,floori(r.end.x/CELL)+1)
	for i in range(first,stop):
		var row:=i*_stride
		for cell in range(row+x,row+xmax):
			if _bands[cell].is_empty():_dirty.append(cell)
			_bands[cell].append(r)

func seal()->void:
	# Immutable extent of the bars and names for this frame. Numbers after
	# this point move together and only need testing at their current height.
	for i in _dirty:_fixed[i]=_bands[i].size()

func _blocked_ahead(r:Rect2,left:float)->bool:
	r.position.y-=left
	r.size.y+=left
	var first:=maxi(0,floori(r.position.y/BAND))
	var stop:=mini(_rows,floori(r.end.y/BAND)+1)
	var x:=maxi(0,floori(r.position.x/CELL))
	var xmax:=mini(_stride,floori(r.end.x/CELL)+1)
	for i in range(first,stop):
		var row:=i*_stride
		for cell in range(row+x,row+xmax):
			for j in _fixed[cell]:
				if r.intersects(_bands[cell][j]):return true
	return false

func _rise(r:Rect2,limit:float)->float:
	# Short local lifts. Horizontal extent is constant over all attempts.
	var start:=r.position.y
	var x:=maxi(0,floori(r.position.x/CELL))
	var xmax:=mini(_stride,floori(r.end.x/CELL)+1)
	for attempt in 6:
		var top:=r.end.y
		var first:=maxi(0,floori(r.position.y/BAND))
		var stop:=mini(_rows,floori(r.end.y/BAND)+1)
		for i in range(first,stop):
			var row:=i*_stride
			for cell in range(row+x,row+xmax):
				for obstacle:Rect2 in _bands[cell]:
					if r.intersects(obstacle):
						if limit<=0.:return INF
						top=minf(top,obstacle.position.y-1.)
		if top>=r.end.y:return start-r.position.y
		r.position.y=top-r.size.y
		if r.position.y<_bounds.position.y or start-r.position.y>limit:return INF
	return INF

func place(id:int,want:Rect2,remaining:=.0)->Rect2:
	var origin:=want.position.clamp(_bounds.position,_bounds.end-want.size)
	var chosen:=Rect2(origin,want.size)
	var previous:Vector2=_old_slots.get(id,Vector2.ZERO)
	var trial:=chosen
	trial.position+=previous
	var fresh:=remaining>.0 and not _old_slots.has(id)
	var inside:=_bounds.encloses(trial)
	if not inside or _rise(trial,.0)>.0 or (fresh and _blocked_ahead(trial,remaining)):
		# In a completely full block, recheck the preferred lane every draw
		# but stagger the more expensive alternatives. No wall-clock timers.
		var again:float=_old_held.get(id,-1.)
		if inside and again>_clock:
			_held[id]=again
			_slots[id]=previous
			crowded+=1
			reserve(trial)
			return trial
		var cost:=INF
		var side:=clampf(ceilf(want.size.x+1.),19.,41.)
		for direction in 5:
			var shift:=.0
			if direction>0:
				shift=(1. if direction%2 else -1.)*(side if direction<3 else minf(48.,2.*side))
			if absf(shift)*1.19>=cost:break
			trial.position=origin+Vector2(shift,.0)
			if not _bounds.encloses(trial):continue
			var lift:=_rise(trial,65.)
			if not is_finite(lift):continue
			trial.position.y-=lift
			var merit:=lift+absf(shift)*1.19
			if fresh and _blocked_ahead(trial,remaining):merit+=67.
			if merit<cost:
				cost=merit
				chosen.position=trial.position
		if not is_finite(cost):
			# Prefer a legible hit near its own target over dropping it or
			# suggesting it belongs to a unit on the other side of the fight.
			if inside:chosen.position=origin+previous
			_held[id]=_clock+.052+.007*(id%4)
			crowded+=1
	else:
		chosen=trial
	_slots[id]=chosen.position-origin
	reserve(chosen)
	return chosen
