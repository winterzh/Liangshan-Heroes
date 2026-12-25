extends RefCounted
## 仅在结算给出的可见碰点作画。位置固定在命中帧，离刃以后的碎片不再随人移动。
## 先锋、马军和官军共用材质、接触高度与抛射方式，出力方向和节奏由招式决定。
const UP := Vector3.UP

# 分段复合弓。梢角随蓄力内收，箭搭在同一弦点上；松弦时沿拉弓方向衰减回弹。
static func draw_bow(v, grip: Vector3, aim: Vector3, limb: Vector3, pull: float, span: float, dye: Color, a: float) -> Vector3:
	var nock := grip - aim * span * (.31 + .55 * pull)
	if a < .01:
		return nock
	for s: float in [-1., 1.]:
		var wing := limb * s * span
		var joint := grip + wing * .49 - aim * span * (.047 + .093 * pull)
		var knee := grip + wing * (.83 - .078 * pull) - aim * span * (.23 + .17 * pull)
		var ear := grip + wing * (.98 - .092 * pull) - aim * span * (.14 + .17 * pull)
		v.cord(grip, joint, .098 * span, dye, a, .0)
		v.cord(joint, knee, .079 * span, dye, a, .36)
		v.cord(knee, ear, .064 * span, Color("e4a15c"), a, .78)
		v.line(ear, nock, .026 * span, Color("fff0c6"), a, 1.07)
		v.item("link", knee, wing, .14 * span, Color("cd924a"), a, .41 * s)
	return nock

static func chest(e, i: int) -> Vector3:
	var lift: float = e.heights[i] if i < e.heights.size() else 1.05
	return e.points[i] + UP * lift

static func outward(e, i: int) -> Vector3:
	var ray: Vector3 = e.points[i] - e.target
	ray.y = .0
	return ray.normalized() if ray.length_squared() > .006 else e.dir

# 碰点在刃线中段，前端挑出，尾迹收至锋上。给短刃留单道冷光，重兵器用宽背。
static func cut(v, hit: Vector3, force: Vector3, span: float, width: float, dye: Color, t: float) -> void:
	if t < .0 or t >= 1.:
		return
	var axis := force.normalized()
	var head := hit + axis * span * (.11 + t * (1.53 - .82 * t))
	var rear := hit + axis * span * (-.44 + t * (1.53 - .31 * t))
	var a := 1. - smoothstep(.19, .98, t)
	v.ribbon(rear, head, width * (1. - .64 * t), dye, .87 * a, 0, t)
	v.line(rear.lerp(head, .45), head, width * .18, dye.lightened(.52), a, 1.31)

# 每次撞击只掀一片甲叶或一块碎料。横向抛射先快后慢，弹地时按实际坡高收脚。
static func chip(v, key: String, hit: Vector3, force: Vector3, lift: float, size: float, dye: Color, t: float) -> void:
	if t < .0 or t >= 1.:
		return
	var p := hit + force * t * (1.23 - .23 * t)
	var floor_at: Vector3 = v.ground(p, .18 * size)
	var f := minf(t / .79, 1.)
	var g := maxf(.0, (t - .79) / .21)
	p.y = lerpf(hit.y, floor_at.y, f * f) + lift * (4. * f * (1. - f) + .43 * g * (1. - g))
	var spin := 7.32 * f + 1.19 * g
	var axis := force.normalized() * cos(spin) + UP * sin(spin)
	var a := 1. - smoothstep(.68, 1., t)
	v.item(key, p, axis, size, dye, a, spin * .71)
	if t < .26:
		v.line(p - force * .13 - UP * lift * .28, p, .047, dye.lightened(.31), 1. - t / .26, 1.13)

# 铁蹄、横棒和马腿下的尘土沿受力方向展开，压痕留在原处。
static func skid(v, foot: Vector3, force: Vector3, soil: Color, t: float) -> void:
	if t < .0 or t >= 1.:
		return
	var a := 1. - smoothstep(.18, 1., t)
	var start := foot + UP * .074
	var end: Vector3 = v.ground(foot + force * (1. - (1. - t) * (1. - t)), .087)
	v.ribbon(start - force * .24, end, .29 - .17 * t, soil, .84 * a, 4, t)
	v.puff(end + UP * (.09 + .45 * t), .56 + .65 * t, soil, .71 * a, 1, t)

# 局部火焰随气流抬升，不在受击者脚下另画一圈持续伤害区。
static func cinder(v, hit: Vector3, air: Vector3, dye: Color, t: float) -> void:
	if t < .0 or t >= 1.:
		return
	var a := 1. - smoothstep(.16, .99, t)
	var p := hit + air * t * (1.74 - .93 * t) + UP * (.18 + .88 * t * t)
	v.ribbon(hit.lerp(p, t * .63), p, .39 * (1. - .6 * t), dye, .92 * a, 3, t)
	v.glow(p, .21 - .11 * t, dye.lightened(.41), a, 1.19)
	if t > .16:
		v.puff(hit.lerp(p, .56) + UP * .14, .31 + .53 * t, Color("68584d"), .48 * a, 1, t)
