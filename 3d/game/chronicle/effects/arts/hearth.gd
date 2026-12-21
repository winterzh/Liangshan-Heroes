extends RefCounted
## 地火只用既有的 GroundFireFx、地面网格、体积火和灯光名额。区域时钟属于战斗层。
const Surface = preload("res://chronicle/effects/arts/hearth.gdshader")
const CELL_M := float(GameMap.CELL) / 16.
const RIM_LIMIT := 8
const ENCLOSED := Vector3(.0, .0, -2.)
# 纹样编号、原粒子额度比例、灯光倍率、火色、逐招说明。0 留给宋江和未署名的地火。
const BOOK := {
	"wang_ying_w": [1, .81, .67, "ff5526", "碎壶沿七道扇形油渍落地，火舌从油洼贴地回燃"],
	"zhu_gui_q": [2, .64, .61, "ff8931", "五道断续酒迹从炭壳下透红，细焰沿龟裂向外引燃"],
	"wu_fire": [3, .66, .63, "ffab49", "锦囊密信散成焦纸，金焰沿折痕窜起，灰屑顺风升腾"],
	"ling_cannon": [4, .77, .82, "ff5425", "炸坑边缘翻出碎铁，放射状焦痕间喷出短促烟火"],
	"wei_fire": [5, .76, .68, "ff6a27", "纵横火绳在九个结点依次亮起，结上烈焰向阵心收拢"],
	"xie_zhen_r": [6, .59, .46, "ff7332", "两条蛇形炭脊沿整条火线交错延烧，鳞纹从余烬里显出"],
	"wei_dingguo_e": [7, .5, .34, "ffb548", "踏过的短焰留下两枚焦足印，金色火萤从暗灰中浮起"],
}
var id: String
var fuel: int
var axis := Vector2.RIGHT
var density: float
var intensity: float
var tint: Color
var masked := false
var window := Rect2i()
var texels := PackedByteArray()
var mask: ImageTexture
var pieces: MeshInstance3D

class Join:
	var key: int
	var cut: Vector3

var _joins: Array[Join] = []
var _planes := PackedVector3Array()
var _plane_count := 0
var _eye_tick := -1
var _in_frame := false

static func sign_field(show, fx, aid: String, origin: Vector2, actor) -> void:
	# 只记录玩家亲眼看到的泼洒方向。旧档和盲区用固定朝向，不用施法者的当前坐标反推。
	if aid not in ["wang_ying_w", "zhu_gui_q", "wei_fire", "xie_zhen_r"]:
		return
	if not is_instance_valid(actor) or actor._invis_t > .0 or actor.hidden_in_reeds \
			or not show.host.in_sight(actor) or not show.host.seen(origin) or not show.host.seen(fx.position):
		return
	for i in range(show.pending.size() - 1, -1, -1):
		var cue = show.pending[i]
		if cue.actor != actor or cue.phase != "release" or cue.id != aid or cue.serial != actor._cast_serial:
			continue
		# 朱贵的酒星从一个固定的相位分成五叉。其他技能以投掷方向为中轴。
		var heading := Vector2.from_angle(cue.seed) if aid == "zhu_gui_q" else Vector2(cue.dir.x, cue.dir.z)
		fx.set_meta("fuel_axis", heading)
		return

static func find_row(art, fx, signature: String) -> Dictionary:
	# 新施法可直接用签名筛选。读档与沿途落火没有签名，原有两张表在同一循环内
	# 顺序追加，按位置、半径和余时一一配对。同一行不交给两个重合的火场。
	var nearest := .071
	var best := {}
	for row: Dictionary in art.battle._ground_dots:
		var delta := absf(float(row.t) - float(fx.t))
		if delta >= nearest or absf(float(row.r) - float(fx.rad)) > .02 or fx.position.distance_squared_to(row.pos) > .001:
			continue
		var aid := str(row.get("ability_id", ""))
		if not signature.is_empty() and signature != aid:
			continue
		if aid in art.company.residue.SURROGATES and art.company.handles(aid):
			continue
		if not aid.is_empty():
			var kind: String = art.battle.ability_def(aid).get("effect", {}).get("kind", "")
			if kind not in ["fire_dot", "fire_line", "fire_trail", "meteor"]:
				continue
		var claimed := false
		for field in art.fields.values():
			if is_same(field.fire_row, row):
				claimed = true
				break
		if not claimed:
			best = row
			nearest = delta
			if delta <= .00001:
				break
	return best

func bind(fx, aid: String) -> void:
	id = aid
	var entry: Array = BOOK[id]
	fuel = entry[0]
	density = entry[1]
	intensity = entry[2]
	tint = Color(entry[3])
	var heading = fx.get_meta("fuel_axis", Vector2.RIGHT)
	if heading is Vector2 and heading.is_finite() and heading.length_squared() > .01:
		axis = heading.normalized()

