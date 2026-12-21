extends RefCounted
## 只读当前可见受控者的骨点和战斗计时。每个部位最多一个实体，每帧整批提交。
## 不保存施法者、朝向、历史位置或效果倒计时。重读进度或净化后的第一帧即可重建。
const Craft = preload("res://chronicle/effects/craft.gd")
const Cloth = preload("res://chronicle/effects/arts/conditions.gdshader")
const STUN := 1
const TAUNT := 2
const BLIND := 4
const SILENCE := 8
const DISARM := 16
const ROOT := 32
const NAMES := {STUN:"Temple", TAUNT:"Crest", BLIND:"Veil", SILENCE:"Seal", DISARM:"Fetter", ROOT:"Vine"}
const SIDES := [-1., 1.]
const UP := Vector3.UP
const FRONT := Vector3.BACK
const GOLD := Color("ec981c")
const LIGHT := Color("fff2b1")
const IRON := Color("415171")
const STEEL := Color("79c5f0")
const INK := Color("332850")
const WAX := Color("d03d25")
const JADE := Color("1f995b")
const ROPE := Color("794424")
const LIMIT := 512
var pools := {}
var shown := {}
var dropped := 0

# 变截面实心折带，含封口、法线、沿程纹理和饰边。每类仅一个静态网格。
# 点的 w 为半宽，厚度由 depth 决定。环件采用首尾相接的截面。
class Forge:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var coords := PackedVector2Array()
	var surface := PackedVector2Array()
	var faces := PackedInt32Array()

	func path(points: Array, color: Color, normal: Vector3, depth: float, metal: float, sway: float, facets: int = 6, loop: bool = false) -> void:
		var start := vertices.size()
		var n := points.size()
		var pigment := color.srgb_to_linear()
		for i in n:
			var knot: Vector4 = points[i]
			var after: Vector4 = points[(i + 1) % n] if loop else points[mini(n - 1, i + 1)]
			var before: Vector4 = points[(i + n - 1) % n] if loop else points[maxi(0, i - 1)]
			var along := Vector3(after.x - before.x, after.y - before.y, after.z - before.z).normalized()
			var wide := along.cross(normal).normalized()
			if wide.is_zero_approx():
				wide = along.cross(Vector3.RIGHT if absf(along.x) < .9 else Vector3.UP).normalized()
			var thin := wide.cross(along)
			var center := Vector3(knot.x, knot.y, knot.z)
			var u := float(i) / float(n if loop else n - 1)
			for j in facets:
				var angle := TAU * float(j) / facets
				var x := cos(angle)
				var y := sin(angle)
				vertices.append(center + (wide * x + thin * y * depth) * knot.w)
				normals.append((wide * x + thin * y / depth).normalized())
				colors.append(pigment)
				coords.append(Vector2(u, x))
				surface.append(Vector2(metal, sway * (1. if loop else u)))
				if i == n - 1 and not loop:
					continue
				var a := start + i * facets
				var b := start + ((i + 1) % n) * facets
				var k := (j + 1) % facets
				faces.append_array(PackedInt32Array([a + j, a + k, b + j, a + k, b + k, b + j]))
		if not loop:
			var end := start + (n - 1) * facets
			for k in range(1, facets - 1):
				faces.append_array(PackedInt32Array([start, start + k + 1, start + k, end, end + k, end + k + 1]))

	func oval(at: Vector3, x: Vector3, y: Vector3, radius: float, tone: Color, segments: int = 10) -> void:
		var points: Array = []
		for i in segments:
			var angle := float(i) * TAU / segments
			var p := at + x * cos(angle) + y * sin(angle)
			points.append(Vector4(p.x, p.y, p.z, radius))
		path(points, tone, x.cross(y).normalized(), .94, .78, .0, 5, true)

	func finish() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = coords
		arrays[Mesh.ARRAY_TEX_UV2] = surface
		arrays[Mesh.ARRAY_INDEX] = faces
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

