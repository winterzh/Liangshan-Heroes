extends Node3D
## 闯关的泼酒和红绫共用战役水片、缎面与笔触批次。只读结算点和显示骨架。
const Board = preload("res://chronicle/trials/level.gd")
const Craft = preload("res://chronicle/effects/craft.gd")
const Silks = preload("res://chronicle/effects/arts/silks.gd")
const Vessel = preload("res://chronicle/effects/outrider77.gd")
const Silkmark = preload("res://chronicle/trials/artifacts/silkmark126.gd")
const Jar = preload("res://chronicle/trials/artifacts/wine_jar126.gd")
const LIQUID = preload("res://chronicle/trials/artifacts/wine126.gdshader")
const Strand = preload("res://chronicle/trials/artifacts/wine_strand126.gd")
const AMBER := Color("ef9e34")
const STRAW := Color("ffcb70")
const UP := Vector3.UP
const LIMIT := 5
const POUR := .295
const FLIGHT := .343
const DRY := .327
const LIFT := .032

class Spill:
	var who: SagaUnit
	var center: Vector3
	var mouth: Vector3
	var axis: Vector3
	var across: Vector3
	var reach: float
	var phase: float
	var age := .0
	var lifted := false
	var waiting := .0
	var sealed := false
	var foot_only := false
	var steps: int
	var roots := PackedVector3Array()
	var lands := PackedVector3Array()

var stage
var _ink: Silks
var _marks: Silkmark
var _jars: Jar
var _drops: Craft.Pool
var _wet: Craft.Pool
var _stream: Craft.Pool
var _spills: Array[Spill] = []
var _serial := 0
var _lean := false
var _mobile := false
var _zoom := .0

func bind(host) -> void:
	stage = host
	_mobile = OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "mobile"
	var room = host.get_parent()
	if room and "heroes" in room:
		if "wu_song" in room.heroes:
			_prepare("wine")
		if "hu_sanniang" in room.heroes:
			_prepare("silkmark")

# 按出战队伍在进场时备好酒股、绸料。换将后有新事件仍可按需建立。
func _prepare(kind: String) -> void:
	if not _ink:
		_ink = Silks.new()
		_ink.setup(self)
	if kind != "silkmark" and not _drops:
		_drops = Craft.Pool.new(self, Craft.bead(), LIQUID, LIMIT * 48 + Jar.LIMIT * 96)
		_drops.group.name = "WineDrops"
		_drops.group.material_override.render_priority = 3
		_stream = Strand.batch(self, LIMIT * 20 + Jar.LIMIT * 48)
		var patch := PlaneMesh.new()
		patch.size = Vector2.ONE * 2.
		_wet = Craft.Pool.new(self, patch, LIQUID, LIMIT * 4 + Jar.LIMIT * 8)
		_wet.group.name = "WineSpatters"
		_wet.group.material_override.render_priority = 1
	if kind == "silkmark" and not _marks:
		_marks = Silkmark.new()
		_marks.setup(self)
	if kind == "jar" and not _jars:
		_jars = Jar.new(self)

func manifest(kind: String, point: Vector2, data: Dictionary) -> void:
	if not is_instance_valid(stage) or stage.released or not point.is_finite():
		return
	if kind != "silkmark" and not (kind == "wine" and data.get("phase") in ["spill","lift"]) \
			and not (kind == "jar" and data.get("phase") == "burst"):
		return
	if kind == "silkmark" and data.get("phase") == "expire" and not _marks:
		return
	_prepare(kind)
	if kind == "wine":
		_pour(point, data)
	elif kind == "jar":
		_jars.burst(stage, point, data)
	else:
		_marks.manifest(stage, point, data)

func tick(dt: float) -> void:
	if dt <= .0 or not _ink or not is_instance_valid(stage) or stage.released:
		return
	if _spills.is_empty() and (not _marks or _marks.idle()) and (not _jars or _jars.live.is_empty()):
		return
	_lean = _mobile or stage.quality == 0 or stage.battle.units.size() >= 72 \
			or (_marks and _marks.live.size() > 6) or (_jars and _jars.live.size() > 1)
	_zoom = smoothstep(12., 60., stage.eye.radius)
	if _marks:
		_marks.tick(stage, _ink, dt, _lean, _zoom)
	if _jars:
		_jars.tick(self, dt, _lean, _zoom)
	for i in range(_spills.size() - 1, -1, -1):
		var jet := _spills[i]
		if jet.lifted and jet.roots.is_empty():
			jet.mouth = _lip(jet.who, jet.mouth)
			if not _raised(jet, jet.mouth):
				jet.waiting += dt
				if jet.waiting > .24:
					_spills.remove_at(i)
				continue
		jet.age += dt
		if jet.age >= POUR + FLIGHT + DRY or (jet.foot_only and jet.age >= DRY):
			_spills.remove_at(i)
			continue
		if not jet.foot_only:
			_sample(jet, dt)
		var p := Vector2(jet.center.x, jet.center.z) * Board.SCALE
		if stage.eye.contains(p, 105.) and stage.cues.seen(p):
			_flow(jet)
	_ink.commit()
	if _drops:
		_stream.commit()
		_drops.commit()
		_wet.commit()

