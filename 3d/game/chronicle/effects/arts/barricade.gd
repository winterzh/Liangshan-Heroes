extends RefCounted
## 起墙招式描画受击线。之后只在真实阻路格上保留实体，不跨过空格或迷雾续接。

const UP := Vector3.UP
const FROST := Color("dcfaff")
const MINT := Color("6ce4d4")
const DEEP := Color("4282bb")
const GLACIER := Color("a9daff")
const BARK := Color("644528")
const STEM := Color("5a682e")
const LEAF := Color("a6a84e")
const BRASS := Color("e8b272")
const SILVER := Color("b7cced")
const PURPLE := Color("8461cb")


static func draw(v, art, fx, id:String) -> void:
	if fx.cells.is_empty() or fx.t <= .0 or fx.dur <= .0: return
	var tangent:Vector2 = fx.dir.normalized()
	if tangent.is_zero_approx(): return
	var along := Vector3(tangent.x, .0, tangent.y)
	var face := UP.cross(along)
	var left:float = fx.t
	var age := maxf(.0, fx.dur - left)
	var half_len := maxf(16.0, fx.half_len)
	var detail:bool = art.host.quality > 0
	var retreat := smoothstep(.0, .35, left)
	# 战斗依沿线采样顺序记录阻路格。只向前看一格，共用端点而不造新格。
	var next_center:Vector2 = art.battle.map.cell_to_world(fx.cells[0])
	var next_offset:float = (next_center - fx.position).dot(tangent) / 16.0
	var next_age := age - .11 * minf(1.0, absf(next_offset) * 16.0 / half_len)
	var next_grow := _rise(art, next_center, next_age, retreat)
	var incoming := Vector3.ZERO
	var previous := Vector3.ZERO
	var previous_grow := .0
	var tail := Vector3.ZERO
	for i in fx.cells.size():
		var cell:Vector2i = fx.cells[i]
		var center := next_center
		var offset := next_offset
		var local := next_age
		var grow := next_grow
		var joined := not incoming.is_zero_approx()
		var before := -incoming if joined else -along
		incoming = Vector3.ZERO
		if i + 1 < fx.cells.size():
			var neighbor:Vector2i = fx.cells[i + 1]
			next_center = art.battle.map.cell_to_world(neighbor)
			next_offset = (next_center - fx.position).dot(tangent) / 16.0
			next_age = age - .11 * minf(1.0, absf(next_offset) * 16.0 / half_len)
			next_grow = _rise(art, next_center, next_age, retreat)
			if id != "yu_baosi_r" and grow >= .008 and next_grow >= .008:
				incoming = _joint(art, fx, tangent, cell, neighbor, center.lerp(next_center, .5))
		if grow < .008: continue
		var after := along if incoming.is_zero_approx() else incoming
		var base:Vector3 = art._at(center)
		var variation := fposmod(cell.x * .381966 + cell.y * .754878, 1.0)
		var seam := minf(previous_grow, grow) if joined else .0
		match id:
			"xie_zhen_w":
				tail = _serpent(v, art, base, before, after, face, offset, age, grow, detail, tail, seam)
			"li_zhong_q":
				_floe(v, art, base, before, after, face, variation, local, left, grow, detail)
			"gu_dasao_q":
				_thorns(v, art, base, before, after, face, variation, local, left, grow, detail)
				if joined:
					_weave(v, previous, base, previous_grow, grow, left, seam)
			"yu_baosi_r": _mirrors(v, base, along, face, offset, age, left, grow, detail)
		previous = base
		previous_grow = grow


static func _rise(art, center:Vector2, local:float, retreat:float) -> float:
	if local <= .0 or not art.host.seen(center) or not art.stage.eye.contains(center, 58.0): return .0
	return smoothstep(.0, .29, local) * retreat


# 正交格共享一条边，斜格只共享一个角。若墙线本应先经过被占的第三格，
# 即使余下两格斜角相接，也必须让出通道。沿用 _do_ice_wall 的采样间距。
static func _joint(art, fx, tangent:Vector2, a:Vector2i, b:Vector2i, middle:Vector2) -> Vector3:
	var step := b - a
	var d := step.length_squared()
	if d < 1 or d > 2 or not art.host.seen(middle): return Vector3.ZERO
	if d == 2:
		var stride:float = art.battle.map.CELL * .85
		var projection:float = (middle - fx.position).dot(tangent)
		var cut := floori(projection / stride)
		var sample:Vector2 = fx.position + tangent * (cut * stride)
		var first:Vector2i = art.battle.map.world_to_cell(sample)
		# 采样恰落在共享角上时，向负坐标施法和向正坐标施法归属相反。
		if first == b and is_equal_approx(projection, cut * stride):
			sample -= tangent * stride
			first = art.battle.map.world_to_cell(sample)
		if first != a or art.battle.map.world_to_cell(sample + tangent * stride) != b:
			return Vector3.ZERO
	return Vector3(step.x, .0, step.y)


