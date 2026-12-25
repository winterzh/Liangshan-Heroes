extends RefCounted
## 钩镰的活动倒刃与有节距的锻链。+Z 为枪尖，正交安装面由枪杆的滚角决定。
## 战场和演武台复用同一份三角网格，动画只更新实例的装配变换。
const Arms = preload("res://chronicle/effects/arts/arsenal.gd")
const UP := Vector3.UP
const JAW := "hook_jaw84"
const EYE_X := -.0495 # 旧枪杆的横向包围盒偏心
const EYE_Z := -.461
const PIN_X := -.35
const PIN_Z := .18
const GOLD := Color("e5ae63")
const IVORY := Color("ffdf94")

# 每站依次为厚背的 XZ、薄刃的 XZ。刃口沿内弧收拢，末端回向钩柄。
# 保持 X、Z 两轴的范围为 [-.5,.5]，Forge.bake 的居中变换不移动枢轴。
const SECTIONS := [
	Vector4(-.35,.34, -.35,.037), Vector4(-.219,.403, -.209,.116),
	Vector4(-.096,.465, -.126,.153), Vector4(.041,.50, -.044,.171),
	Vector4(.178,.495, .029,.168), Vector4(.296,.446, .098,.137),
	Vector4(.391,.362, .152,.085), Vector4(.455,.258, .185,.019),
	Vector4(.491,.142, .202,-.058), Vector4(.50,.028, .199,-.134),
	Vector4(.485,-.083, .182,-.202), Vector4(.438,-.189, .155,-.258),
	Vector4(.371,-.285, .116,-.316), Vector4(.277,-.368, .064,-.368),
	Vector4(.163,-.428, -.009,-.416), Vector4(.039,-.474, -.081,-.456),
	Vector4(-.173,-.50, -.173,-.50),
]
const THICKNESS := [.076,.085,.086,.083,.082,.077,.074,.069,.064,.057,.053,.048,.043,.035,.027,.017,.0]

static func jaw() -> ArrayMesh:
	var forge := Arms.Forge.new()
	var last := PackedVector3Array()
	for i in SECTIONS.size():
		var ring := PackedVector3Array()
		var station: Vector4 = SECTIONS[i]
		for uv: Vector2 in Arms.SINGLE:
			ring.append(Vector3(lerpf(station.x, station.z, uv.x),
				uv.y * THICKNESS[i], lerpf(station.y, station.w, uv.x)))
		if i == 0:
			forge._cap(ring, Arms.IRON, false)
		else:
			forge._join(last, ring, Arms.SABRE)
		last = ring
	# 枢轴端帽与背脊的两枚铜铆钉在近景仍有侧壁和独立的金属粗糙度。
	forge.turn([-.134,.081, -.115,.15, -.077,.15, -.069,.122,
		.069,.122, .077,.15, .115,.15, .134,.081],
		[Arms.LIGHT_GOLD, Arms.BRONZE, Arms.GOLD, Arms.IRON, Arms.GOLD, Arms.BRONZE, Arms.LIGHT_GOLD],
		16, Vector3(PIN_X, .0, PIN_Z), UP)
	forge.stud(Vector3(PIN_X,.0,PIN_Z), .135, .062, Arms.BLUE)
	forge.stud(Vector3(.067,.0,.404), .083, .036, Arms.BRONZE)
	forge.stud(Vector3(.393,.0,.069), .067, .029, Arms.BRONZE)
	var mesh := forge.bake()
	mesh.resource_name = JAW
	return mesh

static func flank(shaft: Vector3, roll: float) -> Vector3:
	return (UP if absf(shaft.y) < .998 else Vector3.FORWARD).cross(shaft).normalized().rotated(shaft, roll)

static func held_for(e) -> float:
	return e.age + .2 if is_inf(e.hook_caught) else e.age - maxf(.0, e.hook_caught)

static func eye_at(center: Vector3, shaft: Vector3, span: float, gauge: float, roll: float) -> Vector3:
	return center + shaft * (EYE_Z * span) + flank(shaft, roll) * (EYE_X * gauge)