func clear() -> void:
	_spills.clear()
	if _jars:
		_jars.live.clear()
		_jars.shards.commit()
	if _marks:
		_marks.clear()
	if _ink:
		_ink.commit()
	if _drops:
		_stream.commit()
		_drops.commit()
		_wet.commit()

# WineBowl、收壶与跑步用同一条 Hilt 骨。沿用战役饮酒时标定的壶口。
func _lip(who: SagaUnit, fallback: Vector3) -> Vector3:
	if not is_instance_valid(who) or who.hp <= .0 or who.is_queued_for_deletion():
		return fallback
	var model = stage.people.get(who.entity_id)
	if not is_instance_valid(model) or not model.visible or model.u != who or not model.body:
		return fallback
	var rig: Skeleton3D = model.body.rig
	if not rig:
		return fallback
	var bone := rig.find_bone(&"Hilt")
	if bone < 0:
		return fallback
	var flask := rig.get_bone_global_pose(bone) * rig.get_bone_global_rest(bone).affine_inverse()
	return rig.to_global(flask * Vessel.LIP)

# 首股只认举壶的真实动作。命中脉冲与举壶不在同一时钟，不能靠首个伤害帧判断壶的位置。
func _raised(jet: Spill, lip: Vector3) -> bool:
	if not is_instance_valid(jet.who) or lip.y - jet.center.y < 1.32:
		return false
	var body = stage.people.get(jet.who.entity_id)
	return is_instance_valid(body) and body.visible and body.body and body.body.clip == "WineBowl"

func _pour(point: Vector2, data: Dictionary) -> void:
	var jet := Spill.new()
	jet.who = data.get("caster")
	jet.lifted = data.get("phase") == "lift"
	jet.center = stage.region.world(point)
	var face := Vector3.RIGHT
	if is_instance_valid(jet.who):
		face = Vector3.LEFT if jet.who.face_left else Vector3.RIGHT
		var actor = stage.people.get(jet.who.entity_id)
		if is_instance_valid(actor) and actor.body:
			face = actor.body.global_basis.z.slide(UP).normalized()
	var fallback := jet.center + UP * 1.13 + face.cross(UP) * .28
	jet.mouth = _lip(jet.who, fallback)
	if jet.mouth.distance_squared_to(jet.center) > 5.76:
		jet.mouth = fallback
	if not jet.lifted:
		_serial += 1
		for prior in _spills:
			if prior.lifted and prior.who == jet.who and prior.age < .22:
				jet.foot_only = true
	jet.phase = (_serial + int(jet.lifted)) * 2.39996
	var side := (jet.mouth - jet.center).slide(UP).normalized()
	if side.is_zero_approx():
		side = face.cross(UP)
	if jet.lifted:
		side = face.cross(UP) * signf(side.dot(face.cross(UP)) + .0001)
	jet.axis = (side - face * .28).normalized().rotated(UP, .38 * sin(jet.phase))
	jet.across = jet.axis.cross(UP)
	jet.reach = clampf(float(data.get("radius", 69.)) / Board.SCALE, .8, 4.4)
	jet.steps = 8 if _mobile or stage.quality == 0 else 12
	if _spills.size() >= LIMIT:
		_spills.pop_front()
	_spills.append(jet)

# 只在酒珠脱离壶口的那一刻采样起点。帧间补相邻时刻，急转或闪避不能把旧酒线拽走。
func _sample(jet: Spill, dt: float) -> void:
	if jet.sealed or jet.roots.size() > jet.steps:
		return
	var lip := _lip(jet.who, jet.mouth)
	if jet.lifted and (jet.age > .17 or not _raised(jet, lip)):
		jet.sealed = true
		return
	if lip.distance_squared_to(jet.mouth) > pow(.43 + 10. * dt, 2.) or lip.distance_squared_to(jet.center) > 9.:
		jet.who = null
		lip = jet.mouth
	while jet.roots.size() <= jet.steps:
		var f := float(jet.roots.size()) / jet.steps
		if f * POUR > jet.age:
			break
		var weight := clampf(1. - (jet.age - f * POUR) / dt, .0, 1.)
		var at := jet.mouth.lerp(lip, weight)
		jet.roots.append(at)
		var sweep := .23 * sin(jet.phase + .8) + .34 * (f - .48)
		var reach := .63 - .22 * f + .057 * sin(jet.phase + f * 2.64)
		if not jet.lifted:
			sweep += .31 * sin(jet.phase + f * 14.3)
			reach *= .59
		var foot := jet.center + jet.axis.rotated(UP, sweep) * (reach * jet.reach)
		jet.lands.append(foot + UP * LIFT)
	jet.mouth = lip

