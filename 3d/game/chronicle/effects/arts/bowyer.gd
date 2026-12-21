extends RefCounted
## 邹润的脊骨与角弓。Z 沿脊柱或弓身，Y 指向背棘或射向，X 横贯左右。
const Relics = preload("res://chronicle/effects/arts/relics.gd")
const KEYS := ["vertebra", "hornbow"]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO

static func build(key:String) -> ArrayMesh:
	var m := Relics.Carver.new()
	match key:
		"vertebra":
			_vertebra(m)
			return m.finish(key)
		"hornbow":
			_hornbow(m)
			return _at_grip(m)
	return ArrayMesh.new()


# 同一个骨突内只柔化相邻的小转角，关节唇翻入凹窝的折棱仍然清楚。
static func _polish(m:Relics.Carver, first:int) -> void:
	var sums := {}
	for i in range(first, m.vertices.size()):
		var p := m.vertices[i]
		var n:Vector3 = sums.get(p, O)
		sums[p] = n + m.normals[i]
	for i in range(first, m.vertices.size()):
		var n:Vector3 = sums[m.vertices[i]]
		n = n.normalized()
		var face := m.normals[i]
		if face.dot(n) > .54:
			m.normals[i] = face.lerp(n, .78).normalized()


# 剖面依次为中心、两轴半径和通向本层的骨质。两端可收尖或回折成窝。
# 每圈三道骨棱缓慢错转。椎弓以 Z 为第一轴，第二轴沿拱形向椎孔内转。
static func _lobe(m:Relics.Carver, u:Vector3, v:Vector3, sides:int, rows:Array,
		phase:float, lumen:Relics.Enamel = null) -> void:
	var first := m.vertices.size()
	var prev := PackedVector3Array()
	var root:Vector3 = rows[0][0]
	var end:Vector3 = rows[-1][0]
	for i in range(1, rows.size() - 1):
		var p:Vector3 = rows[i][0]
		var a:float = rows[i][1]
		var b:float = rows[i][2]
		var across := v
		if lumen != null:
			var tangent:Vector3 = rows[i + 1][0] - rows[i - 1][0]
			across = tangent.cross(u).normalized()
		var ring := PackedVector3Array()
		for j in sides:
			var t := TAU * j / sides
			var bulge := 1. + .057 * cos(3. * t + phase + .21 * i) + .023 * sin(5. * t - .32 * i)
			ring.append(p + (u * (a * cos(t)) + across * (b * sin(t))) * bulge)
		for j in sides:
			var k := (j + 1) % sides
			var coat:Relics.Enamel = rows[i][3]
			if lumen != null and sin(TAU * (j + .5) / sides) > .55:
				coat = lumen
			if i == 1:
				m.tri(root, ring[j], ring[k], coat)
			else:
				m.quad(prev[j], ring[j], ring[k], prev[k], coat)
			if i == rows.size() - 2:
				m.tri(ring[j], end, ring[k], rows[-1][3])
		prev = ring
	_polish(m, first)


