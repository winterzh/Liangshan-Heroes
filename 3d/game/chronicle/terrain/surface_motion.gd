extends RefCounted
## Presentation time only. Boat wakes and the surface share one clock.
## Integrating wind over the current frame keeps a gust from rescaling the
## entire history of the ripples and the three standards by the hall.
var time:=-1.
var drift:=.0
var standard_phase:=.0
var _wind:=.0

func advance(now:float,wind:float)->bool:
	var changed:=time!=now
	if time<0. or now<time:
		drift=now*(.72+.95*wind)
		standard_phase=standard_at(now,wind)
	elif changed:
		var delta:=now-time
		var mean:=.5*(_wind+wind)
		drift+=delta*(.72+.95*mean)
		standard_phase+=standard_at(delta,mean)
	time=now
	_wind=wind
	return changed

static func standard_at(t:float,wind:float)->float:
	# Woven cloth has a nonzero flutter even in a light breeze.
	return t*(1.91+1.67*(.12+wind*.88))
