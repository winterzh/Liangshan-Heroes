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
const STEEL := Color("79c5f0")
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

# 金色气痕绕过后脑，向额角收尖。两处四芒铜星各有实心棱面。
# 眼、鼻和命中点前方留白，眩晕与击中火花用不同的运动方向。
func _daze(f: Forge) -> void:
	for s: float in SIDES:
		var arc: Array = []
		var glint: Array = []
		for i in 23:
			var t := i/22.
			var angle := lerpf(-1.201, 1.156, t)
			var radius := .351 + .061 * sin(PI * t) - .029 * t
			var x := s * radius * cos(angle)
			var y := .144 - .134 * t + .019 * sin(PI * 2. * t) + .034*s
			var z := .221 * sin(angle)
			var width := .0019 + .026 * sin(PI*t) * (.41+.95*t)
			arc.append(Vector4(x, y, z, width))
			if i % 2 == 0:
				glint.append(Vector4(1.066*x, y-.031-.021*sin(PI*t), z*.91,
						.0015+.0095*sin(PI*t)))
		f.path(arc, Color("e59226"), Vector3(s, .0, .0), .43, .54, s, 6)
		f.path(glint, Color("fbcc76"), Vector3(s, .0, .0), .54, .22, s, 4)
		var gem := Vector3(.311*s, .149+.021*s, .086)
		for n in 3:
			var at := gem if not n else gem+Vector3(.114*s, -.16, .076)
			var axis := Vector3(.221*s, 1., .0).normalized()
			var reach := .082
			var wide := .027
			if n == 1:
				axis = Vector3(axis.y, -axis.x, .0)
				reach = .063
				wide = .019
				at = gem
			elif n == 2:
				reach = .031
				wide = .013
			var shape := []
			for t: float in [-1., -.26, .0, .26, 1.]:
				var p := at+axis*(t*reach)
				shape.append(Vector4(p.x,p.y,p.z,.0014+wide*pow(1.-absf(t),2.36)))
			f.path(shape, Color("ffdc81") if n==0 else Color("fff0b0"), FRONT, .88, .19, .0, 4)

# 挑衅为两片向上反卷的赤铜刃。边缘单走一条细亮刃，内侧保留氧化的暗面。
func _barbs(f: Forge) -> void:
	for s: float in SIDES:
		var plate := []
		var bevel := []
		var copper := []
		for i in 17:
			var t := i/16.
			var x := s*(.196+.262*sin(1.94*t)+.044*t)
			var y := -.209+.397*pow(t,1.43)
			var z := .108+.054*sin(3.98*t)-.086*t
			var w := .003+.068*pow(maxf(0.,sin(PI*t)),.89)*(.84+.33*t)
			plate.append(Vector4(x,y,z,w))
			var rim := w*(1.0-.3*t)
			bevel.append(Vector4(x+s*rim*sin(2.17*t),y-rim*cos(2.17*t),z+.005,
					.0014+.012*sin(PI*t)))
			copper.append(Vector4(x-.011*s,y+.009,z+.41*w,
					.001+.012*sin(PI*t)))
		f.path(plate, Color("b22d1e"), FRONT, .46, .56, .22*s, 6)
		f.path(bevel, Color("fca03f"), FRONT, .87, .46, .22*s, 4)
		f.path(copper, Color("e36026"), FRONT, .55, .72, .22*s, 4)
		f.path([Vector4(.362*s,-.224,.11,.001),Vector4(.469*s,-.167,.091,.021),
				Vector4(.534*s,-.087,.071,.022),Vector4(.578*s,.035,.046,.002)],
				Color("e5351e"), FRONT,.45,.28,.48*s,5)


# 用两片带金线的暗紫绢模拟障目，两端朝后。中央留出角色眼睛和面部。
func _veil(f: Forge) -> void:
	for s: float in SIDES:
		var cloth := []
		var ribbon := []
		var selvage := []
		for i in 19:
			var t := i/18.
			var x := s*(.11+.382*t)
			var y := .052-.107*sin(t*3.2)+.031*sin(t*6.3)
			var z := .145-.254*t+.046*sin(4.09*t)
			var w := .007+.063*sin(PI*(.15+.844*t))
			cloth.append(Vector4(x,y,z,w))
			selvage.append(Vector4(x,y+.87*w,z+.011,.0017+.0076*sin(t*PI)))
			ribbon.append(Vector4(x,y-.018-.122*t,z-.027*t,.001+.032*sin(PI*t)))
		f.path(cloth, Color("3c275f"), FRONT, .26, .09, .75*s, 6)
		f.path(selvage, Color("c49ad9"), FRONT, .47, .44, .75*s, 4)
		f.path(ribbon, Color("7954a4"), FRONT, .29, .04, .93*s, 4)
		f.path([Vector4(.22*s,.066,.156,.001), Vector4(.33*s,.072,.095,.014),
				Vector4(.412*s,.11,.009,.011), Vector4(.499*s,.151,-.052,.001)],
				Color("9464be"),FRONT,.48,.18,.16*s,4)