func prepare(material: ShaderMaterial) -> void:
	material.set_shader_parameter("fuel", fuel)
	material.set_shader_parameter("fuel_axis", axis)

func _join(key: int, delta: Vector2, radius: float, other: float, gap: float) -> void:
	# 圆心连线与两圆公共弦垂直。把弦换到本盘的纹样坐标，保留邻盘外的弧段。
	# 半径不等时弦可以越过圆心，完全被包住的盘只留火焰与焦土。
	var joint := Join.new()
	joint.key = key
	joint.cut = ENCLOSED
	if gap + radius > other:
		var n := delta / gap
		var offset := (gap * gap + radius * radius - other * other) / (2. * gap * radius)
		joint.cut = Vector3(axis.dot(n), axis.cross(n), offset)
	# 强重叠先用名额。超额时仅多保留部分边缘，不向空地扩张。
	var index := _joins.size()
	while index > 0 and _joins[index - 1].cut.z < joint.cut.z:
		index -= 1
	_joins.insert(index, joint)

func link(field) -> void:
	if fuel != 6 and fuel != 7:
		return
	_planes.resize(RIM_LIMIT)
	field.disk.set_shader_parameter("rim_count", 0)
	field.disk.set_shader_parameter("rim_planes", _planes)
	var own: int = field.source.get_instance_id()
	var fields: Dictionary = field.owner_fx.fields
	# 地火位置固定，只在生成或恢复时配对。不从轨迹、施法者或地面伤害表推算下一段。
	for key: int in fields:
		var peer = fields[key]
		if key == own or not peer.hearth or peer.hearth.id != id or peer.fire_row.foe != field.fire_row.foe:
			continue
		if not is_instance_valid(peer.source) or peer.source.is_queued_for_deletion() or peer.fire_row.t <= .0:
			continue
		var delta: Vector2 = (peer.start - field.start) / 16.
		var gap := delta.length()
		if gap >= field.r + peer.r:
			continue
		if gap == .0 and field.r == peer.r:
			# 原地踏火可反复落在同一点。只让余时最长的一片描边，同寿时保留先落下的。
			if field.fire_row.t > peer.fire_row.t:
				peer.hearth._join(own, -delta, peer.r, field.r, gap)
			else:
				_join(key, delta, field.r, peer.r, gap)
			continue
		if gap + peer.r > field.r:
			_join(key, delta, field.r, peer.r, gap)
		if gap + field.r > peer.r:
			peer.hearth._join(own, -delta, peer.r, field.r, gap)

func in_view(field) -> bool:
	# 同一轮刷新中相邻盘可能还没轮到，不能依赖上一帧的 active 或遮罩。
	if field.fire_row.t <= .0 or not field.host.seen(field.start):
		return false
	var tick: int = field.owner_fx.ticks
	if tick != _eye_tick:
		_eye_tick = tick
		_in_frame = field.host.stage.eye.contains_effect(field.position, field.position, field.r, 104., 3.5)
	return _in_frame

func update_rim(field) -> void:
	if _planes.is_empty():
		return
	var count := 0
	var changed := false
	if field.active:
		var fields: Dictionary = field.owner_fx.fields
		for i in range(_joins.size() - 1, -1, -1):
			var joint := _joins[i]
			var peer = fields.get(joint.key)
			if not peer or not is_instance_valid(peer.source) or peer.source.is_queued_for_deletion() or peer.fire_row.t <= .0:
				_joins.remove_at(i)
				continue
			if not peer.hearth.in_view(peer):
				continue
			if _planes[count] != joint.cut:
				_planes[count] = joint.cut
				changed = true
			count += 1
			if count == RIM_LIMIT or joint.cut == ENCLOSED:
				break
	# 失明或熄灭时清掉上次的位置，重新看见以后再按当帧可见的邻居上传。
	if count != _plane_count or changed:
		for i in range(count, _plane_count):
			_planes[i] = Vector3.ZERO
		_plane_count = count
		field.disk.set_shader_parameter("rim_planes", _planes)
		field.disk.set_shader_parameter("rim_count", count)

static func warm(room: SubViewport, art, focus: Vector3) -> void:
	var ink := ShaderMaterial.new()
	ink.shader = Surface
	ink.set_shader_parameter("slopes", art.host.heights)
	ink.set_shader_parameter("age", .64)
	var sheet := MeshInstance3D.new()
	sheet.mesh = art.sheet
	sheet.position = focus
	sheet.material_override = ink
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(sheet)

