extends RefCounted
## A single wheel path. Every step changes camera height, sightline and distance.
## Use log metres so a notch has the same perceived travel at either end.
const NEAR:=3.4
const WIDE:=42.
const DOWN:=45.
const DEFAULT_YAW:=35.5

static func fraction(distance:float)->float:
	return smoothstep(log(NEAR),log(WIDE),log(maxf(NEAR,distance)))

static func elevation(distance:float)->float:
	return DOWN*fraction(distance)

static func height(distance:float)->float:
	return lerpf(1.285,.4,fraction(distance))

static func lens(distance:float)->float:
	return lerpf(35.5,39.,smoothstep(4.3,23.,distance))

static func damp(distance:float,target:float,dt:float)->float:
	if distance==target:return target
	var result:=exp(lerpf(log(distance),log(target),1.-exp(-13.*dt)))
	if absf(result-target)<minf(.012,target*.001):return target
	return result


## Exact critical damping in log metres, carrying velocity from one wheel notch
## into the next. A fast spin caps the approach speed, not the final distance.
## A reversal cancels any momentum in the wrong direction before the first step.
class Glide:
	var velocity:=.0

	func reset()->void:
		velocity=.0

	func advance(value:float,goal:float,dt:float,rate:float,limit:float,epsilon:float)->float:
		if value==goal:
			reset()
			return goal
		if dt<=.0:return value
		var dir:=signf(goal-value)
		var speed:=clampf(velocity*dir,.0,limit)
		var error:=absf(goal-value)
		var brake:=2.*limit/rate
		# Limit overspeed for bundled wheel deltas. Equal time slices are used
		# only while the cap is active, to keep the handover consistent at 30–240 Hz.
		var steps:=clampi(ceili(dt*180.),1,96) if error>brake else 1
		var h:=dt/steps
		var decay:=exp(-rate*h)
		for i in steps:
			var span:=minf(error,brake)
			var slope:=rate*span-minf(speed,rate*span)
			var left:=(span+slope*h)*decay
			speed=(rate*span-slope+rate*slope*h)*decay
			error+=left-span
		if error<=epsilon:
			reset()
			return goal
		velocity=dir*speed
		return goal-dir*error

	func travel(distance:float,target:float,dt:float)->float:
		var aim:=log(target)
		var result:=advance(log(distance),aim,dt,25.6,5.38,minf(.012/target,.001))
		return target if result==aim else (distance if dt<=.0 else exp(result))