# 缄口。胸前一枚朱漆方印，两条符脚下垂。印面用有厚度的篆刻笔画。
func _seals(f: Forge) -> void:
	for s: float in SIDES:
		var slip := []
		var border := []
		for i in 9:
			var t := i*.125
			var x := s*(.038+.166*t+.012*sin(5.4*t))
			var y := .047-.297*t
			var z := .043-.064*t+.022*cos(8.*t+1.45*s)
			var w := .047*(1.-.395*t*t)
			slip.append(Vector4(x,y,z,w))
			border.append(Vector4(x+.74*w*s,y+.41*w,z+.008,.0046))
		f.path(slip, Color("b39066"), FRONT, .172, .04, .515*s, 6)
		f.path(border, Color("932c1d"), FRONT, .73, .13, .515*s, 4)
		f.path([Vector4(.062*s,.0,.04,.006),Vector4(.148*s,.051,.004,.023),
				Vector4(.216*s,.102,-.037,.021),Vector4(.241*s,.101,-.079,.003)],
				Color("702021"),FRONT,.35,.18,.17*s,5)
	f.path([Vector4(.0,.0,.038,.158),Vector4(.0,.0,.086,.169),
			Vector4(.0,.0,.107,.157)], Color("6c1716"), Vector3(.707,.707,.0),1.,.12,.0,4)
	f.path([Vector4(.0,.0,.108,.148),Vector4(.0,.0,.12,.138)],
			Color("a3271d"),Vector3(.707,.707,.0),1.,.21,.0,4)
	f.oval(Vector3(.0,.0,.116), Vector3(.105,.105,.0), Vector3(-.105,.105,.0), .0085, Color("e8b568"),4)
	# 左圭、右寸，以毫米数给出刀口，不依赖文字纹理或系统字库。
	for mark: Vector4 in [
			Vector4(-72,54,-9,54),Vector4(-79,19,-3,19),Vector4(-42,77,-42,21),
			Vector4(-73,-16,-11,-16),Vector4(-81,-64,-1,-50),Vector4(-42,6,-42,-56),
			Vector4(1,31,80,31),Vector4(55,79,55,-67),Vector4(55,-67,27,-63),
			Vector4(8,2,26,-21)]:
		f.path([Vector4(.001*mark.x,.001*mark.y,.122,.0068),Vector4(.001*mark.z,.001*mark.w,.123,.0081)],
				Color("ffd982"),FRONT,.43,.49,.0,4)


# 蓝钢护腕、铆钉和两节断链。末节晃动幅度高于靠手的铜环。
func _shackle(f: Forge) -> void:
	f.oval(Vector3.ZERO,Vector3.RIGHT*.114,FRONT*.114,.037,Color("2b3b54"),16)
	for s: float in SIDES:
		f.oval(UP*(s*.033),Vector3.RIGHT*.119,FRONT*.119,.0117,Color("92c2db"),16)
		f.path([Vector4(.065*s,.0,.098,.021),Vector4(.072*s,.0,.137,.021),
				Vector4(.074*s,.0,.142,.015)],GOLD,UP,1.,.75,.0,6)
	f.oval(Vector3(.0,-.089,.121),Vector3.RIGHT*.059,UP*.092,.019,Color("d18a39"),12)
	f.oval(Vector3(.0,-.217,.123),Vector3(.036,0.,.04),UP*.086,.022,STEEL,10)
	f.path([Vector4(.036,-.377,.14,.021),Vector4(.063,-.336,.142,.022),
			Vector4(.059,-.302,.147,.023),Vector4(.017,-.272,.14,.023),
			Vector4(-.039,-.289,.139,.021),Vector4(-.055,-.325,.129,.022),
			Vector4(-.039,-.376,.124,.02)], Color("7299b4"),FRONT,.95,.78,.0)
	f.path([Vector4(-.02,-.361,.138,.002), Vector4(.0,-.382,.148,.012),
			Vector4(-.013,-.392,.157,.009),Vector4(.004,-.419,.161,.002)],
			Color("c2edff"),FRONT,.66,.25,.0,4)