func _partial(field) -> bool:
	var world: SagaBattle = field.host.battle
	if not world.fog:
		return false
	# 与 seen() 读取同一物理步的视野和临时侦察。探明过的旧格不会永久显示地火。
	if window.size == Vector2i.ZERO:
		var corner: Vector2 = Vector2.ONE * field.source.rad
		var low := world.map.world_to_cell(field.start - corner)
		var high := world.map.world_to_cell(field.start + corner)
		window = Rect2i(low, high - low + Vector2i.ONE)
		texels.resize(window.get_area())
	var current: PackedByteArray = world._sight_now
	var reveal: PackedFloat32Array = world._reveal_t
	var stride: int = world.map.w
	var k := 0
	var dark := false
	var changed := false
	for y in range(window.position.y, window.end.y):
		var offset := y * stride + window.position.x
		for x in window.size.x:
			var value := 255 if current[offset] == 1 or reveal[offset] > .0 else 0
			if texels[k] != value:
				texels[k] = value
				changed = true
			if value == 0:
				dark = true
			offset += 1
			k += 1
	if dark and (changed or not mask):
		var image := Image.create_from_data(window.size.x, window.size.y, false, Image.FORMAT_R8, texels)
		if mask:
			mask.update(image)
		else:
			mask = ImageTexture.create_from_image(image)
			field.disk.set_shader_parameter("lit_cells", mask)
	return dark

func refresh(field) -> void:
	var partial := _partial(field)
	if partial != masked:
		masked = partial
		var rect := Vector4.ZERO
		if masked:
			rect = Vector4(window.position.x * CELL_M, window.position.y * CELL_M,
				1. / (window.size.x * CELL_M), 1. / (window.size.y * CELL_M))
		field.disk.set_shader_parameter("lit_rect", rect)
		# 烟柱和点光会越过未探明的格。局部探亮时仅绘制逐格裁切的火线和碎片。
		if field.spray:field.spray.visible = not masked
		if field.illumination:field.illumination.visible = not masked
	field.disk.set_shader_parameter("banked", masked or not field.spray)

func _quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dye: Color) -> void:
	mesh.set_color(dye)
	for point: Vector3 in [a,b,c, a,c,d]:
		mesh.add_vertex(point)

func fragments(field) -> void:
	if fuel > 4 or field.r < 1.:
		return
	# 同一批网格放置散落物。局部正高度表示离地厚度，顶点再按各自脚下真实坡度落地。
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = field.r
	var scale := clampf(r * .18, .34, 1.24)
	var count := 7 if fuel == 1 or fuel == 3 else 5
	for j in count:
		var angle := float(j) * TAU / count
		var reach := .29 + .34 * fposmod(j * .713, 1.)
		if fuel == 1:
			angle = (j - 3.) * .53
			reach = .54 * (.73 + .2 * sin(j * 2.67))
		elif fuel == 2:
			angle += .31 * cos(3.72 * j)
			reach = .41 + .16 * sin(j * 2.17)
		elif fuel == 4:
			reach = .33 + .055 * sin(4. * j)
		var d := axis.rotated(angle)
		var center := Vector3(d.x * reach * r, .013, d.y * reach * r)
		var edge := Vector3(-d.y, .0, d.x).rotated(Vector3.UP, .62 * sin(j * 5.71))
		var back := edge.cross(Vector3.UP)
		var size := scale * (.69 + .29 * cos(3.76 * j))
		var height: float = [.0, .29, .16, .095, .34][fuel]
		var dye: Color = [Color.WHITE, Color("b9612a"), Color("47291f"), Color("bf8f53"), Color("695852")][fuel].srgb_to_linear()
		var rim := Color("ffb760").srgb_to_linear() if fuel in [1,3] else Color("d34a1d").srgb_to_linear()
		var up := Vector3.UP * size
		var root := center + up * .105
		for i in 3:
			var x := (i - 1.5) * .25
			var y := x + .25
			var a := root + size * (edge * x + back * (.43 * x * x)) + up * (.18 * x * x)
			var b := root + size * (edge * y + back * (.43 * y * y)) + up * (.18 * y * y)
			var c := b + back * (size * .24) + up * (height * (.74 + .25 * sin(j + i * 2.56)))
			var f := a + back * (size * .24) + up * (height * (.74 + .25 * sin(j + (i - 1) * 2.56)))
			_quad(mesh, a, b, c, f, dye * (.74 + .23 * i))
			_quad(mesh, f, c, c + back * size * .056, f + back * size * .056, rim)
			_quad(mesh, a, b, b - up * .083, a - up * .083, dye * .37)
	pieces = MeshInstance3D.new()
	pieces.mesh = mesh.commit()
	pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pieces.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	pieces.layers = 2
	pieces.material_override = field.disk
	pieces.custom_aabb = AABB(Vector3(-r,-26.,-r),Vector3(2.*r,52.,2.*r))
	field.add_child(pieces)
