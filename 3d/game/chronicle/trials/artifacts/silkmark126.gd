extends RefCounted
## 套索留下的双绾结。命中时两半从原扣位分飞，放任索印到时则只松结。
const Board = preload("res://chronicle/trials/level.gd")
const Craft = preload("res://chronicle/effects/craft.gd")
const Ornament = preload("res://chronicle/effects/arts/conditions.gd")
const Silks = preload("res://chronicle/effects/arts/silks.gd")
const BROCADE = preload("res://chronicle/trials/artifacts/silkmark126.gdshader")
const Strand = preload("res://chronicle/trials/artifacts/wine_strand126.gd")
const CRIMSON := Color("b30418")
const SCARLET := Color("ed1915")
const BRASS := Color("ffb53c")
const LIGHT := Color("ffecb5")
const UP := Vector3.UP
const FRONT := Vector3.BACK
const LIMIT := 16
const RELEASE := .62
const LINKS := 7

# 两条绦尾逐段约束长度。固定端跟扣，游端按重力和上一小步的速度垂落。
# 角色换位、长时间出镜时重排整段，避免在新旧位置之间牵出横跨战场的红线。
class Tassel:
	var nodes := PackedVector3Array()
	var speed := PackedVector3Array()
	var radii := PackedFloat32Array()

	# 游端擦地时保留长度，向水平方向铺开。高机位放大索结，衣摆也不能穿过地面。
	func _place(a: Vector3, d: Vector3, step: float) -> Vector3:
		if a.y + d.y * step >= .087:
			return a + d * step
		var drop := clampf(a.y - .087, .0, step)
		var slide := d.slide(UP).normalized()
		if slide.is_zero_approx():
			slide = Vector3.RIGHT
		return a + slide * sqrt(maxf(.0, step * step - drop * drop)) - UP * drop

	func hang(pin: Vector3, outward: Vector3, length: float, t: float, dt: float, pull: float) -> void:
		var step := length / LINKS
		if nodes.is_empty() or nodes[0].distance_to(pin) > 1.8 * length:
			nodes.resize(LINKS + 1)
			speed.resize(LINKS + 1)
			speed.fill(Vector3.ZERO)
			nodes[0] = pin
			for i in range(1, LINKS + 1):
				var tilt := i / float(LINKS)
				nodes[i] = _place(nodes[i - 1], (outward - UP * (tilt * 2.)).normalized(), step)
			return
		var old := nodes[0]
		var steps := clampi(ceili(dt * 60.), 1, 5)
		var h := minf(dt, .085) / steps
		var drag := exp(-4.7 * h)
		for j in range(1, steps + 1):
			nodes[0] = old.lerp(pin, float(j) / steps)
			var direction := outward.normalized()
			for i in range(1, LINKS + 1):
				var u := float(i) / LINKS
				var wave := sin(t * 8.21 - u * 4.86)
				var d := outward * (.86 - .66 * u + .32 * wave) - UP * (.44 + .57 * u)
				if pull > .0:
					d = d.lerp(outward + UP * (.23 + .49 * wave), pull)
				var rest := nodes[i - 1] + d.normalized() * step
				var acceleration := (rest - nodes[i]) * (245. - 188. * u) - UP * 9.81
				acceleration += outward.cross(UP) * (6.17 * cos(t * 5.42 - u * 4.16))
				var next := nodes[i] + (speed[i] * drag + acceleration * h) * h
				# 弯曲上限从结扣向末梢逐渐放开，急转时绸料不能在相邻两节间反折。
				var aim := direction.lerp(d.normalized(), .45).normalized()
				var tangent := nodes[i - 1].direction_to(next)
				direction = (aim + (tangent - aim).limit_length(.176 + .194 * u)).normalized()
				next = _place(nodes[i - 1], direction, step)
				speed[i] = ((next - nodes[i]) / h).limit_length(18.)
				nodes[i] = next

	func draw(batch: Craft.Pool, size: float, fade: float, t: float) -> void:
		radii.resize(nodes.size())
		for i in nodes.size():
			var u := float(i) / LINKS
			radii[i] = size * (.079 + .023 * sin(t * 5.24 - u * 4.73) + u * .037)
		Strand.lay(batch, nodes, radii, fade, true)

class Mark:
	var target: SagaUnit
	var entity := -1
	var owner: int
	var point: Vector2
	var age := .0
	var life := 4.
	var burst := false
	var reach := 5.19
	var seed := .0
	var center := Vector3.ZERO
	var axes := Basis.IDENTITY
	var scale := 1.
	var visible := false
	var tails: Array[Tassel] = [Tassel.new(), Tassel.new()]