# 共用棱面网格从地面长起，局部 Y 为尖端。撤墙时根部比尖端收得慢。
static func _facet(art, base:Vector3, along:Vector3, tip:Vector3, width:float, depth:float, tint:Color, heat:float, matte:bool = false) -> void:
	var z := along.cross(tip).normalized()
	var x := tip.cross(z).normalized()
	art.crystals.put(base, Basis(x * width, tip, z * depth), tint, 1.0 if matte else .0, heat)


# 解珍。蛇身分节压在青冰上，鳞片向两端交叠，冷光只在蛇脊上流动。
static func _serpent(v, art, base:Vector3, before:Vector3, after:Vector3, face:Vector3, offset:float,
		age:float, grow:float, detail:bool, tail:Vector3, seam:float) -> Vector3:
	var sign_dir := 1.0 if offset >= .0 else -1.0
	var along := face.cross(UP)
	var outward := along * sign_dir
	var wave := absf(offset) * 1.47 - age * 3.68
	var broad := sqrt(grow)
	var prev := tail
	var count := 3 if detail else 2
	for j in count:
		# 两端各向相邻格边心（或斜角）抬鳞，转弯处用中间一节承接。
		var edge := -before if j == 0 else after
		if detail and j == 1: edge = along
		var stretch := edge.length()
		var axis := edge / stretch
		var step := (j - 1.) * .63 if detail else (j - .5) * .98
		var phase := wave + step * edge.dot(outward) * 1.47
		var course := sin(phase)
		var rise := cos(phase)
		var lean := course * .21 * grow
		var height := (1.03 + .22 * rise) * grow
		var foot := base + edge * step
		var crest := foot + face * lean + UP * height
		var width := (.478 if detail else .615) * stretch * broad
		_facet(art, foot, axis, crest - foot, width, .51 * broad, MINT, .11 + .18 * rise * rise)
		var spine := (axis * sign_dir + face * (.29 * rise) - UP * (.31 * course)).normalized()
		var across := UP.cross(spine).normalized()
		var normal := spine.cross(across)
		var plate := Basis(across * (1.28 * broad), normal * grow, spine * ((.88 if detail else 1.16) * stretch * broad))
		v.prop("scale", crest, plate, MINT, minf(1.0, grow * 1.52))
		if j > 0 or seam > .0:
			v.ribbon(prev, crest, .34, FROST, .58 * (grow if j else seam), 7, .5 + .5 * course)
		prev = crest
	if detail:
		var chip := base + face * (.51 * broad) + UP * (.32 * grow)
		v.item("crystal", chip, UP + outward * .59, .79 * broad, MINT, grow, wave * .19)
	return prev


# 李忠。宽厚的断冰板夹两枚斜牙，破口挂霜，退墙时先从断面剥落薄片。
static func _floe(v, art, base:Vector3, before:Vector3, after:Vector3, face:Vector3, variation:float,
		age:float, left:float, grow:float, detail:bool) -> void:
	var along := face.cross(UP)
	var broad := sqrt(grow)
	var heat := .065 + .41 * (1.0 - smoothstep(.09, .54, age)) + .33 * (1.0 - smoothstep(.0, .45, left))
	# 下部冰芯连续，上部两翼一高一矮，错开断面。棱线倾角仅取决于格坐标。
	var shear := sin(variation * TAU)
	var bend := cos(variation * TAU)
	var shoulder := UP * (1.26 + .53 * variation) + face * (.22 * shear) + along * (.18 * bend)
	_facet(art, base, along, shoulder * grow, .69 * broad, .51 * broad, DEEP, heat)
	for j in 2:
		var sign_dir := j * 2.0 - 1.0
		var edge := before if j == 0 else after
		var axis := edge.normalized()
		var lift := .5 + .5 * sign_dir * shear
		var h := 1.22 + .99 * lift + .17 * bend
		var foot := base + edge * .526 + face * (.13 * sign_dir)
		var tip := (UP * h + axis * (.18 + .19 * lift) + face * (.37 * sign_dir - .13 * bend)) * grow
		var tint := DEEP.lerp(GLACIER, .36 + .55 * lift)
		_facet(art, foot, axis, tip, .56 * edge.length() * broad, (.32 + .11 * lift) * broad, tint, heat)
		var crack := foot.lerp(base, .26) + face * (.33 * sign_dir * broad) + tip * .24
		var rim := foot + tip * .89 + face * (.14 * sign_dir * broad)
		v.line(crack, rim, .046, FROST, (.34 + .32 * lift) * grow, .86)
	if detail:
		var split := base - face * .45
		var ice := UP * (.96 + .38 * variation) + along * (.41 * bend) - face * .33
		v.item("crystal", split + ice * (.47 * grow), ice, ice.length() * grow, FROST, broad, variation * TAU)
		if left < .47:
			var t := 1.0 - left / .47
			var flake := base + face * (.26 + .46 * t) + UP * maxf(.07, 1.42 + .21 * t - 2.12 * t * t)
			v.item("chunk", flake, along + UP * .43, .38, GLACIER, broad, 7.25 * t)