# 盘根从土下钻出，朝脚踝收紧。扭棱、刺和卷叶与藤蔓共用节点。
func _vines(f: Forge) -> void:
	for s: float in SIDES:
		var stem: Array = []
		var ribs: Array = []
		for i in 30:
			var t := i/29.
			var angle := TAU*s*(1.139*t+.207)
			var r := .543-.226*t+.046*sin(3.*angle+.61*s)
			var out := Vector3(cos(angle),.0,sin(angle))
			var tangent := out.cross(UP)*s
			var h := -.056+.562*t+.068*cos(2.*angle)+.021*sin(6.*angle)
			var p := out*r+UP*h
			var w := (.046-.022*t+.006*cos(4.*angle))*(1.-.95*smoothstep(.83,1.,t))
			stem.append(Vector4(p.x,p.y,p.z,w))
			if i%2==0:
				var crest := p+(out*cos(19.*t)+UP*sin(19.*t))*w*.79
				ribs.append(Vector4(crest.x,crest.y,crest.z,w*.326))
			if i in [5,14,23]:
				var a := p+out*.062-tangent*.03+UP*.061
				var b := p+out*.126-tangent*.063+UP*.142
				var tip := p+out*.168-tangent*.127+UP*.18
				f.path([Vector4(p.x,p.y,p.z,.006),Vector4(a.x,a.y,a.z,.021),
						Vector4(b.x,b.y,b.z,.05),Vector4(tip.x,tip.y,tip.z,.001)],
						Color("9ba837") if i!=14 else Color("639442"),out+UP,.22,.07,.31,4)
				if i!=23:
					var foot := p+out*.146+tangent*.116
					var middle := p.lerp(foot,.64)+tangent*.055
					f.path([Vector4(foot.x,-.063,foot.z,.044),Vector4(middle.x,p.y*.49,middle.z,.032),
							Vector4(p.x,p.y,p.z,.021)],Color("724429"),tangent,.94,.12,.062,4)
			elif i in [9,17,25]:
				var spike := p+out*.046+tangent*.011+UP*.014
				var point := p+out*.081+tangent*.062+UP*.081
				f.path([Vector4(p.x,p.y,p.z,.019),Vector4(spike.x,spike.y,spike.z,.02),
						Vector4(point.x,point.y,point.z,.001)],Color("cda14c"),tangent,.77,.13,.12,4)
		f.path(stem,Color("448345") if s>.0 else Color("82562d"),UP,.884,.08,.06*s,5)
		f.path(ribs,Color("a7c25b") if s>.0 else Color("aa803e"),UP,.83,.07,.06*s,4)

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

const ControlState = preload("res://chronicle/core/shown_control90.gd")

static func shows_stun(unit: SagaUnit, ahead := .0) -> bool:
	return ControlState.shows_stun(unit, ahead)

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
	# 分别计算金星与气痕的净距，避免因后缘的深度把前面的标记压到下巴。
	var edge: float
	if mask & STUN:
		edge = maxf(.302*c, .217*c + .247*s)
	elif mask & TAUNT:
		edge = .243*c + .068*s
	else:
		edge = maxf(.187*c + .127*s, .127*c + .149*s)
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
	var ornament := size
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
			var eye: Vector3 = show.stage.eye.global_position
			if mask & STUN:
				# 接近人物时收拢至鬓角。拉回指挥视角时保持原本的辨识距离。
				ornament *= lerpf(.842, 1.37, smoothstep(8., 37., head.distance_to(eye)))
			else:
				ornament *= lerpf(.78, 1.12, smoothstep(9., 35., head.distance_to(eye)))
			temple = _temple(head, feet + UP * (height + .1), eye, pose.z, ornament, mask)
	var hand_scale := size*lerpf(.87, 1.23, smoothstep(8., 32., feet.distance_to(show.stage.eye.global_position)))
	var submitted := 0
	if mask & STUN:
		submitted |= _put(STUN, temple, pose, ornament, unit._stun_t - ahead, t)
	elif mask & TAUNT:
		submitted |= _put(TAUNT, temple, pose, ornament, unit._taunt_t - ahead, t)
	elif mask & BLIND:
		submitted |= _put(BLIND, temple, pose, ornament, unit._blind_t - ahead, t)
	if mask & SILENCE:
		var chest: Vector3 = head.lerp(feet, .187) if animal else model.joint("Chest").lerp(head, .17)
		chest.y = minf(chest.y, head.y - .269 * size)
		chest += pose.z * (.29 if animal else .279) * size
		submitted |= _put(SILENCE, chest, pose, hand_scale, unit._silence_t - ahead, t)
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
		var clearance: float = (other - wrist).dot(pose.z)/size
		var near_face := smoothstep(-.26, -.125, (wrist.y-head.y)/size)
		near_face *= 1. - smoothstep(.194,.319,absf((wrist-head).dot(pose.x))/size)
		var turn := maxf(smoothstep(.077,.283,clearance), near_face)
		# 传递时沿外弧越过衣襟，不在临界角度从一只手瞬跳到另一只手。
		wrist = wrist.lerp(other,turn)
		wrist += pose.z * (.041+.231*sin(turn*PI)) * size
		wrist.y = clampf(wrist.y, feet.y + .44 * size, head.y - .139 * size)
		submitted |= _put(DISARM, wrist, pose, hand_scale, unit._disarm_t - ahead, t)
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