var live: Array[Mark] = []
var _recent: Array[Mark] = []
var knots: Craft.Pool
var tails: Craft.Pool
var _air := .0

# 一个实心半绾。侧面两道绸股在扣眼处一上一下穿回，背面一半反向收拢。
func setup(host: Node3D) -> void:
	var forge := Ornament.Forge.new()
	# 如意格的外棱有三处圆角。外圈在两股相交时往后翻，给内圈留出起伏。
	var fold := [Vector4(.011,.122,-.034,.063),Vector4(.136,.011,-.051,.061),
		Vector4(.264,-.081,-.036,.055),Vector4(.336,-.12,.007,.055),
		Vector4(.399,-.108,.054,.056),Vector4(.461,-.035,.073,.054),
		Vector4(.499,.039,.08,.052),Vector4(.519,.107,.068,.051),
		Vector4(.515,.146,.042,.054),Vector4(.473,.165,.0,.056),
		Vector4(.392,.143,-.04,.059),Vector4(.32,.093,-.069,.061),
		Vector4(.217,.009,-.067,.06),Vector4(.105,-.102,-.035,.057),
		Vector4(.123,-.181,.003,.054)]
	forge.path(fold,SCARLET,FRONT,.56,.06,.0,10)
	forge.path([Vector4(.049,-.119,.053,.053),Vector4(.196,-.037,.076,.058),
		Vector4(.271,.039,.083,.056), Vector4(.309,.14,.079,.059),
		Vector4(.313,.217,.041,.055),Vector4(.291,.261,.008,.054),
		Vector4(.248,.277,-.031,.054),Vector4(.191,.251,-.064,.055),
		Vector4(.121,.162,-.084,.057),Vector4(.094,.098,-.074,.06),
		Vector4(.103,.004,-.013,.056),Vector4(.173,-.088,.069,.059),
		Vector4(.207,-.17,.052,.049)],CRIMSON,FRONT,.57,.04,.0,10)
	forge.path([Vector4(-.026,.151,.015,.044),Vector4(.078,.076,.103,.064),
		Vector4(.136,.011,.112,.059),Vector4(.071,-.086,.104,.064),
		Vector4(.0,-.157,.045,.057)],SCARLET,FRONT,.53,.04,.0,8)
	forge.path([Vector4(.0,-.066,.0,.113),Vector4(.0,.0,.0,.137),
		Vector4(.0,.068,.0,.113)],Color("79040e"),FRONT,.97,.0,.0,8)
	forge.oval(Vector3(.0, .0, .137), Vector3.RIGHT * .115, UP * .144, .024, BRASS, 4)
	forge.oval(Vector3(.0, .0, .142), Vector3.RIGHT * .057, UP * .067, .018, LIGHT, 8)
	knots = Craft.Pool.new(host, forge.finish(), BROCADE, LIMIT * 2)
	knots.group.name = "BrocadeKnots"
	knots.group.material_override.render_priority = 4
	tails = Strand.batch(host, LIMIT * LINKS * 2, LINKS)

func manifest(stage, point: Vector2, data: Dictionary) -> void:
	var phase: String = data.get("phase", "")
	var target = data.get("target")
	var caster = data.get("caster")
	var owner: int = caster.entity_id if is_instance_valid(caster) else -1
	var mark: Mark
	for item in live:
		if item.burst or (owner >= 0 and item.owner != owner):
			continue
		if is_instance_valid(target):
			if item.target != target:
				continue
		elif item.point.distance_squared_to(point) >= 1.:
			continue
		mark = item
		break
	if phase == "expire":
		if mark:
			mark.age = mark.life
		return
	if phase != "burst" and (phase != "plant" or not is_instance_valid(target)):
		return
	# 普攻先结算，断绫延后一逻辑步抵达。骑兵倒地或末步恰好收印时，
	# 仍沿用最后一个可见的鞍上扣位，不能把高处的巾结突然移到地面。
	if not mark and phase == "burst":
		var distance := 144.
		for item in _recent:
			if owner >= 0 and item.owner != owner:
				continue
			if is_instance_valid(target) and item.entity != target.entity_id:
				continue
			var d := item.point.distance_squared_to(point)
			if d < distance:
				mark = item
				distance = d
		if mark:
			_recent.erase(mark)
			if live.size() >= LIMIT:
				live.pop_front()
			live.append(mark)
	if not mark:
		if live.size() >= LIMIT:
			live.pop_front()
		mark = Mark.new()
		mark.owner = owner
		mark.target = target if is_instance_valid(target) else null
		mark.entity = target.entity_id if is_instance_valid(target) else -1
		mark.seed = target.entity_id * .527 if is_instance_valid(target) else .0
		live.append(mark)
	mark.age = .0
	mark.point = point
	if phase == "plant":
		mark.life = float(data.get("delay", 4.))
		if mark.life <= .0:
			mark.life = 4.
		return
	# 致命一击也能扯断。受击者若已倒地，就从末帧扣位放散，不再追踪尸体。
	mark.burst = true
	mark.life = RELEASE
	mark.reach = clampf(float(data.get("radius", 83.)) / Board.SCALE, .88, 5.25)
	var floor_at: Vector3 = stage.region.world(point)
	if not mark.visible or (mark.center - floor_at).slide(UP).length_squared() > 3.24:
		mark.center = floor_at + UP * 1.17
		mark.axes = _frame(stage)
		if is_instance_valid(target):
			mark.target = target
			_anchor(stage, mark, smoothstep(12., 60., stage.eye.radius))
			mark.center += floor_at - stage.region.world(target.position)
	mark.target = null

