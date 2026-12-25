extends RefCounted
## 荷叶宽达一米半，按根心落水会穿过香蒲、系船柱和乱石。
## 最终散布后再取清水处，用原比例、方位和批次，完全不使用关卡的随机流。
const MARGIN := {"Bulrush":.288,"Reeds":.369,"BankSedge":.195,"Sedge":.185,
	"Stone":.67,"Crag":1.12,"Bamboo":.48,"Willow":.45,"WillowInk":.45,"Rig":.81,
	"Moorage":.76,"Boardwalk":.79,"StoneFoot":.72}
const FOOT := .681
var _places := {}
var _field
var _bounds: Rect2
var _moved := 0
var _kept := 0
var _crowded := 0
var _tight := 0
var _spread := 1.
var _exceptions := PackedVector3Array()


func _mark(p: Vector2, radius: float) -> void:
	var k := Vector2i((p / 3.).floor())
	if not _places.has(k):_places[k] = []
	_places[k].append(Vector3(p.x, p.y, minf(2., radius)))


func _fits(blockers: Array, p: Vector2, r: float) -> bool:
	if not _bounds.has_point(p) or _field.ground(p)>-.129:return false
	for b: Vector3 in blockers:
		var reach := r + b.z
		if p.distance_squared_to(Vector2(b.x,b.y)) < reach*reach:return false
	# The shoreline here is a triangulated metre grid. Centre-only depth is
	# not sufficient on a convex shore, even with the regular wave crest.
	for i in 8:
		var q := p + Vector2.from_angle(i * PI * .25) * r
		if _field.ground(q)>-.045:return false
	return true


func _find(p: Vector2, radius: float) -> Vector2:
	_spread = 1.
	var cell := Vector2i((p/3.).floor())
	var nearby := []
	for j in range(cell.y-2,cell.y+3):
		for i in range(cell.x-2,cell.x+3):
			var key := Vector2i(i,j)
			if _places.has(key):nearby.append_array(_places[key])
	if _fits(nearby,p,radius):
		_kept += 1
		return p
	# Try the downhill side of the bed first. Take the shortest clear move,
	# never pull a flower across a channel towards the opposite bank.
	var f: Vector3 = _field.normal_at(p)
	var origin := atan2(f.z,f.x)
	for d: float in [.28,.51,.76,1.02,1.36,1.71,2.01]:
		for j in 13:
			var offset := ceilf(j*.5) * (.447 if j%2 else -.447)
			var q := p + Vector2.from_angle(origin+offset) * d
			if _fits(nearby,q,radius):
				_moved += 1
				return q
	# A narrow creek has room for younger pads even where a mature
	# cluster could not unfold. Keep the original centre if surrounded.
	for scale: float in [.887,.756,.663]:
		for d: float in [.0,.39,.82,1.21,1.62,1.96,2.33]:
			for j in (1 if d==.0 else 21):
				var angle := origin + TAU*j/21.
				var q := p + Vector2.from_angle(angle)*d
				if _fits(nearby,q,radius*scale):
					_spread = scale
					_tight += 1
					return q
	_crowded += 1
	_exceptions.append(Vector3(p.x,p.y,radius))
	return p


func settle(field, geo) -> void:
	if field.editable or field.exercise_shore or not field.humid:return
	var groups := []
	for batch: Array in geo.batches.values():
		if batch[0]=="Lotus" and not batch[1].is_empty():groups.append(batch[1])
	if groups.is_empty():return
	_field = field
	_bounds = Rect2(Vector2.ONE,Vector2(field.size)-Vector2.ONE*3.)
	for batch: Array in geo.batches.values():
		if not MARGIN.has(batch[0]):continue
		var scale: float = MARGIN[batch[0]]
		for tf: Transform3D in batch[1]:
			if tf.origin.y>1.24:continue
			_mark(Vector2(tf.origin.x,tf.origin.z),scale*maxf(tf.basis.x.length(),tf.basis.z.length()))
	for roots: Array in groups:
		for i in roots.size():
			var tf: Transform3D = roots[i]
			var r := FOOT * tf.basis.x.length()
			var q := _find(Vector2(tf.origin.x,tf.origin.z),r)
			if _spread < 1.:tf.basis = tf.basis.scaled(Vector3.ONE*_spread)
			tf.origin.x = q.x
			tf.origin.z = q.y
			roots[i] = tf
			_mark(q,r*_spread)
	geo.set_meta(&"lotus_sites90",Vector4i(_kept,_moved,_tight,_crowded))
	geo.set_meta(&"lotus_exceptions90",_exceptions)
	_field = null