# 顾大嫂。两根木藤从根颈缠绕向上，在不同高度回身探向两侧。须根贴土，梢头迎风。
static func _thorns(v, art, base:Vector3, before:Vector3, after:Vector3, face:Vector3, variation:float,
		age:float, left:float, grow:float, detail:bool) -> void:
	var along := face.cross(UP)
	var phase := TAU * variation
	var sway := sin(3.46 * age + phase)
	var broad := sqrt(grow)
	var wilt := 1.0 - smoothstep(.14, .68, left)
	var color := STEM.lerp(BARK, wilt)
	_facet(art, base, along, UP * (.145 * grow), .41 * broad, .27 * broad, BARK, .0, true)
	for j in 2:
		var sign_dir := j * 2.0 - 1.0
		var edge := before if j == 0 else after
		var bend := sin(phase + 2.15 * j)
		var root := base - edge * (.135 + .042 * bend) + face * (.087 * sign_dir)
		var runner := (UP * .136 - edge * .61 + face * (.143 * sign_dir)) * grow
		_facet(art, root, face, runner, .121 * broad, .11 * broad, BARK, .0, true)
		var height := (1.69 + .226 * bend + .108 * sign_dir) * grow
		var tip := base + edge * (.508 - .106 * bend) + UP * height + face * (.121 * sway + .123 * sign_dir)
		var stem := tip - root
		var axis := stem.normalized()
		var roll := .54 * cos(phase + 1.7 * j) + .059 * sway
		var across := face.cross(axis).normalized().rotated(axis, roll) * sign_dir
		var branch := Basis(across * ((2.07 + .13 * bend) * broad), axis.cross(across) * (1.96 * broad), stem)
		v.prop("briar", root.lerp(tip, .5), branch, color, minf(1.0, grow * 1.81))
		if detail:
			var leaf := -edge * .44 + face * (.32 * sway) + UP * (.46 - wilt)
			v.item("leaf", tip + leaf * .14, leaf, .52 * broad, LEAF.lerp(BARK, wilt), grow, .54 * sway + j)


# 两段共用最低处的切线，挂在相邻藤枝之间。缺格处各自收在本格根脚。
static func _weave(v, a:Vector3, b:Vector3, start:float, end:float, left:float, seam:float) -> void:
	var wilt := 1.0 - smoothstep(.14, .68, left)
	var side := UP.cross(b - a).normalized()
	var p := a.lerp(b, .115) + UP * (1.08 * start)
	var q := b.lerp(a, .115) + UP * (1.11 * end)
	var dip := a.lerp(b, .51) + UP * (.706 * seam) + side * (.088 * seam)
	var color := STEM.lerp(BARK, .36 + .64 * wilt)
	v.ribbon(p, dip, .181, color, .78 * seam, 6, .14)
	v.ribbon(dip, q, .15, color, .73 * seam, 6, .14)


# 郁保四。盾面固定在枪杆前，左右枪尖相向。窄亮边按墙上位置依次扫过。
static func _mirrors(v, base:Vector3, along:Vector3, face:Vector3, offset:float, age:float, left:float, grow:float, detail:bool) -> void:
	var side := 1.0 if offset >= .0 else -1.0
	var alpha := minf(1.0, grow * 1.6)
	var fold := 1.0 - smoothstep(.0, .41, left)
	# 侧翼往中军收一点，盾沿靠地，背后的木脚向后撑开。整座支架随墙收折。
	var yaw := .15 * clampf(offset / 3., -1., 1.)
	var rail := along.rotated(UP, yaw)
	var guard := face.rotated(UP, yaw)
	var tilt := .665 + .54 * fold
	var normal := guard * cos(tilt) + UP * sin(tilt)
	var rim := UP * cos(tilt) - guard * sin(tilt)
	var center := base + UP * (.89 * grow)
	var frame := Basis(rail * 1.88, normal * (1.89 * grow), rim * (1.936 * grow))
	v.prop("shield", center, frame, PURPLE, alpha)
	var foot := base + rail * (.53 * side) - guard * .39
	var shaft := (UP - rail * (.26 * side) - guard * .28).normalized()
	v.item("spear", foot + shaft * (1.31 * grow), shaft, 2.62 * grow, SILVER, alpha, side * .43)
	var heel := base - guard * .78 - rail * (.32 * side)
	var hinge := center - normal * (.24 * grow) + rail * (.24 * side)
	var brace := hinge - heel
	var crossbar := brace.cross(UP).normalized()
	var support := Basis(crossbar * 3.6, brace.cross(crossbar).normalized() * 3.6, brace)
	v.prop("club", heel.lerp(hinge, .5), support, BARK, alpha)
	var boss := center + normal * (.282 * grow)
	v.prop("scale", boss, Basis(rail * .98, normal * (.93 * grow), rim * grow), SILVER, alpha)
	var t := fposmod(age * .52 - absf(offset) * .043, 1.0)
	if t < .33:
		var shine := t / .33
		var light := boss + rail * ((shine - .5) * 1.03)
		v.ribbon(light - rim * (.46 * grow), light + rim * (.46 * grow), .19, FROST, .76 * sin(PI * shine) * grow, 7, shine)
	if detail:
		v.prop("link", hinge, Basis(rail * .88, normal * (.91 * grow), rim * (.63 * grow)), BRASS, alpha)
