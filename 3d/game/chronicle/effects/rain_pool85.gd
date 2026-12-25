extends RefCounted

# Share surface state between the drops, wet ground, lake and passing boots.
# Only the visible effect is sampled. No damage, vision or game time mutation.
const CAP := 4
const CLEAR := -1024.0
var beds: Array[Vector4] = []
var size := 0
var active := false
var _patches := {}
var _now := 0.0
var _region
var _water := false
var _basin := false
var _clock := 0.
var _flow := 0.
var _width := 1.
var _wind := 0.
var _power := 0.
var _shelter
var _published := -1
var _old: Array[Vector4] = []

func begin(art) -> void:
	if beds.is_empty():
		beds.resize(CAP)
		beds.fill(Vector4.ZERO)
	_now = art.stage.clock
	_region = art.host.region
	size = 0

func _water_frame() -> void:
	var climate = _region.climate
	_water = is_instance_valid(climate) and climate.lake_present
	_shelter = climate.shelter if climate else null
	if not _water:
		return
	_basin = climate.liquid.y > .5
	_width = climate.liquid.z
	_wind = _region.last_air.y
	_power = _region.last_air.z
	_clock = _region.motion.time if _region.motion.time >= 0. else _region.last_air.x
	_flow = _region.motion.drift if _region.motion.time >= 0. else _clock * (.72+.95*_wind)

func add(uid: int, center: Vector2, radius: float, age: float, left: float) -> void:
	if radius <= 0.0 or not _region.active:
		return
	if size == 0:
		_water_frame()
	if size >= CAP:
		return
	var fill := smoothstep(.01,.68,age)*(.69+.31*smoothstep(.0,.44,left))
	var stamp := Vector4(center.x,center.y,radius,fill)
	_patches[uid] = [stamp,_now]
	beds[size] = stamp
	size += 1

func finish(stage) -> void:
	for key in _patches.keys():
		var record: Array = _patches[key]
		var dt: float = _now - record[1]
		if dt < 0. or dt >= 1.32:
			_patches.erase(key)
		elif dt > 0. and size < CAP:
			var damp: Vector4 = record[0]
			damp.w *= 1.-smoothstep(.0,1.32,dt)
			beds[size] = damp
			size += 1
	active = size > 0
	if not is_instance_valid(_region) or not _region.active or not _region.climate:
		return
	if size == 0 and _published < 1:
		return
	var changed := _published != size or _old != beds
	for mat: ShaderMaterial in [_region.climate.soil,_region.climate.basin_water]:
		if not mat:
			continue
		if changed:
			mat.set_shader_parameter("shower_count85",size)
			if size > 0:
				mat.set_shader_parameter("shower_beds85",beds)
		if active:
			mat.set_shader_parameter("shower_time85",_now)
	if changed:
		_old = beds.duplicate()
		_published = size
	stage.wet_steps.local = self if active else null

func cover(pos: Vector2) -> float:
	var wet := .0
	for i in size:
		var data := beds[i]
		var d := pos.distance_squared_to(Vector2(data.x,data.y))/(data.z*data.z)
		wet = maxf(wet,(1.-smoothstep(.57,1.,d))*data.w)
	return wet

func sheltered(p: Vector2, ground_y: float) -> bool:
	if not _shelter or not _shelter.atlas:
		return false
	var uv: Vector2 = p/_shelter.extent
	if uv.x<.0 or uv.y<.0 or uv.x>=1. or uv.y>=1.:
		return false
	var wh: Vector2i = _shelter.atlas.get_size()
	var texel := Vector2i(uv*Vector2(wh))
	var roof_y: float = _shelter.atlas.get_pixelv(texel).r * 64. - 16.
	return roof_y > ground_y+.135

# Same affine phase and component amplitudes as the lake's vertex shader.
# x/y are the slopes of the surface normal before normalisation. z is height.
func swell(world: Vector2) -> Vector3:
	if not _water:
		return Vector3(0.,0.,CLEAR)
	var p := world / _width
	if _basin:
		const KX := Vector3(.743,.318,1.039)
		const KZ := Vector3(.213,-.819,.589)
		var k := p.x*KX + p.y*KZ - _flow*Vector3(1.169,1.386,1.782)
		var a := Vector3(.506,.302,.192)*(.021+.116*_wind+.03*_power)
		var slope := -Vector3(cos(k.x),cos(k.y),cos(k.z))*a
		return Vector3(slope.dot(KX),slope.dot(KZ),Vector3(sin(k.x),sin(k.y),sin(k.z)).dot(a)*_width)
	var t := _clock*1.07 + _wind*.39
	var u := p.x*1.72-t*1.35+sin(.98*p.y)
	var v := p.x*.83+p.y*2.53-t*1.77
	var z := p.y*.71+p.x*3.6-t*2.31
	var du := .53*cos(u)
	var dv := .29*cos(v)
	var dz := -.18*sin(z)
	var h := .53*sin(u)+.29*sin(v)+.18*cos(z)
	return Vector3(-1.72*du-.83*dv-3.6*dz,-.98*cos(.98*p.y)*du-2.53*dv-.71*dz,h*_width)*(.021+_wind*.147)
