extends RefCounted
## 关胜的幽舸。船体 +Z 朝艏、+Y 朝天，硬帆 +Z 朝桅顶、+Y 受风鼓起。
## 以十份为完整长度，入库时换算为单位模型。帆、划桨由演出层独立控制。
const KEYS := ["warhull", "junk_sail"]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
enum { TAR, HULL, TEAK, DECK, RAIL, GILT, BRASS, RUST, JADE, EYE, ROPE, ROOF, SILK, CANVAS, WEFT, HEM }
const PAINT := [
	[Color("182834"), .18, .12, .62], [Color("21414b"), .28, .13, .48],
	[Color("594338"), .08, .01, .62], [Color("926c48"), .11, .01, .54],
	[Color("783523"), .12, .17, .42], [Color("f2ba68"), .1, .77, .28],
	[Color("ae7435"), .16, .74, .38], [Color("683f25"), .08, .61, .51],
	[Color("31716c"), .41, .28, .27], [Color("a5f6dd"), .59, .11, .22],
	[Color("bc9563"), .09, .0, .78], [Color("365667"), .23, .13, .43],
	[Color("af483b"), .12, .0, .64], [Color("689c9c"), .54, .0, .73],
	[Color("80b1ad"), .46, .0, .7], [Color("264e5b"), .32, .0, .77],
]

class Shipyard:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var surfaces := PackedVector2Array()
	var indices := PackedInt32Array()
	var tints := PackedColorArray()
	var material := PackedVector2Array()

	func _init() -> void:
		for row:Array in PAINT:
			var c:Color = row[0]
			tints.append(Color(c.srgb_to_linear(), row[1]))
			material.append(Vector2(row[2], row[3]))

	func vertex(p:Vector3, n:Vector3, dye:int) -> void:
		vertices.append(p * .1)
		normals.append(n)
		colors.append(tints[dye])
		surfaces.append(material[dye])

	func tri(a:Vector3, b:Vector3, c:Vector3, dye:int) -> void:
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1.0e-17:
			return
		n = n.normalized()
		var start := vertices.size()
		vertex(a, n, dye)
		vertex(b, n, dye)
		vertex(c, n, dye)
		indices.append(start)
		indices.append(start + 1)
		indices.append(start + 2)

	func quad(a:Vector3, b:Vector3, c:Vector3, d:Vector3, dye:int) -> void:
		var n := (d - b).cross(c - a)
		if n.length_squared() < 1.0e-17:
			return
		n = n.normalized()
		var start := vertices.size()
		vertex(a, n, dye)
		vertex(b, n, dye)
		vertex(c, n, dye)
		vertex(d, n, dye)
		indices.append(start)
		indices.append(start + 1)
		indices.append(start + 2)
		indices.append(start + 2)
		indices.append(start + 3)
		indices.append(start)

	# 船骨、缆绳、帆骨可以共用两端不同半径的直材。
	func rod(a:Vector3, b:Vector3, r:float, dye:int, facets:int = 5, tip:float = -1.0) -> void:
		var axis := a.direction_to(b)
		if axis.is_zero_approx():
			return
		var x := axis.cross(Y if absf(axis.y) < .95 else Z).normalized()
		var y := axis.cross(x)
		var end_r := r if tip < .0 else tip
		var prev := x
		for j in range(1, facets + 1):
			var angle := TAU * j / facets
			var edge := x * cos(angle) + y * sin(angle)
			var p := a + prev * r
			var q := a + edge * r
			if end_r > .0:
				quad(p, q, b + edge * end_r, b + prev * end_r, dye)
			else:
				tri(p, q, b, dye)
			if r > .048:
				tri(a, q, p, dye)
			if end_r > .048:
				tri(b, b + prev * end_r, b + edge * end_r, dye)
			prev = edge

	func bake(label:String) -> ArrayMesh:
		# 桁杆外径略超出帆边。按最外缘定长，桅脚和桅尖落在模型轴的两端。
		if label == "junk_sail":
			var rear := INF
			var tip := -INF
			for p in vertices:
				rear = minf(rear, p.z)
				tip = maxf(tip, p.z)
			var offset := Vector3.BACK * ((tip + rear) * .5)
			for i in vertices.size():
				vertices[i] = (vertices[i] - offset) / (tip - rear)
		var uv := PackedVector2Array()
		uv.resize(vertices.size())
		for i in vertices.size():
			uv[i] = Vector2(.5 + vertices[i].x, .5 - vertices[i].z)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = surfaces
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.resource_name = label
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

static func build(key:String) -> ArrayMesh:
	var ship := Shipyard.new()
	match key:
		"warhull":
			_strakes(ship)
			_prow(ship)
			_cabin(ship)
			_rigging(ship)
		"junk_sail":
			_sail(ship)
		_:
			return ArrayMesh.new()
	return ship.bake(key)