# 铜簧受击后在两鬓打颤，后半圈的短弧只从脑后掠过。
func _daze(f: Forge) -> void:
	for s: float in SIDES:
		var arc: Array = []
		for i in 18:
			var t := i / 17.
			var theta := t * 1.34 * TAU - .37
			var r := lerpf(.201, .043, t)
			arc.append(Vector4(s * (.409 + r * sin(theta)), .041 + .73 * r * cos(theta),
				.106 + .093 * sin(theta) + .079 * t, .021 + .015 * sin(PI * t)))
		f.path(arc, GOLD, FRONT, .85, .67, s * .17)
		f.path([Vector4(.24*s, -.03, -.147, .007), Vector4(.4*s, .013, -.116, .029),
			Vector4(.51*s, .12, -.03, .032), Vector4(.54*s, .16, .04, .012)], LIGHT, FRONT, .76, .51, .13*s)

# 赤铜逆鳞从颈侧折起，形状和搏动不指向嘲讽来源。
func _barbs(f: Forge) -> void:
	for s: float in SIDES:
		f.path([Vector4(.26*s, -.33, .01, .025), Vector4(.41*s, -.261, .14, .079),
			Vector4(.55*s, -.094, .125, .085), Vector4(.54*s, .068, .02, .054),
			Vector4(.44*s, .193, -.051, .005)], Color("ec4423"), FRONT, .54, .36, .36*s)
		f.path([Vector4(.397*s, -.33, .148, .018), Vector4(.522*s, -.235, .156, .05),
			Vector4(.679*s, -.026, .04, .006)], Color("ff8e37"), FRONT, .68, .61, .64*s)
		f.path([Vector4(.44*s, -.174, .185, .011), Vector4(.491*s, -.085, .177, .028),
			Vector4(.478*s, .026, .093, .004)], GOLD, FRONT, .63, .81, .22*s, 4)

# 障目只在眼角散开两层青黑羽翳，保留眼前和面部中央的空隙。
func _veil(f: Forge) -> void:
	for s: float in SIDES:
		f.path([Vector4(.134*s, .073, .196, .014), Vector4(.25*s, .058, .218, .066),
			Vector4(.361*s, -.019, .133, .09), Vector4(.505*s, -.058, .013, .075),
			Vector4(.586*s, .046, -.12, .007)], INK, FRONT, .41, .07, .91*s)
		f.path([Vector4(.185*s, .051, .241, .008), Vector4(.33*s, .074, .204, .03),
			Vector4(.498*s, .017, .071, .026), Vector4(.627*s, .132, -.076, .006)], Color("9781d8"), FRONT, .52, .29, .74*s)
		f.path([Vector4(.238*s, .0, .192, .009), Vector4(.331*s, -.106, .121, .054),
			Vector4(.422*s, -.158, .016, .051), Vector4(.479*s, -.219, -.035, .006)], Color("615197"), FRONT, .35, .06, .96*s)

# 双道封条顺衣襟交叉。纸条有折边，朱砂印嵌在铜框内。
func _seals(f: Forge) -> void:
	for s: float in SIDES:
		f.path([Vector4(-.244*s, .158, -.066, .053), Vector4(-.165*s, .124, .013, .069),
			Vector4(.02*s, -.012, .068 + .021*s, .071), Vector4(.193*s, -.173, .029, .063),
			Vector4(.239*s, -.273, .047, .052)], LIGHT if s > .0 else Color("c8a1ec"), FRONT, .26, .05, .43*s, 8)
		f.path([Vector4(.126*s, -.106, .081, .014), Vector4(.175*s, -.145, .064, .016),
			Vector4(.207*s, -.194, .05, .006)], Color("6f375c"), FRONT, .48, .04, .36*s, 4)
	f.path([Vector4(.0, -.012, .095, .118), Vector4(.0, -.012, .146, .118),
		Vector4(.0, -.012, .16, .093)], WAX, UP, 1., .12, .0, 8)
	f.oval(Vector3(.0, -.012, .158), Vector3.RIGHT * .102, UP * .102, .012, GOLD, 8)
	f.path([Vector4(-.05, -.018, .169, .011), Vector4(-.017, .018, .169, .013),
		Vector4(.014, -.036, .169, .011), Vector4(.046, .009, .17, .009)], GOLD, FRONT, .67, .69, .0, 4)

