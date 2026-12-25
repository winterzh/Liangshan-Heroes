extends RefCounted
## Shared metalwork and particles. Every effect is rebuilt at the current gameplay
## instant. No scene-tree churn, emit timers or physics callbacks on fragments.
const Silks = preload("res://chronicle/effects/arts/silks.gd")
const Fittings = preload("res://chronicle/effects/arts/fittings.gdshader")
const Arms = preload("res://chronicle/effects/arts/arsenal.gd")
const Hooks = preload("res://chronicle/effects/arts/hook84.gd")
const Goods = preload("res://chronicle/effects/arts/relics.gd")
const Bowyer = preload("res://chronicle/effects/arts/bowyer.gd")
const Warship = preload("res://chronicle/effects/arts/warship.gd")
const ROOT := "res://models/effects/fittings78/"
const FORMS := ["jian", "dao", "dagger", "spear", "halberd", "glaive", "axe", "hammer", "mace", "staff", "club", "whip", "hook", "arrow", "dart", "bolt", "shield", "link", "needle", "fork", "leaf", "feather", "petal", "paper", "tablet", "coin", "seal", "fan", "bottle", "drum", "bell", "banner", "stone", "chunk", "crystal", "gear", "lotus", "bamboo", "briar", "reed", "scale", "cannon", "warhull", "junk_sail", "vertebra", "hornbow"]
const SPARES := ["arrow", "dart", "link", "leaf", "chunk", "stone", "scale", "crystal", "paper", "vertebra"]
var art
var silk := Silks.new()
var tides := preload("res://chronicle/effects/arts/tides.gd").new()
var parts := {}
var active: Array[Tray] = []
var used: int
var drawn: int
var skipped: int
var submitted: int
const NARROW := {"arrow":.019, "needle":.024, "bolt":.034, "dart":.032, "spear":.023,
	"fork":.029, "halberd":.025, "staff":.025, "whip":.028, "glaive":.027}
var fittings: ShaderMaterial
var width_materials := {}
var sources := {}
var ceiling := 64
var lamp_point := Vector3.ZERO
var lamp_hue := Color.WHITE
var lamp_power := .0
var lamp_range := .0
var lamp_eligible := false
var mix := .0
var _traces := 1.
var _mist := 1.
var _fine := 1.
var _solid := 1.

func set_mix(congestion: float) -> void:
	if congestion == mix:return
	mix = congestion
	_traces = 1. - .81 * mix
	_mist = 1. - .86 * mix
	_fine = 1. - .58 * mix
	_solid = 1. - .33 * mix
	tides.crest_alpha = 1. - .65 * mix
	silk.shelter = .125 * mix
	tides.shelter = .125 * mix

class Tray:
	extends RefCounted
	var mesh := MultiMesh.new()
	var group := MultiMeshInstance3D.new()
	var n := 0
	var shown := 0
	var limit: int
	var active := false
	var loose := false
	var broad := false
	func _init(root: Node, shape: Mesh, paint: ShaderMaterial, count: int) -> void:
		limit = count
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_custom_data = true
		mesh.mesh = shape
		mesh.instance_count = count
		mesh.visible_instance_count = 0
		group.layers = 2
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		group.material_override = paint
		group.multimesh = mesh
		group.hide()
		root.add_child(group)

	func put(transform: Transform3D, dye: Color) -> void:
		mesh.set_instance_transform(n, transform)
		mesh.set_instance_custom_data(n, dye)
		n += 1

	func flush() -> void:
		if n != shown:
			mesh.visible_instance_count = n
			if n == 0 or shown == 0:
				group.visible = n > 0
			shown = n
		n = 0
		active = shown != 0

func setup(root: Node3D) -> void:
	art = root
	fittings = ShaderMaterial.new()
	fittings.shader = Fittings
	silk.setup(root)
	tides.setup(root)
	# Baked single-surface meshes are shared across all casters. The in-memory
	# generator keeps a clean authoring checkout usable before the first bake.
	for key: String in FORMS:
		var path := ROOT + key + ".res"
		var form: ArrayMesh
		if ResourceLoader.exists(path):
			form = load(path) as ArrayMesh
		if not form:
			form = create(key)
		sources[key] = form
	sources[Hooks.JAW] = Hooks.jaw()

static func create(key: String) -> ArrayMesh:
	if key in Arms.KEYS:
		return Arms.build(key)
	if key in Warship.KEYS:
		return Warship.build(key)
	if key in Bowyer.KEYS:
		return Bowyer.build(key)
	return Goods.build(key)

func warmup(room: SubViewport, focus: Vector3) -> void:
	# 各种器物的实例池和材质在战场预热时分配。隐藏的空池不进逐帧提交列表。
	# 已加载的模型直接复用，避免罕见武器首次在多人同屏释放时临时创建 MultiMesh。
	for key in FORMS:
		_tray(key)
	_tray(Hooks.JAW)
	silk.warmup(room, focus)
	tides.warmup(room, focus)
	var tray := Tray.new(room, sources["dao"], fittings, 1)
	tray.put(Transform3D(Basis.IDENTITY, focus), Color.WHITE)
	tray.flush()