func idle() -> bool:
	return live.is_empty() and _recent.is_empty()

func clear() -> void:
	live.clear()
	_recent.clear()
	knots.commit()
	tails.commit()

func _frame(stage) -> Basis:
	var right: Vector3 = stage.eye.global_basis.x.slide(UP).normalized()
	var tilt := clampf(asin(clampf(stage.eye.global_basis.z.y, -1., 1.)) * .64, .36, .74)
	return Basis(right, UP, right.cross(UP)) * Basis(Vector3.RIGHT, -tilt)

func _anchor(stage, mark: Mark, zoom: float) -> void:
	var target := mark.target
	var model = stage.people.get(target.entity_id)
	var dims: Vector2 = stage.dimensions(target)
	var body_size := clampf(dims.x / .461, .87, 3.4)
	mark.axes = _frame(stage)
	mark.scale = (.75 + .88 * zoom) * sqrt(body_size)
	var chest: Vector3 = stage.region.world(target.position) + UP * (dims.y * .63)
	var turn := .0
	if is_instance_valid(model) and model.u == target and model.visible and model.body:
		chest = model.joint("Chest").lerp(model.joint("Head"), .16)
		turn = mark.axes.x.dot(model.body.global_basis.z.normalized()) * .19 * (1. - zoom)
	var spring := sin(mark.age * 24.) * exp(-9. * mark.age)
	mark.center = chest + UP * (.23 * zoom) + mark.axes.z.slide(UP).normalized() * body_size * (.376 + .119 * spring)
	mark.axes *= Basis(UP, turn) * Basis(FRONT, .16 * spring + .046 * sin(mark.seed + mark.age * 5.1))

func tick(stage, ink: Silks, dt: float, lean: bool, zoom: float) -> void:
	for i in range(_recent.size() - 1, -1, -1):
		_recent[i].age += dt
		if _recent[i].age >= .112:
			_recent.remove_at(i)
	if live.is_empty():
		return
	_air += dt
	tails.group.material_override.set_shader_parameter("flutter", _air)
	for i in range(live.size() - 1, -1, -1):
		var mark := live[i]
		mark.age += dt
		if mark.age >= mark.life or (not mark.burst and (not is_instance_valid(mark.target)
				or mark.target.is_queued_for_deletion() or mark.target.hp <= .0)):
			live.remove_at(i)
			if not mark.burst and mark.visible:
				if _recent.size() >= LIMIT:
					_recent.pop_front()
				mark.target = null
				mark.age = .0
				_recent.append(mark)
			continue
		if not mark.burst:
			mark.point = mark.target.position
		var was_visible := mark.visible
		mark.visible = stage.eye.contains(mark.point, 103.) and stage.cues.seen(mark.point) \
				and (mark.burst or stage.in_sight(mark.target))
		if not mark.visible:
			if was_visible:
				for tail in mark.tails:
					tail.nodes.clear()
			continue
		if not mark.burst:
			_anchor(stage, mark, zoom)
		else:
			_shred(ink, mark, lean)
		_tie(mark, dt)
	knots.commit()
	tails.commit()