func _bead(p: Vector3, velocity: Vector3, width: float, stretch: float, fade: float) -> void:
	if fade < .01 or width < .002:
		return
	var d := velocity.normalized()
	if d.is_zero_approx():
		d = UP
	var x := d.cross(Vector3.RIGHT if absf(d.y) > .94 else UP).normalized()
	_drops.put(p, Basis(x, d.cross(x), d * stretch).scaled(Vector3.ONE * width), Color(AMBER, fade), .0, .0)

# 骨架从饮酒切回奔跑时，壶口在一个小步内会急转。主酒股取前后几股的重心，
# 两端仍与实际壶口、第一滴重合。已离开的散珠只走自己的抛物线。
func _guide(roots: PackedVector3Array, i: int) -> Vector3:
	if i == 0 or i == roots.size() - 1:
		return roots[i]
	var delta := roots[i - 1] + roots[i + 1] - roots[i] * 2.
	var outer := roots[maxi(i - 2, 0)] + roots[mini(i + 2, roots.size() - 1)] - roots[i] * 2.
	return roots[i] + delta * .23 + outer * .094

func _flow(jet: Spill) -> void:
	if not jet.lifted:
		_sprinkle(jet)
		return
	var age := jet.age
	var swell := .97 + .84 * _zoom
	var from := jet.mouth
	var prior := -1.
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var phase := fmod(jet.phase, TAU) + age * .36
	# 用同一组抛物线画出宽窄变化的连续酒片，收尾比前锋短，随之断成散珠。
	for i in jet.roots.size():
		var f := float(i) / jet.steps
		var t := (age - POUR * f) / FLIGHT
		if t > 1.1:
			continue
		var u := minf(t, 1.)
		var start := jet.roots[i]
		var end := jet.lands[i]
		var bow := 2.94 + .33 * sin(jet.phase + f * 2.61)
		var rise := UP * (bow * u * (1. - u))
		var p := _guide(jet.roots, i).lerp(end, u) + rise
		var velocity := end - start + UP * (bow * (1. - 2. * u))
		var weight := .79 + .26 * sin(f * 6.27 + jet.phase)
		var width := (.174 + .185 * weight) * swell
		var split := smoothstep(.56, .91, u)
		if split < .94:
			if path.is_empty():
				phase += i * .077
			var neck := .186 + .068 * sin(i * 2.14 + jet.phase) + .027 * sin(i * .94)
			var rim := smoothstep(.0, .16, u) * (1. - .91 * split)
			path.append(p)
			radii.append(maxf(.005, width * neck * rim))
		if prior >= .0 and t < 1.:
			var gap := split * (.57 if i % 3 == 1 else .06)
			_ink.ribbon(from.lerp(p, gap), p, width * .91, AMBER, .55, 2, age * 1.7)
		if i == jet.roots.size() - 1 and not jet.sealed and age < POUR:
			_ink.ribbon(p, jet.mouth, width * .74, STRAW, .88, 2, age * 1.7)
		if t < 1. and (i == 0 or i == jet.steps or i % 3 == 1):
			_bead(p, velocity, width * (.53 if i == 0 else .35), 1.61, .96)
		if t < 1. and (not _lean or i % 2 == 0):
			var seed := jet.phase + i * 2.39996
			var drift := jet.across * (.62 * sin(seed)) + jet.axis * (.47 * cos(1.7 * seed))
			var lift := 1.29 * sin(seed * .81)
			var drop := start.lerp(end, u) + rise + drift * u + UP * (lift * u * (1. - u))
			_bead(drop, velocity + drift + UP * lift * (1. - 2. * u),
				(.062 + .022 * cos(seed)) * swell, 1.36 + .53 * u, smoothstep(.024, .24, u))
		prior = t
		from = p
	if path.size() >= 2:
		Strand.lay(_stream, path, radii, phase)
	for i in [0, jet.steps >> 1]:
		if i < jet.lands.size():
			_splash(jet.lands[i], jet.axis, age - FLIGHT - POUR * float(i) / jet.steps, jet.phase + i * .591, .87)