# 肋位依次给出纵坐标、甲板半宽、舷高、龙骨高。舷侧由水下收底向上外撇。
const FRAMES := [
	Vector4(-4.58, .82, 1.16, .04), Vector4(-4.13, 1.12, 1.04, -.22),
	Vector4(-3.04, 1.34, .83, -.45), Vector4(-1.76, 1.44, .72, -.53),
	Vector4(-.37, 1.49, .69, -.59), Vector4(.91, 1.47, .7, -.55),
	Vector4(2.26, 1.31, .78, -.43), Vector4(3.32, .98, .94, -.27),
	Vector4(4.05, .59, 1.19, -.03), Vector4(4.53, .19, 1.54, .49),
]

static func _rib(frame:Vector4, s:float) -> PackedVector3Array:
	var span := X * (frame.y * s)
	var top := Y * frame.z
	var keel := Y * frame.w
	var z := Z * frame.x
	return PackedVector3Array([
		z + keel, z + span * .57 + keel.lerp(top, .11), z + span * .86 + keel.lerp(top, .38),
		z + span * .94 + keel.lerp(top, .53), z + span * .972 + keel.lerp(top, .71),
		z + span + top - Y * .16, z + span * 1.018 + top - Y * .085, z + span + top,
		z + span * .92 + top, z + top + Y * .025,
	])

static func _strakes(m:Shipyard) -> void:
	const STRIPS := [TAR, HULL, TEAK, HULL, JADE, BRASS, RAIL, DECK, TEAK]
	for s:float in [-1.0, 1.0]:
		var prev := _rib(FRAMES[0], s)
		for i in range(1, FRAMES.size()):
			var edge := _rib(FRAMES[i], s)
			for j in STRIPS.size():
				m.quad(prev[j], edge[j], edge[j + 1], prev[j + 1], STRIPS[j])
			for j in 4:
				var t := (j + .34) * .25
				var a := prev[8].lerp(prev[9], t) + Y * .008
				var b := edge[8].lerp(edge[9], t) + Y * .008
				m.quad(a, b, b + X * .019, a + X * .019, DECK)
			var post := edge[7]
			var cap := post + Y * .28
			if i > 1:
				m.rod(prev[7] + Y * .28, cap, .034, RAIL, 5)
				m.rod(prev[7] + Y * .145, post + Y * .145, .019, BRASS, 4)
			m.rod(post, cap + Y * .04, .041, RAIL)
			m.rod(cap + Y * .01, cap + Y * .11, .055, GILT, 6, .011)
			if i > 1 and i < 8:
				# 舷板外铆钉和斜撑，避开前后翘起的端板。
				m.rod(edge[2], edge[6], .036, RUST, 4)
				m.rod(edge[5], edge[5] + X * s * .059, .053, BRASS, 6, .042)
			prev = edge
		# 桨架间挂三面髹漆船盾，留出操桨的活动区间。
		for j in 3:
			var z := 1.29 - j * 1.12
			var center := Vector3((1.47 - .047 * z * z) * s, .57, z)
			var face := Vector3(s, .21, z * .071).normalized()
			m.rod(center - face * .037, center + face * .024, .198, BRASS, 9, .19)
			m.rod(center + face * .025, center + face * .073, .157, SILK, 9, .108)
			m.rod(center + face * .074, center + face * .114, .071, GILT, 7, .023)
	for i:int in [0, FRAMES.size() - 1]:
		var right := _rib(FRAMES[i], 1.0)
		var left := _rib(FRAMES[i], -1.0)
		m.tri(right[0], left[1], right[1], TAR)
		for j in range(1, 7):
			m.quad(right[j], left[j], left[j + 1], right[j + 1], STRIPS[j])
		m.tri(left[8], right[8], right[9], DECK)
		m.rod(right[7], left[7], .045, BRASS)
	# 艉舵与横舵柄
	m.rod(Vector3(0, -.46, -4.82), Vector3(0, 1.59, -4.58), .076, TEAK, 6)
	m.rod(Vector3(.0, 1.54, -4.58), Vector3(.56, 1.33, -4.07), .048, BRASS)
	for s:float in [-1.0, 1.0]:
		var x := X * s * .055
		m.quad(x + Vector3(0, .52, -4.76), x + Vector3(0, -.16, -4.57),
			x + Vector3(0, -.63, -4.96), x + Vector3(0, .25, -5.0), RAIL)