# 护腕上挂一枚朝外的搭扣。断开的半环与完整链环互相垂直。
func _shackle(f: Forge) -> void:
	f.oval(Vector3.ZERO, Vector3.RIGHT * .142, FRONT * .142, .057, IRON, 12)
	f.oval(UP * .049, Vector3.RIGHT * .144, FRONT * .144, .021, STEEL, 12)
	f.oval(Vector3(.01, -.139, .157), Vector3.RIGHT * .084, UP * .12, .031, GOLD)
	f.oval(Vector3(.016, -.312, .157), Vector3(.041, 0., .077), UP * .107, .031, STEEL)
	f.path([Vector4(.035, -.504, .17, .031), Vector4(.076, -.459, .17, .032),
		Vector4(.072, -.397, .17, .034), Vector4(.019, -.367, .172, .034),
		Vector4(-.047, -.389, .166, .031), Vector4(-.068, -.451, .151, .031)], STEEL, FRONT, .96, .83, .0)

# 反向绞合的根须，一端扎土，一端收至小腿。短枝从根须的实际节点长出。
func _vines(f: Forge) -> void:
	for s: float in SIDES:
		var stem: Array = []
		for i in 24:
			var t := i / 23.
			var angle := TAU * s * (1.18 * t + .28)
			var r := .559 - .214 * t + .049 * sin(3. * angle + .61 * s)
			var out := Vector3(cos(angle), .0, sin(angle))
			var side := out.cross(UP)
			var p := out * r + UP * (-.032 + .596 * t + .046 * cos(2. * angle) + .029 * sin(5. * angle))
			stem.append(Vector4(p.x, p.y, p.z, .049 - .024 * t + .006 * cos(4. * angle)))
			if i in [6, 14, 20]:
				var a := p + out * .073 - side * (.046 * s) + UP * .095
				var b := p + out * .132 - side * (.057 * s) + UP * .137
				var tip := p + out * .157 - side * (.146 * s) + UP * .247
				f.path([Vector4(p.x, p.y, p.z, .008), Vector4(a.x, a.y, a.z, .037),
					Vector4(b.x, b.y, b.z, .053), Vector4(tip.x, tip.y, tip.z, .002)],
					Color("83cd42") if i != 14 else Color("46ae4f"), out + UP, .39, .06, .41, 5)
				if i != 20:
					var foot := p + out * .157 + side * .11 * s
					var middle := p.lerp(foot, .66) + side * .056 * s
					f.path([Vector4(foot.x, -.061, foot.z, .013), Vector4(middle.x, p.y*.41, middle.z, .03),
						Vector4(p.x, p.y, p.z, .022)], ROPE, side, .93, .11, .03)
		f.path(stem, JADE if s > .0 else ROPE, UP, .89, .08, .07*s, 5)

func setup(company) -> void:
	for key: int in NAMES:
		var forge := Forge.new()
		match key:
			STUN: _daze(forge)
			TAUNT: _barbs(forge)
			BLIND: _veil(forge)
			SILENCE: _seals(forge)
			DISARM: _shackle(forge)
			ROOT: _vines(forge)
		var batch := Craft.Pool.new(company.art, forge.finish(), Cloth, LIMIT)
		batch.group.name = "Control" + NAMES[key]
		pools[key] = batch

func warmup(room: SubViewport, focus: Vector3) -> void:
	var batch := Craft.Pool.new(room, pools[STUN].mesh.mesh, Cloth, 1)
	batch.put(focus, Basis.IDENTITY, Color.WHITE, float(STUN), .0)
	batch.commit()

# 姓名和鬓饰共用同一判断。快活林的 _begin_special 借眩晕锁住起手，
# 余下的 0.1 秒在冲撞期间暂停倒计时。只认该关本人和当前招式，
# 不从上帧缓存推断来源，读档后仍可区分更长的真实控制和收招破绽。
static func shows_stun(unit: SagaUnit, ahead := .0) -> bool:
	if unit._stun_t <= ahead:
		return false
	if unit.key != "jiang_menshen" or not is_instance_valid(unit.battle):
		return true
	var level = unit.battle.level
	if not is_instance_valid(level) or level.id() != "level7" or level.get("menshen") != unit:
		return true
	if level.st != level.SHOWDOWN or level.exposed_left > .0:
		return true
	var windup: float = level.fist_windup
	if windup <= .0:
		# 旧档可能没有冲撞技能编号，以关卡记录为准。冲程归零后还有一帧等待关卡结算。
		if level.get("charge_running") != true or unit._charge_ability_id not in ["", "mengzhou_menshen_rush"]:
			return true
	return unit._stun_t > maxf(.0, windup) + .1 + .000001