func _tie(mark: Mark, dt: float) -> void:
	var t := mark.age
	var open := smoothstep(.0, .126, t)
	var fade := smoothstep(.0, .076, mark.life - t)
	var span := mark.scale * (.53 + .47 * open) * (.72 + .28 * smoothstep(.0, .21, mark.life - t))
	var rip := .0
	var spread := .0
	var pull := .0
	var whip := .0
	var reach := .0
	if mark.burst:
		rip = smoothstep(.0, .066, t)
		spread = 1. - exp(-7.4 * maxf(.0, t - .028))
		reach = mark.reach * clampf(.46 * mark.scale, .46, .68)
		pull = smoothstep(.034, .137, t) * (1. - smoothstep(.233, .42, t))
		whip = PI * smoothstep(.028, .148, t)
		fade = 1. - smoothstep(.207, .472, t)
		span = mark.scale * (1. - .27 * spread)
	if fade < .006:
		return
	for i in 2:
		var side := -1. if i == 0 else 1.
		var out := mark.axes.x * side
		var at := mark.center + out * (.113 * rip + reach * spread)
		at += UP * (t * (2.37 + .72 * side - 7.16 * t)) if mark.burst else UP * .062 * (1. - open)
		var axis := mark.axes * Basis(UP, PI if i == 0 else .0)
		if mark.burst:
			axis *= Basis(FRONT, -2.24 * spread) * Basis(Vector3.RIGHT, t * sqrt(t) * 8.2 * side)
		var scale := Vector3(1. + .48 * rip * (1. - spread), 1., 1.) * span
		knots.put(at, axis.scaled_local(scale), Color(1.,1.,1.,fade), .0, t + mark.seed)
		var knot := at + axis * Vector3(.172, -.134, .018) * span
		var tail := mark.tails[i]
		# 绸结迸开后从内股抽出一截。游端靠惯性甩回断口，避开受击当下正中的白闪。
		var outward := cos(whip)
		var forward := .32
		var length := span * (.91 + side * .083)
		if mark.burst:
			# 两侧只能从已经拉开的绸股中抽出布料。巨将和俯瞰机位上的长绦先向外翻，
			# 待断口张开再回甩，末梢不会在正中重新拼成一条完好的带子。
			var gap := maxf(.0, (knot - mark.center).dot(out) - .21 * span)
			length += minf(span * spread * .91, maxf(.0, gap - length))
			var room := minf(1., gap / length)
			if outward < -room:
				outward = -room
				forward += sqrt(1. - room * room)
		var drift := out * outward - UP * sin(whip) + mark.axes.z.slide(UP) * forward
		tail.hang(knot, drift, length, t + mark.seed + i * .71, dt, pull)
		tail.draw(tails, span * (1. + .35 * pull), fade, t + mark.seed + i * .28)

# 锦缎从扣位撕出，金丝先断，飘片再按各自的初速翻落。避开整圆和地裂轮廓。
func _shred(ink: Silks, mark: Mark, lean: bool) -> void:
	var t := mark.age
	var flash := 1. - smoothstep(.031, .109, t)
	if flash > .0:
		ink.puff(mark.center, 1.32 * mark.scale, LIGHT, flash, 0, t)
	for i in (5 if lean else 9):
		var a := mark.seed + i * 2.39996
		var age := t - .024 - .012 * (i % 4)
		if age <= .0:
			continue
		var duration := .42 + .113 * sin(a * 2.1)
		var u := age / duration
		if u >= 1.:
			continue
		var dir := Vector3(cos(a), .0, sin(a))
		var cross := dir.cross(UP)
		var range_m := mark.reach * (.67 + .24 * cos(1.64 * a))
		var velocity := 1.98 + 2.14 * sin(.83 * a)
		var fade := 1. - smoothstep(.41, 1., u)
		var back := mark.center
		for k in 4:
			var f := clampf(u - (3 - k) * .068, .0, 1.)
			var dt := f * duration
			var sway := sin(a + f * 8.7)
			var at := mark.center + dir * (range_m * f * (2. - f))
			at += UP * (dt * (velocity - 6.6 * dt)) + cross * (.52 * f * sway)
			at.y = maxf(at.y, .103)
			if k > 0:
				ink.ribbon(back, at, (.158 + .088 * sin(a + k * .76)) * mark.scale,
					CRIMSON if i % 2 == 0 else SCARLET, fade, 6, u)
			back = at
		if u < .53:
			var tip := back + dir * (.37 + .44 * u) + UP * (.129 * sin(a))
			ink.ribbon(back, tip, .119 * mark.scale, BRASS, 1. - smoothstep(.19, .53, u), 0, u)