static func _vertebra(m:Relics.Carver) -> void:
	var cortex := Relics.Enamel.new("e7d6b6", .09, .0, .63)
	var crest := Relics.Enamel.new("faeed5", .07, .0, .53)
	var aged := Relics.Enamel.new("c5a47d", .08, .0, .75)
	var shade := Relics.Enamel.new("977158", .06, .0, .84)
	var cleft := Relics.Enamel.new("624333", .04, .0, .91)
	var joint := Relics.Enamel.new("dac7a1", .07, .0, .41)
	# 椎体中部收腰。两端环堤高于中央终板，负 Z 一端磨损更深。
	_lobe(m, X, Y, 14, [
		[Vector3(-.017, -.173, -.273)],
		[Vector3(-.015, -.174, -.289), .095, .047, aged],
		[Vector3(-.012, -.171, -.297), .138, .069, shade],
		[Vector3(-.010, -.170, -.328), .156, .083, cleft],
		[Vector3(-.008, -.172, -.341), .187, .106, joint],
		[Vector3(-.005, -.170, -.306), .221, .126, crest],
		[Vector3(.002, -.163, -.236), .216, .124, cortex],
		[Vector3(.009, -.152, -.114), .191, .109, aged],
		[Vector3(.004, -.148, .033), .184, .100, cortex],
		[Vector3(-.008, -.155, .163), .201, .117, cortex],
		[Vector3(-.005, -.164, .279), .231, .129, cortex],
		[Vector3(.000, -.162, .343), .219, .125, crest],
		[Vector3(.008, -.164, .366), .181, .103, joint],
		[Vector3(.009, -.165, .358), .153, .083, crest],
		[Vector3(.006, -.167, .330), .141, .076, shade],
		[Vector3(.003, -.163, .324), .107, .054, aged],
		[Vector3(.013, -.164, .319), .0, .0, joint],
	], .45)
	# 左右弓根埋入椎体，椎板在背侧汇合。中央留出前后贯通的椎孔。
	_lobe(m, Z, O, 10, [
		[Vector3(-.123, -.167, .006)],
		[Vector3(-.145, -.115, .005), .198, .060, aged],
		[Vector3(-.164, -.052, .010), .211, .071, cortex],
		[Vector3(-.158, .019, .013), .174, .076, aged],
		[Vector3(-.122, .082, .021), .149, .062, cortex],
		[Vector3(-.062, .119, .015), .124, .045, crest],
		[Vector3(.003, .131, .007), .130, .044, cortex],
		[Vector3(.070, .116, .000), .132, .048, cortex],
		[Vector3(.123, .079, -.001), .163, .063, crest],
		[Vector3(.158, .013, .004), .185, .070, cortex],
		[Vector3(.162, -.054, .011), .203, .067, aged],
		[Vector3(.143, -.116, .016), .192, .061, cortex],
		[Vector3(.130, -.173, .015), .0, .0, aged],
	], 2.6, shade)
	# 棘突斜向尾侧，根宽、刃薄，末端重新展宽成钝脊。
	_lobe(m, X, -Y, 10, [
		[Vector3(.000, .134, .101)],
		[Vector3(.000, .142, .071), .083, .041, aged],
		[Vector3(-.005, .156, -.006), .096, .063, cortex],
		[Vector3(-.010, .176, -.092), .073, .077, crest],
		[Vector3(-.006, .189, -.173), .044, .074, cortex],
		[Vector3(.002, .212, -.291), .034, .065, cortex],
		[Vector3(.014, .235, -.388), .044, .062, aged],
		[Vector3(.020, .248, -.434), .058, .053, crest],
		[Vector3(.023, .241, -.479), .043, .036, cortex],
		[Vector3(.016, .226, -.500), .0, .0, joint],
	], 1.78)
	for s:float in [-1., 1.]:
		# 横突的细颈从椎弓两侧伸出，末端有一圈肋骨关节凹。
		var offset := Z * (.023 * s)
		_lobe(m, Y, Z * s, 9, [
			[Vector3(.110 * s, .013, .016)],
			[Vector3(.145 * s, .025, .022), .063, .102, aged],
			[Vector3(.203 * s, .031, .005), .081, .128, cortex],
			[Vector3(.253 * s, .047, -.044) + offset, .059, .094, aged],
			[Vector3(.329 * s, .075, -.095) + offset, .043, .065, cortex],
			[Vector3(.397 * s, .105, -.128) + offset, .049, .080, cortex],
			[Vector3(.443 * s, .113, -.142) + offset, .066, .085, crest],
			[Vector3(.475 * s, .109, -.141) + offset, .051, .060, joint],
			[Vector3(.466 * s, .108, -.141) + offset, .033, .041, shade],
			[Vector3(.449 * s, .106, -.140) + offset, .0, .0, aged],
		], s * 1.32)
		# 上下关节突错位相扣。骨唇折回一小段，窝底比唇口更暗。
		for d:float in [-1., 1.]:
			var h := .50 if d > .0 else .367
			var shift := Vector3(-s * .017, .023, .0) * d
			_lobe(m, X, Y * d, 8, [
				[Vector3(.155 * s, .031, .044 * d)],
				[Vector3(.157 * s, .052, .090 * d), .062, .073, aged],
				[Vector3(.162 * s, .060, .164 * d), .083, .089, cortex],
				[Vector3(.159 * s, .052, .65 * h * d) + shift, .057, .060, aged],
				[Vector3(.157 * s, .048, .81 * h * d) + shift, .061, .071, cortex],
				[Vector3(.150 * s, .047, .932 * h * d) + shift, .081, .076, crest],
				[Vector3(.139 * s, .050, h * d) + shift, .063, .056, joint],
				[Vector3(.136 * s, .052, .988 * h * d) + shift, .044, .037, cleft],
				[Vector3(.132 * s, .049, .959 * h * d) + shift, .0, .0, joint],
			], d * 1.1 + s * .64)


