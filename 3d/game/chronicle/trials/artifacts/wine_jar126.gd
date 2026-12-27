extends RefCounted
## 醉里藏身。原来的酒坛和接酒范围由符文显示，这里只接收两秒后的破坛及实际结算名单。
const Board = preload("res://chronicle/trials/level.gd")
const Craft = preload("res://chronicle/effects/craft.gd")
const Silks = preload("res://chronicle/effects/arts/silks.gd")
const Strand = preload("res://chronicle/trials/artifacts/wine_strand126.gd")
const SPLIT = preload("res://chronicle/trials/artifacts/wine_splinter126.gdshader")
const LIMIT := 3
const LIFE := .94
const UP := Vector3.UP
const HONEY := Color("efad49")
const GLEAM := Color("ffebb3")
const JADE := Color("41eea6")
const MINT := Color("c1ffd1")
const RUST := Color("f34319")

# 与场上酒坛共用制桶工序。桶盖、底托七根木条各自分离，桶壁沿原十六条接缝两两分组。
# 每组保留原轮廓、箍和木纹，补出劈开的浅色断面。UV2 指定刚体，整坛仍只提交一批。
class Cooper:
	extends "res://chronicle/terrain/baggage.gd"
	var pieces := PackedVector2Array()
	var plank := 0

	func _piece(start: int, id: int) -> void:
		pieces.resize(points.size())
		for i in range(start, points.size()):
			pieces[i] = Vector2(id, .0)

	func _side(p: Vector3) -> int:
		return 8 + (floori(atan2(p.x, p.z) * 8. / TAU) & 7)

	func block(center: Vector3, span: Vector3, dye: Color, tag := WOOD, orientation := Basis.IDENTITY) -> void:
		var start := points.size()
		super.block(center, span, dye, tag, orientation)
		if center.y < .1:
			plank += 1
			_piece(start, plank)

	func _lid(p: Vector3) -> void:
		var start := points.size()
		super._lid(p)
		super.turn(p, [[.0,.001],[.0,.224]], ELM, WOOD, 16)
		_piece(start, 0)

	func _rod(a: Vector3, b: Vector3, r: float, tint: Color, tag := CLOTH, n := 5) -> void:
		var start := points.size()
		super._rod(a, b, r, tint, tag, n)
		_piece(start, _side(a))

	func turn(base: Vector3, profile: Array, dye: Color, tag: int, n := 10, scale_z := 1., flute := .0) -> void:
		if n != 16 or base.y > .11:
			var start := points.size()
			super.turn(base, profile, dye, tag, n, scale_z, flute)
			_piece(start, _side(base))
			return
		var seam := profile.duplicate()
		if tag == WOOD:
			seam.append([.0,.13])
		else:
			seam.append([profile[-1][0],profile[-1][1] - .012])
			seam.append([profile[0][0],profile[0][1] - .012])
		for section in 8:
			var start := points.size()
			var rows := []
			for edge in seam:
				var line := PackedVector3Array()
				for k in 3:
					var a := (section * 2 + k) * TAU / n
					var rad: float = edge[1] * (1. + flute * cos(6. * a))
					line.append(base + Vector3(sin(a) * rad, edge[0], cos(a) * rad * scale_z))
				rows.append(line)
			var cut := Color("deab68") if tag == WOOD else dye
			for j in range((rows.size() >> 1) - 1):
				var k := rows.size() - 1 - j
				panel(rows[j][0], rows[j+1][0], rows[k-1][0], rows[k][0], cut, tag)
				panel(rows[k][2], rows[k-1][2], rows[j+1][2], rows[j][2], cut, tag)
			rows.append(rows[0])
			grid(rows, dye, tag)
			_piece(start, 8 + section)

	func finish() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = tags
		arrays[Mesh.ARRAY_TEX_UV2] = pieces
		arrays[Mesh.ARRAY_INDEX] = faces
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

class Burst:
	var point: Vector2
	var at: Vector3
	var reach: float
	var seed: float
	var age := .0
	var healed: Array[SagaUnit] = []
	var struck := PackedVector3Array()

var live: Array[Burst] = []
var shards: Craft.Pool
var count := 0

func _init(host: Node3D) -> void:
	shards = Craft.Pool.new(host, Cooper.new().wine(false), SPLIT, LIMIT)
	shards.group.name = "WineStaves"
	shards.group.extra_cull_margin = 4.
	shards.group.material_override.set_shader_parameter("timber", preload("res://materials/heartwood.png"))
	shards.group.material_override.set_shader_parameter("pine", preload("res://materials/ground126_pine.png"))

func burst(stage, point: Vector2, data: Dictionary) -> void:
	var item := Burst.new()
	item.point = point
	item.at = stage.region.world(point)
	item.reach = clampf(float(data.get("radius", 75.)) / Board.SCALE, 1., 4.7)
	count += 1
	item.seed = fmod(count * 2.39996 + point.x * .014, TAU)
	for actor in data.get("healed", []):
		if is_instance_valid(actor):
			item.healed.append(actor)
	for foe in data.get("struck", []):
		# 命中可在最后一击，保留倒下时的落点，但不能靠溅出的红光探出藏身处。
		if not is_instance_valid(foe) or foe._invis_t > .0 or foe.hidden_in_reeds or not stage.cues.seen(foe.position):
			continue
		var hit: Vector3 = stage.region.world(foe.position)
		item.struck.append(hit + UP * (stage.dimensions(foe).y * .47))
	if live.size() >= LIMIT:
		live.pop_front()
	live.append(item)