# 彭玘为长镰，汤隆为带棘轮的短铰刃，邓飞主副刃错开成三爪。
# 原枪尖和索眼仍在同一杆上，受力时仅铰刃绕销轴回扣，不能让枪杆在目标身上滑动。
static func head(v, center: Vector3, shaft: Vector3, span: float, gauge: float,
		tint: Color, alpha: float, roll: float, bite: float, paired := false) -> void:
	if alpha < .008 or span < .01 or gauge < .01 or shaft.is_zero_approx():
		return
	var x := flank(shaft, roll)
	var y := shaft.cross(x)
	v.prop("hook", center, Basis(x * gauge, y * gauge, shaft * span), tint, alpha)
	var root := center + x * (EYE_X * gauge)
	var size := minf(span * .49, gauge * .244)
	for k in (2 if paired else 1):
		var turn := (.82 if k == 0 else -.82) if paired else .0
		var blade := (-x).rotated(shaft, turn)
		var hinge := shaft.cross(blade)
		var pin := root + shaft * (span * (.204 - .112 * k)) + blade * (gauge * .026)
		var offset := size * (1. - .19 * k)
		var bevel := blade.rotated(hinge, -.21 + .47 * bite)
		var frame := Basis(bevel, hinge, bevel.cross(hinge)).scaled(Vector3.ONE * offset)
		v.prop(JAW, pin - frame * Vector3(PIN_X, .0, PIN_Z), frame, tint, alpha)
		var lip := pin + frame * Vector3(.177, .0, -.68)
		var back := pin + frame * Vector3(.609, .0, -.547)
		v.line(lip, back, .052 * offset, IVORY, .62 * alpha, 1.06)

# 环距从钩尾向掌心计算。新一节只从握点吞吐，不在整数环数变化时给整条链翻面。
# 法线顺曲线传递，交替穿孔。中段取坡面高度，避免大垂度在坡顶钻入地表。
static func chain(v, hand: Vector3, eye: Vector3, bow: Vector3, size: float, roll: float,
		tint: Color, alpha: float, budget := 36) -> void:
	var length := eye.distance_to(hand)
	if length < .025 or alpha < .008:
		return
	if length > 1.3 * size:
		for t: float in [.25, .5, .75]:
			var curve := 4. * t * (1. - t)
			var chord := eye.lerp(hand, t)
			var floor_pt: Vector3 = v.ground(chord + bow * curve, .115 * size)
			bow.y = maxf(bow.y, (floor_pt.y - chord.y) / curve)
	var middle := eye.lerp(hand, .5) + bow
	var arc := eye.distance_to(middle) + hand.distance_to(middle)
	var pitch := maxf(arc / budget, size * lerpf(.255, .465, smoothstep(1.4, 6.7, length / size)))
	var units := arc / pitch
	var last := eye
	var x := flank(hand.direction_to(eye), .0)
	for j in mini(budget, ceili(units)):
		var t := minf(1., (j + 1.) / units)
		var pt := eye.lerp(hand, t) + bow * (4. * t * (1. - t))
		var chord := last - pt
		var span := chord.length() * 1.37
		var ink := alpha * smoothstep(.025, .38, units - j)
		if span > .007 and ink > .008:
			var z := chord.normalized()
			x = x.slide(z).normalized()
			if x.is_zero_approx():
				x = flank(z, .0)
			var twist := roll * (1. - .62 * t) + (.5 * PI if j % 2 == 0 else .0)
			var turn := x.rotated(z, twist)
			var width := minf(span, .56 * size)
			var basis := Basis(turn * width, z.cross(turn) * width, z * span)
			var center := last.lerp(pt, .5)
			var metal := tint.lerp(Color(1.23, 1.18, 1.13), .59 if j % 2 else .71)
			v.prop("link", center, basis, metal, ink)
			if j % 5 == 1:
				var weld := center - turn * (.199 * width)
				v.line(weld - z * (.108 * span), weld + z * (.108 * span), .105 * width, GOLD, .77 * ink, 1.23)
			elif j % 2 == 0:
				# 只擦亮链环朝上的一小段，阴影里仍要看见每节间的孔。
				var gleam := center + turn * ((.199 if turn.y >= .0 else -.199) * width)
				v.line(gleam - z * (.114 * span), gleam + z * (.114 * span), .074 * width, IVORY, .68 * ink, 1.13)
		last = pt