# 眩晕盖过强制转火。障目仅在没有强控时占用头部。
# 蜃壳已在 visages 绘制，缄口与缴械在变形结束后按各自剩余时间恢复。
func _mask(unit: SagaUnit, ahead: float) -> int:
	var flags := 0
	if shows_stun(unit, ahead):
		flags = STUN
	elif unit._taunt_t > ahead and is_instance_valid(unit._taunt_src) and unit._taunt_src.hp > .0:
		flags = TAUNT
	elif unit._blind_t > ahead:
		flags = BLIND
	if unit._hex_t <= .0:
		if unit._silence_t > ahead:
			flags |= SILENCE
		if unit._disarm_t > ahead:
			flags |= DISARM
	if unit._root_t > ahead:
		flags |= ROOT
	return flags

func _put(key: int, center: Vector3, axes: Basis, size: float, life: float, t: float) -> int:
	var level := smoothstep(.0, .21, life)
	if level < .006:
		return 0
	var pool: Craft.Pool = pools[key]
	var before := pool.count
	pool.put(center, axes.scaled(Vector3.ONE * size), Color(1., 1., 1., level), float(key), t)
	return key if pool.count > before else 0

# 血条下边经过三维锚点与相机张成的水平视线平面。取其向上的单位法线，
# 连同各饰件在着色器中的最大颤动量估算净距。只沿屏幕下方避让，胸口和手臂不动。
func _temple(head: Vector3, bar: Vector3, eye: Vector3, toward: Vector3, size: float, mask: int) -> Vector3:
	var ray := eye - bar
	var forward := ray.dot(toward)
	if forward <= .0 or ray.y <= .0:
		return head
	var up := (UP * forward - toward * ray.y).normalized()
	var c := up.y
	var s := -up.dot(toward)
	# 分开估计最高点与最后缘，避免把正面卷簧和脑后的弧尾合成过大的矩形。
	var edge: float
	if mask & STUN:
		edge = maxf(.294*c + .112*s, .166*c + .227*s)
	elif mask & TAUNT:
		edge = .246*c + .062*s
	else:
		edge = maxf(.191*c + .162*s, .117*c + .221*s)
	var reserve := clampf(.003 * ray.length(), .07, .18)
	var shift := (head - bar).dot(up) + size * edge + reserve
	return head - up * clampf(shift, .0, .35 * size)