func tick(root, dt: float, lean: bool, zoom: float) -> void:
	if live.is_empty():
		return
	for i in range(live.size() - 1, -1, -1):
		var item := live[i]
		item.age += dt
		if item.age >= LIFE:
			live.remove_at(i)
			continue
		if not root.stage.eye.contains(item.point, 118.) or not root.stage.cues.seen(item.point):
			continue
		if item.age < .92:
			shards.put(item.at, Basis.IDENTITY, Color.WHITE, item.age, item.seed)
		_spread(root, item, lean, 1. + .72 * zoom)
		_contacts(root.stage, root._ink, item, lean, 1. + .57 * zoom)
	shards.commit()

func _spread(root, item: Burst, lean: bool, size: float) -> void:
	var t := item.age
	var origin := item.at + UP * .58
	var start := Vector3.RIGHT.rotated(UP, item.seed)
	if t < .134:
		root._ink.puff(origin, 1.98 * size, GLEAM, .72 * (1. - t / .134), 0, t)
	root._splash(item.at + UP * .033, start, t, item.seed, 1.35)
	# 三高三低交错。酒股从木片之间冲出，弧尾收窄，落点所及才留下短痕。
	for i in (4 if lean else 6):
		var a := item.seed + 2.39996 * i
		var axis := Vector3(cos(a), .0, sin(a))
		var side := axis.cross(UP)
		var reach := item.reach * (.48 + .26 * sin(a * 1.74) + .087 * (i % 2))
		var duration := .364 + .078 * cos(a * 1.35)
		var u := t / duration
		var land := item.at + axis * reach + UP * .033
		if u >= 1.:
			root._splash(land, axis, t - duration, a, .84)
			continue
		var base := origin + axis * .184
		var rise := 2.57 + 1.17 * cos(a * 1.72)
		var fade := 1. - smoothstep(.68, 1., u)
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 6:
			var q := k * .2
			var f := lerpf(u * smoothstep(.12, .96, u), u, q)
			var p := base.lerp(land, f) + (UP * rise + side * .47) * (f * (1. - f))
			var width := (.103 + .032 * sin(a + q * 8.)) * size * fade
			path.append(p)
			radii.append(maxf(.006, width * (.54 + .46 * sin(q * PI))))
			if k > 0:
				root._ink.ribbon(path[k-1], p, width * 3.6, HONEY, .64 * fade, 2, t)
		Strand.lay(root._stream, path, radii, a + t)
		var travel := land - base + UP * rise * (1. - 2. * u)
		root._bead(path[-1], travel, .14 * size, 1.69, .94)
		for j in (2 if lean else 5):
			var spin := a + 2.49 * j
			var dv := side * (.87 * sin(spin)) + axis * (.64 * cos(spin))
			var p := path[-1] + dv * u + UP * (2.48 * cos(spin * .72) * u * (1. - u))
			root._bead(p, travel + dv, (.091 + .034 * cos(spin)) * size, 1.45, .94)

func _contacts(stage, ink: Silks, item: Burst, lean: bool, size: float) -> void:
	var t := item.age
	# 赤色短刺钉在受创当刻的位置，避免追随尸体。交战拥挤时保留每个命中点，减省火星。
	if t < .28:
		var faint := 1. - smoothstep(.08, .28, t)
		for i in item.struck.size():
			var at := item.struck[i]
			var away := (at - item.at).slide(UP).normalized()
			var side := away.cross(UP)
			if away.is_zero_approx():
				away = Vector3.RIGHT
				side = Vector3.BACK
			var tip := at + away * (t * 2.6)
			ink.ribbon(tip - away * .51, tip + UP * .37, .235 * size, RUST, faint, 6, t)
			if i < (4 if lean else 10):
				ink.puff(at, .84 * size, HONEY, faint, 0, t)
				ink.ribbon(tip, tip + side * .37 - UP * .24, .125 * size, RUST, faint, 6, t)
	if t >= .81:
		return
	# 只有实际回了气血的好汉才接到青金两股酒气。先从坛口送到腰间，再沿身体两侧上扬。
	var u := t / .81
	var fade := 1. - smoothstep(.59, 1., u)
	for who in item.healed:
		if not is_instance_valid(who) or who.hp <= .0 or not stage.in_sight(who):
			continue
		var floor_at: Vector3 = stage.region.world(who.position)
		var tall: float = stage.dimensions(who).y
		var waist := floor_at + UP * (tall * .48)
		var travel := smoothstep(.0, .29, u)
		if travel < 1.:
			var start := item.at + UP * .65
			var end := start.lerp(waist, travel) + UP * (1.36 * travel * (1. - travel))
			var back := start.lerp(waist, maxf(.0, travel - .54))
			ink.ribbon(back, end, .29 * size, JADE, fade, 2, t)
			ink.puff(end, .79 * size, MINT, fade, 0, t)
		if u < .092:
			continue
		for sign_x in [-1., 1.]:
			var before := waist
			for k in 6:
				var f := clampf((u - .084) * 1.24 - (5 - k) * .082, .0, 1.)
				var radial := Vector3.RIGHT.rotated(UP, item.seed + f * 4.37)
				var p := floor_at + UP * (tall * (.22 + f * .93))
				p += radial * sign_x * (.46 + .25 * sin(PI * f)) * size
				if k > 0:
					ink.ribbon(before, p, (.23 + k * .023) * size, JADE, fade, 6, t)
					if not lean:
						ink.ribbon(before, p, .087 * size, MINT, .92 * fade, 0, t)
				before = p
			ink.puff(before, .75 * size, MINT, fade, 0, t)
