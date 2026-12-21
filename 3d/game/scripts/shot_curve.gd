extends RefCounted
## A single wheel path. Every step changes camera height, sightline and distance.
## Use log metres so a notch has the same perceived travel at either end.
const NEAR:=3.4
const WIDE:=42.
const DOWN:=45.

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
