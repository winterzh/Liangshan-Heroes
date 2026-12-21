extends RefCounted
## 上一次实际提交的可见招式才加入统计。同一帧绘制顺序不会让最后出手者吃亏。
## 六人常规施法保持原色。只调叠加透明度，不删实例、不改变危险区、状态和弹道。

const Moment = preload("res://chronicle/effects/arts/moment.gd")
const STEP := 14.
const BEGIN := 8
var _crowd := {}
var _marks := PackedVector2Array()
var _count := 0
var peak := .0

func begin() -> void:
	peak = .0
	_crowd.clear()
	if _count > BEGIN:
		for i in _count:
			var tile := Vector2i(_marks[i].floor())
			for dz in range(-1,2):
				for dx in range(-1,2):
					var at := tile + Vector2i(dx,dz)
					_crowd[at] = int(_crowd.get(at,0)) + 1
	_count = 0

func _center(e: Moment) -> Vector2:
	var at := e.pos
	if e.remote:
		at = e.target
	elif e.phase == "release" and e.kind in ["ice_wall","nuke","chrono","sector_nuke","fire_dot","black_rain"]:
		at = e.target
	return Vector2(at.x,at.z) / STEP

func note(e: Moment) -> void:
	if e.phase not in ["cast","release","volley","impact"]:return
	if _marks.size() <= _count:_marks.resize(maxi(16, _marks.size() * 2))
	_marks[_count] = _center(e)
	_count += 1

func weight(e: Moment, focused: bool) -> float:
	if _crowd.is_empty() or e.phase not in ["cast","release","volley","impact"]:return .0
	var p := _center(e) - Vector2(.5,.5)
	var cell := p.floor()
	var base := Vector2i(cell)
	var t := p-cell
	var left := lerpf(_crowd.get(base,0),_crowd.get(base+Vector2i.DOWN,0),t.y)
	var right := lerpf(_crowd.get(base+Vector2i.RIGHT,0),_crowd.get(base+Vector2i.ONE,0),t.y)
	var density := smoothstep(float(BEGIN), 23., lerpf(left,right,t.x))
	if density <= .0:return .0
	# 留出起手、实击与当前主将的光色层次。交叠越多，上一轮广域拖尾越快沉下去。
	var retention := .38 if e.phase == "cast" else (.57 if e.phase in ["impact","volley"] else 1.)
	if e.phase == "release":
		retention = lerpf(.58,1.,smoothstep(.03, .43, e.age))
	if focused:retention *= .59
	var amount := density * retention
	peak = maxf(peak,amount)
	return amount