# 半弓各层的 Z、Y、半宽和半厚。弓膝之后向射向反卷，弦槽低于外翻的梢钩。
const LIMB := [
	Vector4(.062, .000, .015, .016), Vector4(.083, .000, .020, .019),
	Vector4(.098, .002, .023, .020), Vector4(.112, .004, .024, .018),
	Vector4(.145, .007, .027, .016), Vector4(.178, .004, .027, .015),
	Vector4(.222, -.011, .025, .015), Vector4(.263, -.035, .023, .015),
	Vector4(.301, -.070, .021, .016), Vector4(.331, -.106, .019, .017),
	Vector4(.351, -.134, .018, .018), Vector4(.369, -.158, .017, .018),
	Vector4(.385, -.174, .016, .017), Vector4(.401, -.181, .015, .016),
	Vector4(.417, -.178, .014, .015), Vector4(.437, -.166, .013, .016),
	Vector4(.455, -.147, .012, .017), Vector4(.466, -.134, .012, .018),
	Vector4(.475, -.122, .010, .013), Vector4(.483, -.114, .014, .017),
	Vector4(.494, -.101, .010, .011), Vector4(.500, -.089, .003, .003),
]
const LIMB_SECTION := [
	Vector2(1, -.44), Vector2(1, .44), Vector2(.69, .89), Vector2(0, 1),
	Vector2(-.69, .89), Vector2(-1, .44), Vector2(-1, -.44),
	Vector2(-.68, -.84), Vector2(0, -1), Vector2(.68, -.84),
]


static func _limb(m:Relics.Carver, d:float, horn:Relics.Enamel, ivory:Relics.Enamel,
		lacquer:Relics.Enamel, thread:Relics.Enamel) -> void:
	var wood := [lacquer, m.gold, ivory, ivory, m.gold, lacquer, m.wood, horn, horn, m.wood]
	var nock := [ivory, m.glint, ivory, ivory, m.glint, ivory, m.bronze, horn, horn, m.bronze]
	var prev := PackedVector3Array()
	for i in LIMB.size():
		var q:Vector4 = LIMB[i]
		var p := Vector3(0., q.y, d * q.x)
		var ring := PackedVector3Array()
		for v:Vector2 in LIMB_SECTION:
			ring.append(p + X * (d * v.x * q.z) + Y * (v.y * q.w))
		for j in ring.size():
			var k := (j + 1) % ring.size()
			if i == 0:
				m.tri(p, ring[j], ring[k], horn)
				continue
			var coat:Relics.Enamel = nock[j] if i >= 13 else wood[j]
			if i in [2, 11, 18]:
				coat = thread
			elif i in [3, 19]:
				coat = m.gold
			m.quad(prev[j], ring[j], ring[k], prev[k], coat)
			if i == LIMB.size() - 1:
				m.tri(p, ring[k], ring[j], ivory)
		prev = ring