func begin() -> void:
	tides.begin()
	used = 0
	drawn = 0
	skipped = 0
	submitted = 0

func new_stroke(light: bool) -> void:
	lamp_power = .0
	lamp_eligible = light

func _hint(at: Vector3, tone: Color, radius: float, power: float) -> void:
	power *= _fine
	if power <= lamp_power or power <= .18:
		return
	lamp_power = power
	lamp_point = at
	lamp_hue = tone
	lamp_range = clampf(radius, 1.2, 4.9)

func ground(p: Vector3, lift := .0) -> Vector3:
	return art._at(Vector2(p.x, p.z) * 16., lift)

func axis(angle: float) -> Vector3:
	return Vector3(cos(angle), 0., sin(angle))

func line(a: Vector3, b: Vector3, width: float, c: Color, alpha := 1., heat := 1.) -> void:
	if c.a * alpha < .005 or width < .002 or a.distance_squared_to(b) < .0001:
		return
	used += 1
	art._line(a, b, width, c, heat, clampf(alpha * c.a, 0., 1.) * _traces)

func cord(a: Vector3, b: Vector3, width: float, c: Color, alpha: float, phase: float) -> void:
	if c.a * alpha < .005 or width < .002 or a.distance_squared_to(b) < .00004:
		return
	used += 1
	silk.cord(a, b, width, c, alpha * _fine, phase)

func glow(p: Vector3, size: float, c: Color, alpha := 1., heat := 1.) -> void:
	if c.a * alpha < .005 or size < .008:
		return
	used += 1
	art._orb(p, c, size, heat, clampf(alpha * c.a, 0., 1.) * _mist)
	if lamp_eligible:
		_hint(p, c, size * 2.1, .85 * clampf(size, .0, 1.2) * alpha * c.a * heat)

func arc(center: Vector3, angle: float, r: float, c: Color, tilt := .0, alpha := 1., heat := 1.) -> void:
	if c.a * alpha < .005 or r < .08:
		return
	used += 1
	art._curve(center, angle, r, c, tilt, clampf(alpha * c.a, .0, 1.) * _traces, heat)

func ribbon(a: Vector3, b: Vector3, width: float, c: Color, alpha := 1., mode := 0, phase := .0) -> void:
	if c.a * alpha < .005 or width < .002 or a.distance_squared_to(b) < .000009:
		return
	used += 1
	silk.ribbon(a, b, width, c, alpha * (_fine if width <= .128 else _traces), mode, phase)
	if lamp_eligible and (mode == 3 or mode == 5):
		_hint(a.lerp(b, .29), c, width * 2.3, (1. if mode == 3 else .74) * minf(1.4, width) * alpha * c.a)

func puff(p: Vector3, size: float, c: Color, alpha := 1., mode := 1, phase := .0) -> void:
	if c.a * alpha < .005 or size < .003:
		return
	used += 1
	silk.puff(p, size, c, alpha * _mist, mode, phase)
	if lamp_eligible and (mode == 3 or mode == 5):
		_hint(p, c, size * 1.82, minf(1.6, size) * alpha * c.a)

func item(key: String, center: Vector3, direction: Vector3, size: float, c: Color, alpha := 1., roll := .0, girth := 1.) -> void:
	if size < .004 or alpha * c.a < .008:
		return
	var z := direction.normalized()
	if z.is_zero_approx():
		return
	var x := (Vector3.UP if absf(z.y) < .9995 else Vector3.FORWARD).cross(z).normalized()
	var frame := Basis(x, z.cross(x), z)
	if not is_zero_approx(roll):
		frame = frame * Basis(Vector3.BACK, roll)
	if girth != 1.:
		frame.x *= girth
		frame.y *= girth
	prop(key, center, frame.scaled(Vector3.ONE * size), c, alpha)

func _tray(key: String) -> Tray:
	var tray: Tray = parts.get(key)
	if not tray:
		if not sources.has(key):
			push_error("Unknown fitting " + key)
			return null
		var material := fittings
		if key in NARROW or key in ["crystal","stone","chunk"]:
			if not width_materials.has(key):
				var paint := fittings.duplicate() as ShaderMaterial
				if key in NARROW:paint.set_shader_parameter("fine_width",NARROW[key])
				if key == "crystal":paint.set_shader_parameter("ice_cut",true)
				if key in ["stone","chunk"]:paint.set_shader_parameter("rock_cut",true)
				width_materials[key] = paint
			material = width_materials[key]
		var slots := 384 if key == "link" else (192 if key in SPARES else ceiling)
		tray = Tray.new(art, sources[key], material, slots)
		tray.loose = key in ["leaf","paper","feather","scale","coin","petal","chunk","bamboo","reed"]
		tray.broad = key in ["bell","fan","drum"]
		parts[key] = tray
	return tray