# 葫芦回到腰侧，收口的余酒随步子往下甩成几蓬离散的酒珠。每颗只留短促的迎光边，
# 不把相邻酒珠连起来，也不再从腰侧向上扬酒。脚边那一小簇仍和每次实际伤害同步。
func _sprinkle(jet: Spill) -> void:
	var age := jet.age
	var foot := jet.center + jet.axis * .49 + UP * LIFT
	_splash(foot, jet.axis, age, jet.phase, .72)
	if jet.foot_only:
		return
	var swell := 1. + .81 * _zoom
	for i in range(0, jet.roots.size(), 2):
		var f := float(i) / jet.steps
		var u := (age - POUR * f) / FLIGHT
		if u >= 1.:
			continue
		var start := jet.roots[i]
		var end := jet.lands[i]
		var a := jet.phase + 2.39996 * i
		for j in (2 if _lean else 3):
			var seed := a + 2.49 * j
			var drift := jet.across * (.58 * sin(seed)) + jet.axis * (.36 * cos(seed))
			var run := end - start + drift * (.06 if j == 0 else 1.)
			var bow := minf(.81 + .31 * sin(seed * 1.7), maxf(.0, -run.y - .062))
			var bead := start + run * u + UP * (bow * u * (1. - u))
			var velocity := run + UP * (bow * (1. - 2. * u))
			var width := (.138 if j == 0 else .077 + .019 * sin(seed)) * swell
			var fade := smoothstep(.068, .28, u)
			_bead(bead, velocity, width, 1.84 if j == 0 else 1.3, fade)
			if j == 0 and i % 4 == 0 and u > .26:
				_ink.ribbon(bead - velocity * .092, bead, width * 1.05, STRAW, .74 * fade, 2, age)
	for i in [0, jet.steps >> 1, jet.steps]:
		if i >= jet.lands.size() or (_lean and i > 0 and i < jet.steps):
			continue
		var time := age - FLIGHT - POUR * float(i) / jet.steps
		_splash(jet.lands[i], jet.axis, time, jet.phase + i * .591, 1. if i == 0 else .74)

func _splash(at: Vector3, axis: Vector3, time: float, seed: float, size: float) -> void:
	if time <= .0 or time >= DRY:
		return
	var phase := time / DRY
	var stain := axis.rotated(UP, sin(seed) * .34)
	var length := size * (.42 + .57 * smoothstep(.0, .37, phase))
	var wet := Basis(stain * length, UP, stain.cross(UP) * size * .56)
	var water: bool = stage.wading and stage.wet_steps.depth(Vector2(at.x, at.z)) > .23
	_wet.put(at + stain * .21, wet, Color("5d2e09"), (2. if water else 1.) + sin(seed) * .28, phase)
	if time > .279:
		return
	# 两股短溅自落点卷起，先起水舌，再断成散珠。各落点相差约 .148 秒，先后只起一簇。
	if time < .139:
		var u := time / .139
		var curl := sin(PI * u)
		for i in (1 if _lean else 2):
			var side := 1. if i == 0 else -1.
			var dir := axis.rotated(UP, side * (1.11 + .26 * sin(seed)))
			var run := dir * size * (.46 + .26 * u) * smoothstep(.0, .42, u)
			var high := UP * size * curl * (.41 + .12 * cos(seed + side))
			var tip := at + run + high * .74
			var width := size * curl * (1. + .56 * _zoom)
			var jet := PackedVector3Array([at, at + run * .4 + high * .31,
				at + run * .72 + high, tip])
			var radii := PackedFloat32Array([width * .051, width * .067, width * .033, width * .012])
			Strand.lay(_stream, jet, radii, seed + u)
			_bead(tip, dir, .084 * width, 1.42, curl)
	for i in (4 if _lean else 8):
		var a := seed + 2.39996 * i
		var dir := axis.rotated(UP, sin(a) * 1.91)
		var speed := dir * ((2.4 + 1.24 * cos(a * 1.17)) * size)
		var lift := (1.98 + .74 * sin(a * .87)) * size
		var t := time * 1.87
		if 4.905 * t >= lift:
			continue
		var p := at + speed * t + UP * (t * (lift - 4.905 * t))
		var velocity := speed + UP * (lift - 9.81 * t)
		var fade := 1. - smoothstep(.47, 1., t * 4.905 / lift)
		var span := size * (.071 + .024 * cos(a) + .032 * _zoom)
		_bead(p, velocity, span, 1.58, fade)
		if i < 3 and t < .227:
			_ink.ribbon(p - velocity * minf(t, .081), p, span * 1.85, STRAW, .87 * fade, 2, phase)