# 两侧贴骨沿弓胎起伏。菱形截面的内脊埋入木芯，外脊在两枚钉座之间收腰。
static func _splint(m:Relics.Carver, d:float, side:float, ivory:Relics.Enamel) -> void:
	const WIDTH := [.06, .48, .61, .46, .27, .34, .19, .04]
	var prev := PackedVector3Array()
	for i in WIDTH.size():
		var q:Vector4 = LIMB[3 + i]
		var p := Vector3(side * q.z, q.y, d * q.x)
		var height:float = WIDTH[i] * q.w
		var ridge := X * side * (height * .49)
		var border := Y * (side * d * height)
		var ring := PackedVector3Array([p + ridge, p + border, p - X * (.004 * side), p - border])
		for j in 4:
			var k := (j + 1) % 4
			if i == 0:
				m.tri(p, ring[j], ring[k], ivory)
			else:
				m.quad(prev[j], ring[j], ring[k], prev[k], ivory if j == 0 or j == 3 else m.bronze)
			if i == WIDTH.size() - 1:
				m.tri(p, ring[k], ring[j], ivory)
		prev = ring
	for i:int in [5, 8]:
		var stud:Vector4 = LIMB[i]
		var r := .0059 if i == 5 else .004
		var seat := Vector3((stud.z + .49 * r) * side, stud.y, d * stud.x)
		m.bead(seat, X * side, r, .59 * r, m.gold, 5)


static func _hornbow(m:Relics.Carver) -> void:
	var horn := Relics.Enamel.new("392823", .08, .0, .34)
	var lacquer := Relics.Enamel.new("68241d", .11, .03, .27)
	var leather := Relics.Enamel.new("492b26", .13, .0, .66)
	var ivory := Relics.Enamel.new("f4e3bc", .12, .0, .46)
	var thread := Relics.Enamel.new("ce3021", .18, .0, .56)
	var gut := Relics.Enamel.new("eac37f", .20, .0, .48)
	for d:float in [-1., 1.]:
		_limb(m, d, horn, ivory, lacquer, thread)
		for side:float in [-1., 1.]:
			_splint(m, d, side, ivory)
		# 弦耳从弓腹分开，绕过骨梢两侧，扣在反曲梢的束线槽中。
		var eye := Vector3(0., -.168, .455 * d)
		m.cord([eye, Vector3(.010, -.148, .466 * d), Vector3(.011, -.124, .475 * d),
			Vector3(0., -.108, .475 * d), Vector3(-.011, -.124, .475 * d),
			Vector3(-.010, -.148, .466 * d), eye], [.0032], gut, 4)
	# 髹漆护肩内收至皮握，朱丝绕握四匝，铜箍压住两头。
	m.turn(O, Z, [Vector2(0, -.084), Vector2(.023, -.081), Vector2(.026, -.072),
		Vector2(.025, -.064), Vector2(.021, -.059), Vector2(.021, .059),
		Vector2(.025, .064), Vector2(.026, .072), Vector2(.023, .081), Vector2(0, .084)],
		[horn, m.gold, lacquer, m.glint, leather, m.glint, lacquer, m.gold, horn], 8, .84)
	var spiral := []
	for i in 33:
		var a := i * TAU / 8.
		spiral.append(Vector3(.0177 * cos(a), .0211 * sin(a), lerpf(-.064, .064, i / 32.)))
	m.cord(spiral, [.0033], thread, 3)
	# 直弦仅在两膝接触弓腹，继而顺梢贴入弦耳。中央护弦的搭箭点在原点正后方。
	m.cord([Vector3(0, -.168, -.455), Vector3(0, -.185, -.437), Vector3(0, -.196, -.417),
		Vector3(0, -.200, -.401), Vector3(0, -.200, .401), Vector3(0, -.196, .417),
		Vector3(0, -.185, .437), Vector3(0, -.168, .455)], [.0036], gut, 5)
	m.turn(-Y * .20, Z, [Vector2(0, -.050), Vector2(.005, -.045), Vector2(.005, -.011),
		Vector2(.006, -.006), Vector2(.006, .006), Vector2(.005, .011),
		Vector2(.005, .045), Vector2(0, .050)], [gut, thread, m.gold, leather, m.gold, thread, gut], 5)


# Carver.finish 会按包围盒中心移位。角弓直接写入原坐标，保留握点和弦距。
static func _at_grip(m:Relics.Carver) -> ArrayMesh:
	var uv := PackedVector2Array()
	for p:Vector3 in m.vertices:
		uv.append(Vector2(.5 + p.x, .5 - p.z))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.vertices
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_COLOR] = m.colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = m.finishes
	var mesh := ArrayMesh.new()
	mesh.resource_name = "relic_hornbow"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