func _draw(show, unit: SagaUnit, model, mask: int, pose: Basis, ahead: float, animal: bool) -> void:
	if unit.hp <= .0 or unit._dying or unit.garrisoned or unit.is_queued_for_deletion() or unit.is_captive \
			or not unit.story_outcome.is_empty() or not show.host.in_sight(unit):
		return
	var feet: Vector3 = model.global_position
	# 逻辑与插值脚点分别验证，防止正在进出战争迷雾时在两个可见格之间露出状态。
	if unit.faction == SagaUnit.FACTION_GUAN and (unit._invis_t > .0 or unit.hidden_in_reeds \
			or not show.host.seen(unit.position) or not show.host.seen(Vector2(feet.x, feet.z) * 16.)):
		return
	if not show.stage.eye.contains(unit.position, 72. if animal else 42.):
		return
	var t: float = show.battle.effect_clock + ahead + (unit.entity_id % 53) * .449
	var dragon: bool = animal and model.kind == "dragon"
	var size := clampf(unit.visual_scale, .83, 1.32) * (1. if unit.is_hero else .84)
	if animal:
		size *= 1.32 if dragon else 1.17
	var head := Vector3.ZERO
	var temple := Vector3.ZERO
	if (mask & (STUN | TAUNT | BLIND | SILENCE | DISARM)) != 0:
		if animal:
			var bone: int = model.rig.find_bone("Head")
			if bone < 0:
				return
			var skull: Transform3D = model.joint("Head") * model.rig.get_bone_global_rest(bone).affine_inverse()
			head = skull * (Vector3(.0, 1.85, 1.283) if dragon else Vector3(.0, .889, 1.015))
		else:
			head = model.joint("Head")
		# 取两鬓而不越过头顶血条。模型前倾时跟随真实头骨。
		var height: float = show.stage.dimensions(unit).y
		head.y = minf(feet.y + height - .236 * size, head.y + (.0 if animal else .061 * size))
		if mask & (STUN | TAUNT | BLIND):
			temple = _temple(head, feet + UP * (height + .1), show.stage.eye.global_position, pose.z, size, mask)
	var submitted := 0
	if mask & STUN:
		submitted |= _put(STUN, temple, pose, size, unit._stun_t - ahead, t)
	elif mask & TAUNT:
		submitted |= _put(TAUNT, temple, pose, size, unit._taunt_t - ahead, t)
	elif mask & BLIND:
		submitted |= _put(BLIND, temple, pose, size, unit._blind_t - ahead, t)
	if mask & SILENCE:
		var chest: Vector3 = head.lerp(feet, .187) if animal else model.joint("Chest").lerp(head, .17)
		chest.y = minf(chest.y, head.y - .269 * size)
		chest += pose.z * (.29 if animal else .279) * size
		submitted |= _put(SILENCE, chest, pose, size, unit._silence_t - ahead, t)
	if mask & DISARM:
		# 身体横向转过时，背面的手容易被鞍鞯完全挡住。腕箍优先套在靠镜头
		# 一侧的手腕，接近平视时保留主手。前臂抬到面前时避开面部。
		var wrist: Vector3
		var other: Vector3
		if animal:
			wrist = model.joint("Foot0.R" if dragon else "Fore2.R").origin
			other = model.joint("Foot0.L" if dragon else "Fore2.L").origin
		else:
			wrist = model.joint("Hand.R")
			other = model.joint("Hand.L")
		if (other - wrist).dot(pose.z) > .164 * size or \
				(wrist.y > head.y - .18 * size and absf((wrist - head).dot(pose.x)) < .29 * size):
			wrist = other
		wrist += pose.z * .055 * size
		wrist.y = clampf(wrist.y, feet.y + .44 * size, head.y - .139 * size)
		submitted |= _put(DISARM, wrist, pose, size, unit._disarm_t - ahead, t)
	if mask & ROOT:
		var axes := Basis.IDENTITY
		var breadth: float = clampf(unit.radius / 13., .79, 1.21)
		if animal or unit.is_cavalry:
			# 马腹下与兽形四足旋向随身体，绳结保持在地表。
			var bearing: float = model.global_rotation.y if animal else model.heading
			axes = Basis(UP, bearing) * Basis.from_scale(Vector3(1.31, 1.12, 1.96))
			breadth = maxf(1., breadth)
		submitted |= _put(ROOT, feet, axes, breadth, unit._root_t - ahead, t)
	if submitted:
		shown[unit.entity_id] = submitted

func tick(company, ahead: float) -> void:
	shown.clear()
	dropped = 0
	var stage = company.stage
	# 水平基只用于让左右鬓饰从轮廓两侧露出。所有模型为厚实体，绕世界竖轴定位。
	var right: Vector3 = stage.eye.global_basis.x
	right.y = .0
	right = right.normalized()
	var pose := Basis(right, UP, right.cross(UP))
	var people: Dictionary = stage.people
	for id in people:
		var figure = people[id]
		if not is_instance_valid(figure) or not figure.visible or not is_instance_valid(figure.u):
			continue
		var unit: SagaUnit = figure.u
		var flags := _mask(unit, ahead)
		if flags:
			_draw(company, unit, figure, flags, pose, ahead, false)
	if is_instance_valid(stage.beasts):
		for entry in stage.beasts.changed:
			if not entry.sight or not is_instance_valid(entry.u) or not is_instance_valid(entry.model) or not entry.model.visible:
				continue
			var flags := _mask(entry.u, ahead)
			if flags:
				_draw(company, entry.u, entry.model, flags, pose, ahead, true)
	for key: int in pools:
		var batch: Craft.Pool = pools[key]
		if batch.count or batch.shown or batch.dropped:
			batch.commit()
			dropped += batch.dropped
