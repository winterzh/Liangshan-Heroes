extends RefCounted
## 飞屑、切痕和绳扣只用结算时刻已确认的接触点，不能在鼠标点附近自行找人。
## 伤害为瞬时结算，命中第一帧已有碰撞，之后只表现惯性。坐标均为世界米。
const UP := Vector3.UP
const LIMIT := 4
const SECONDS := .42

static func visible(e) -> bool:
	return e.phase == "release" and not e.studio and e.age < SECONDS and not e.points.is_empty()

static func height(e, i:int) -> float:
	return e.heights[i] if i < e.heights.size() else 1.05

static func radial(foot:Vector3, center:Vector3, fallback:Vector3) -> Vector3:
	var delta := (foot - center).slide(UP)
	return delta.normalized() if delta.length_squared() > .04 else fallback

## 甲片以切线抛出，在落地后改变转轴、低跳一次。每片只取一次终点高程。
static func chip(v, at:Vector3, drift:Vector3, t:float, key:String, size:float, tint:Color, lift:=.38) -> void:
	if t >= 1.:return
	var fly := minf(1., t / .76)
	var hop := maxf(.0, (t - .76) / .24)
	var travel := .86 * fly + .14 * hop
	var floor_pt:Vector3 = v.ground(at + drift, .043 + size * .074)
	var p := at.lerp(floor_pt, travel)
	p.y = lerpf(at.y, floor_pt.y, fly) + 4. * lift * (fly * (1. - fly) + .21 * hop * (1. - hop))
	var spin := fly * 8.7 - hop * 1.63
	var axis := drift.slide(UP).normalized()
	v.item(key, p, axis * cos(spin) + UP * sin(spin), size, tint, 1. - smoothstep(.68, 1., t), 4.11 * travel)

## 过刃处亮口先张开，尾端追上刃口即消失。和被动触发共用，不结算第二刀。
static func cut(v, at:Vector3, stroke:Vector3, t:float, bright:Color, shade:Color) -> void:
	if t >= .71:return
	var light := 1. - smoothstep(.11, .71, t)
	var lead := at + stroke * (.27 + .63 * (1. - pow(1. - t, 4.)))
	var trail := at - stroke * (.89 - t * 1.87)
	v.ribbon(trail, lead, .23, shade, .87 * light, 0, t)
	v.line(trail.lerp(lead, .23), lead, .062, bright, light, 1.32)

## 紧箍的正、侧、背面皆有实体走线。钳口由外向内扣合再轻微反震。
static func cuff(v, at:Vector3, d:Vector3, s:Vector3, t:float, tint:Color, iron:=false) -> void:
	var snap := minf(t * 4., 1.)
	var radius := .39 + .29 * (1. - snap) * (1. - snap) + .038 * sin(23. * t) * (1. - t)
	var a := 1. - smoothstep(.39, 1., t)
	var side := s * radius + UP * (.087 * sin(t * 5.))
	var fore := d * radius + UP * .076
	var prev := at - side
	for j in 4:
		var offset := fore if j % 2 == 0 else side
		var next := at + (offset if j < 2 else -offset)
		if iron:
			v.item("link", prev.lerp(next, .5), next - prev, prev.distance_to(next) * 1.12, tint, a, j * PI * .5)
		else:
			v.cord(prev, next, .076, tint, a, t)
		prev = next

## 法火沿受击方向向上剥离。余烟只在火舌越过肩部之后留下，控制重叠时的亮度。
static func ember(v, at:Vector3, wind:Vector3, t:float, core:Color, fire:Color, smoke:Color) -> void:
	var hot := 1. - smoothstep(.13, .76, t)
	var updraft := wind * (.31 + .52 * t) + UP * (.38 + .83 * t)
	var tongue := at + updraft + wind.cross(UP) * (.18 * sin(12. * t))
	v.ribbon(at.lerp(tongue, t), tongue, .53 - .29 * t, fire, .87 * hot, 3, t)
	v.line(at, at + updraft * .49, .077, core, hot, 1.26)
	v.puff(tongue - wind * .19, .43 + .39 * t, smoke, .51 * sin(PI * t), 1, t)