# 艏柱作兽首。眼眶沿外撇的舷板安装，下颌夹住撞角，卷须后掠。
static func _prow(m:Shipyard) -> void:
	m.rod(Vector3(0, .24, 4.16), Vector3(0, 1.91, 4.62), .138, RAIL, 7, .18)
	m.rod(Vector3(0, .68, 4.18), Vector3(0, 1.08, 5.0), .192, BRASS, 7, .013)
	m.rod(Vector3(0, 1.84, 4.58), Vector3(0, 1.69, 4.95), .21, JADE, 8, .139)
	m.rod(Vector3(0, 1.53, 4.57), Vector3(0, 1.47, 4.87), .142, RUST, 6, .099)
	for s:float in [-1.0, 1.0]:
		var horn := Vector3(.145 * s, 1.86, 4.52)
		var brow := Vector3(.27 * s, 2.18, 4.26)
		m.rod(horn, brow, .081, BRASS, 6, .056)
		m.rod(brow, brow + Vector3(.18 * s, .09, -.42), .057, GILT, 5, .0)
		m.rod(horn, horn + Vector3(.117 * s, .01, .22), .067, GILT, 6, .042)
		m.rod(Vector3(.111 * s, 1.74, 4.81), Vector3(.125 * s, 1.53, 4.82), .057, GILT, 6, .0)
		var eye := Vector3(.596 * s, .892, 4.036)
		var face := Vector3(s, .09, .71).normalized()
		var axis := Vector3(.71 * s, .0, -1.0).normalized()
		m.rod(eye - face * .062, eye + face * .042, .241, BRASS, 10, .224)
		m.rod(eye + face * .043, eye + face * .061, .179, EYE, 10, .16)
		m.rod(eye + face * .062, eye + face * .08, .107, TAR, 8, .083)
		m.rod(eye + face * .082 + Y * .04, eye + face * .104 + Y * .04, .027, EYE)
		var cheek := eye + axis * .18 + Y * .16
		var curl := Vector3(.99 * s, 1.03, 3.39)
		m.rod(cheek, curl, .051, GILT, 5, .037)
		m.rod(curl, Vector3(1.17 * s, .84, 2.94), .038, BRASS, 5, .0)
		m.rod(Vector3(.19 * s, 1.47, 4.62), Vector3(.54 * s, 1.39, 4.22), .051, GILT, 5, .031)

# 后楼为三开间。窗格、挑檐和瓦脊分层，低视角下仍能看到檐口的暗面。
static func _cabin(m:Shipyard) -> void:
	const CENTER := Vector3(0, .79, -3.14)
	for a in 4:
		var theta := PI * a * .5
		var d := Vector3(cos(theta), .0, sin(theta))
		var across := d.cross(Y)
		var sill := CENTER + d * .81
		var outer := sill + d * .27 + Y * 1.14
		var peak := CENTER + Y * 1.72
		m.quad(sill - across * .81 - Y * .065, sill + across * .81 - Y * .065,
			sill + across * .81 + Y * 1.13, sill - across * .81 + Y * 1.13, RAIL)
		for j in 3:
			var base := sill + across * (.53 * (j - 1.0)) + Y * .412 + d * .022
			m.quad(base - across * .214, base + across * .214, base + across * .214 + Y * .373, base - across * .214 + Y * .373, HULL)
			m.rod(base + d * .014, base + d * .014 + Y * .4, .021, BRASS, 4)
			m.rod(base - across * .22 + Y * .18, base + across * .22 + Y * .18, .019, TEAK, 4)
		for j in 4:
			var post := sill + across * (.54 * (j - 1.5))
			if j < 3:
				m.rod(post, post + Y * 1.19, .059, BRASS if j == 0 else RAIL, 5)
			# 四根挑梁向外托住檐根，屋面曲线随角柱升高。
			var rise := .17 * pow((j - 1.5) * .5, 2.0)
			m.rod(post + Y * .93, post + d * .21 + Y * (1.096 + rise), .049, TEAK, 4)
		m.rod(sill - across * .84 + Y * .84, sill + across * .84 + Y * .84, .047, BRASS)
		m.rod(sill - across * .89 + Y * 1.05, sill + across * .89 + Y * 1.05, .066, RUST, 4)
		var prev := outer - across * 1.08 + Y * .17
		var inner := CENTER + (d - across) * .636 + Y * 1.29
		for j in range(1, 7):
			var t := (j - 3.0) / 3.0
			var lip := outer + across * (1.08 * t) + Y * (.17 * t * t)
			var rafter := CENTER + (d + across * t) * .636 + Y * 1.29
			m.quad(prev, lip, rafter, inner, ROOF if j % 2 else HULL)
			m.tri(inner, rafter, peak, ROOF)
			m.quad(prev, lip, lip - Y * .062, prev - Y * .062, BRASS)
			m.quad(prev - Y * .062, lip - Y * .062, rafter - Y * .062, inner - Y * .062, TEAK)
			if j == 6:
				var angle := (d + across).normalized()
				m.rod(peak, rafter, .053, JADE, 6)
				m.rod(rafter, lip, .051, GILT, 5, .023)
				m.rod(lip, lip + angle * .14 + Y * .15, .043, BRASS, 5, .0)
			prev = lip
			inner = rafter
	m.rod(CENTER + Y * 1.67, CENTER + Y * 1.91, .117, BRASS, 7, .03)