func prop(key: String, center: Vector3, basis: Basis, c: Color, alpha := 1.) -> void:
	var opacity := clampf(alpha * c.a, 0., 1.)
	if opacity < .008 or absf(basis.determinant()) < .000000002:
		return
	var tray := _tray(key)
	if tray == null:return
	if tray.n >= tray.limit:
		skipped += 1
		return
	if not tray.active:
		tray.active = true
		active.append(tray)
	used += 1
	drawn += 1
	if mix > .0:
		opacity *= _mist if tray.loose else _solid
		if tray.broad and mix > .22:
			# 钟壁内外两层和交叠的扇羽都会积色。只让大件随拥挤度渐隐，
			# 保留小铃、手中折扇及兵器的原色。用轴长平方判断尺寸，避免开方。
			var crowd := smoothstep(.22, .82, mix)
			var depth := basis.z.length_squared()
			match key:
				"bell":
					opacity *= 1. - .64 * crowd * smoothstep(1.71 * 1.71, 2.34 * 2.34, depth)
				"fan":
					opacity *= 1. - .55 * crowd * smoothstep(1.38 * 1.38, 1.45 * 1.45, depth)
				"drum":
					# 石秀的宽面战鼓。排除月蚀的薄盘和冲锋时的厚滚筒。
					var face := basis.x.length_squared()
					if depth > 1. and depth < face * .7 * .7:
						opacity *= 1. - .53 * crowd * smoothstep(1.62 * 1.62, 1.86 * 1.86, face)
	tray.put(Transform3D(basis, center), Color(c.srgb_to_linear(), opacity))

func commit() -> void:
	silk.commit()
	tides.commit()
	for i in range(active.size() - 1, -1, -1):
		var tray := active[i]
		tray.flush()
		if not tray.active:
			active.remove_at(i)
	submitted = active.size()

# Ballistic ejecta with a directional bias, a fast fine fraction and slower
# tumbling debris. Seed, velocity and time are functions of this hit alone.
func burst(p: Vector3, dir: Vector3, r: float, c: Color, u: float, count := 7, mode := 0) -> void:
	if u < .0 or u >= 1. or r < .009 or count <= 0:
		return
	var across := Vector3(dir.x, 0., dir.z)
	var side := minf(1., across.length())
	var aim := atan2(across.z, across.x) if side > .001 else .0
	var key: String = ["", "chunk", "", "bamboo", "", "crystal"][clampi(mode, 0, 5)]
	var seed := fposmod(p.x * .963 + p.z * .273, 1.)
	for i in mini(count, 36):
		var s := fposmod(seed + (i + 1) * .618033989, 1.)
		var a := aim + (fposmod(i * .381966 + seed * .29, 1.) - .5) * lerpf(TAU, 2.25, side)
		var v := axis(a)
		var t := (u - .053 * s) / (.69 + .254 * fposmod(i * .757 + seed, 1.))
		if t <= 0. or t >= 1.:
			continue
		var w := (.18 + .8 * s) * r
		var h := minf(1.9, (.36 + .24 * (1. - side) - .22 * s) * r)
		var y := 4. * t * (1. - t) * h
		var offset := v * w * t + Vector3.UP * y
		var velocity := v * w + Vector3.UP * (4. * h * (1. - 2. * t))
		var size := clampf(r * .093, .043, .22) * (.63 + .49 * s)
		var fade := smoothstep(.0, .075, t) * (1. - smoothstep(.61, 1., t))
		var tip := p + offset
		match mode:
			1, 3, 5:
				var rotation := Basis(v, i + t * 6.7) * Basis(Vector3.UP, a + t * 4.3)
				var scale := Vector3(.38,.55,1.9) if mode == 3 else Vector3(.83,.69,1.14)
				prop(key, tip, rotation * Basis.from_scale(scale * size * 1.4), c, fade)
				if i % 3 == 0:
					puff(tip - velocity * .034, size * 2.36, c, .27 * fade, 7 if mode == 5 else 1, t)
			2:
				ribbon(tip - velocity * .045, tip, size * .74, c, fade * .87, 2, t)
				glow(tip, size * .57, c.lerp(Color.WHITE, .48), .66 * fade, .63)
			4:
				tip += Vector3.UP * t * t * h + Vector3(.53, .0, -.17) * t * t
				ribbon(tip - velocity * .043, tip, size * .63, c, .91 * fade, 3, t)
				glow(tip, size * .46, c.lerp(Color("ffdf98"), 1. - t), fade, 1.48)
			_:
				line(tip - velocity * (.079 - .042 * t), tip, size * .17, c, fade, 1.56)
				glow(tip, size * .37, c.lerp(Color.WHITE, .36), fade, 1.05)