static func _rigging(m:Shipyard) -> void:
	var mast := Y * .72
	var head := Y * 5.88
	m.rod(mast, head, .098, TEAK, 9, .049)
	m.rod(Y * .69, Y * 1.18, .164, RUST, 8, .12)
	for height:float in [1.16, 1.31, 5.36, 5.62, 5.84]:
		m.rod(Y * height, Y * (height + .065), .117 if height < 1.4 else .076, BRASS, 7)
	m.rod(head, head + Y * .21, .083, GILT, 7, .0)
	for s:float in [-1.0, 1.0]:
		var aft := Vector3(1.37 * s, .91, -1.69)
		var bow := Vector3(.89 * s, 1.14, 3.41)
		m.rod(head - Y * .34, aft, .017, ROPE, 4)
		m.rod(head - Y * .23, bow, .013, ROPE, 4)
		m.rod(aft, aft - X * .42 * s + Z * .24 - Y * .18, .066, TEAK, 5)
		# 前甲板双缆柱
		var bitt := Vector3(.64 * s, .84, 2.71)
		m.rod(bitt, bitt + Y * .34, .061, TEAK)
		m.rod(bitt + Y * .31, bitt + Y * .39, .093, BRASS, 6)
		m.rod(bitt + Y * .24, bow, .028, ROPE, 4)
	m.rod(head - Y * .04, Vector3(0, 1.89, 4.52), .019, ROPE, 4)

# 硬帆逐层收分。帆条间有吃风弧度，帆骨贴弧走，顶桁向外昂起。
static func _cloth(u:float, v:float) -> Vector3:
	var left := -4.54 + .63 * v + 1.15 * v * v
	var right := 4.44 + .39 * sin(PI * v) - .42 * v
	var belly := sin(u * PI) * (.42 + .61 * sin(PI * v))
	var pressure := .097 * sin(TAU * v * 8.0 - PI * .5) + .114
	var rake := (u - .5) * (.18 + .91 * v)
	return Vector3(lerpf(left, right, u), belly + pressure * sin(PI * u), -4.89 + v * 9.33 + rake)

static func _sail(m:Shipyard) -> void:
	const N := 10
	const ROWS := 8
	for row in ROWS:
		for j in 2:
			var lo := (row + .5 * j) / ROWS
			var hi := lo + .5 / ROWS
			for i in N:
				var l := float(i) / N
				var r := float(i + 1) / N
				var dye := HEM if i == 0 or i == N - 1 else (CANVAS if row % 2 else WEFT)
				m.quad(_cloth(l, lo), _cloth(r, lo), _cloth(r, hi), _cloth(l, hi), dye)
		for u:float in [.0, 1.0]:
			var p := _cloth(u, float(row) / ROWS)
			var q := _cloth(u, float(row + 1) / ROWS)
			m.rod(p, q, .039, ROPE, 4)
			if u == 1.0 and row % 2 == 1:
				m.rod(p, _cloth(.53, float(row + 1) / ROWS) - Y * .17, .024, ROPE, 4)
	for j in range(ROWS + 1):
		var v := float(j) / ROWS
		var major := j == 0 or j == ROWS
		var prev := _cloth(.0, v) - X * .17
		for i in range(1, N + 1):
			var next := _cloth(float(i) / N, v)
			if i == N:
				next += X * .17
			m.rod(prev, next, .072 if major else .044, BRASS if major else TEAK, 4)
			prev = next
	# 双面压出水纹抱月徽，弯曲度与帆面一致。
	for s:float in [-1.0, 1.0]:
		var above := Y * .068 * s
		for i in 18:
			var a := TAU * i / 18.0
			var b := TAU * (i + 1) / 18.0
			var r := .159 + .038 * sin(a)
			var r2 := .159 + .038 * sin(b)
			var p := _cloth(.49 + .23 * cos(a), .51 + .191 * sin(a))
			var q := _cloth(.49 + .23 * cos(b), .51 + .191 * sin(b))
			var f := _cloth(.49 + r * cos(a), .51 + .846 * r * sin(a))
			var g := _cloth(.49 + r2 * cos(b), .51 + .846 * r2 * sin(b))
			m.quad(p + above, q + above, g + above, f + above, GILT)
		for i in 7:
			var a := .245 + .067 * i
			var b := a + .067
			var w := .417 + .018 * sin(a * 29.1)
			var w2 := .417 + .018 * sin(b * 29.1)
			m.quad(_cloth(a, w) + above * 1.21, _cloth(b, w2) + above * 1.21,
				_cloth(b, w2 + .029) + above * 1.21, _cloth(a, w + .029) + above * 1.21, HEM)
