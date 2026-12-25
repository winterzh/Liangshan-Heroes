extends RefCounted
## 装饰树和碎石的接地痕迹。可采树、建筑和永久山岩分别由
## footings 与 valley_light 负责。只读取散布后的静态变换，不读回显存。
const ROOTS := {
	"Pine":.94, "PineInk":1.02, "Maple":.86, "MapleInk":.92,
	"Willow":.98, "WillowInk":1.02, "Bamboo":.67,
}
# Share the already filtered root channel, never a second map. No broad
# tree shadow is stored under stalks or floating leaves.
const REED := {"Bulrush":.343,"Reeds":.422,"BankSedge":.299,"Sedge":.27,"Lotus":.699}
const PER_METRE := 5
const PER_CELL := PER_METRE * 2
const STRIDE := 4
const STONE := "Stone"
const LOCAL_LEVELS := 3
const ALIGN := 1 << LOCAL_LEVELS
var halo := 1
var size := Vector2i.ZERO
var cells := {}
var dirty := {}
# 完整 RGBA 包由基底和各 mip 依次组成。仅 QA 取基底快照，日常预览原地修改。
var packet := PackedByteArray()
var data: PackedByteArray:
	get:return packet.slice(0, size.x * size.y * STRIDE)
var atlas: ImageTexture
var uploads := 0
var timing := false
var last_us := Vector3i.ZERO


class Foot:
	var centre: Vector2
	var area: Rect2i
	var broad := .0
	var form: Vector3
	var channel: int

	func _init(tf: Transform3D, kind: String) -> void:
		centre = Vector2(tf.origin.x, tf.origin.z) * PER_METRE
		var along := Vector2(tf.basis.x.x, tf.basis.x.z)
		var sx := along.length()
		var sz := tf.basis.z.length()
		var a: float
		var b: float
		if kind == STONE:
			# 石块原型约 1.4 × 1.2 米，石边湿痕略宽于其埋入地表的半径。
			channel = 1
			a = .74 * sx + .19
			b = .59 * sz + .16
		elif REED.has(kind):
			channel = 0
			a = float(REED[kind]) * sx + .056
			b = .927 * float(REED[kind]) * sz + .053
		else:
			channel = 0
			a = float(ROOTS[kind]) * sx
			b = .83 * float(ROOTS[kind]) * sz
			# 与原来一米格地形顶点的树下漫反射衰减同半径，改用接地图以便随建造撤销。
			broad = 1.714 * sx * PER_METRE
		a = clampf(a, .25, 1.85) * PER_METRE
		b = clampf(b, .25, 1.85) * PER_METRE
		var limit := Vector2.ONE * maxf(maxf(a, b), broad)
		var lo := Vector2i((centre - limit).floor())
		area = Rect2i(lo, Vector2i((centre + limit).ceil()) - lo)
		var axis := along.normalized()
		var u := 1. / (a * a)
		var v := 1. / (b * b)
		var cross := (u - v) * axis.x * axis.y
		form = Vector3(v + (u - v) * axis.x * axis.x, 2. * cross, u - (u - v) * axis.x * axis.x)


func capture(field, geo, plots) -> void:
	if DisplayServer.get_name() == "headless":return
	if not field.defense and (DesktopHost.mobile or not field.level in ["level1","level2","level3","level4","level5","level6","level7","level8"]):return
	size = Vector2i(field.w, field.h) * PER_CELL
	for batch: Array in geo.batches.values():
		var kind: String = batch[0]
		if kind != STONE and not ROOTS.has(kind) and (not REED.has(kind) or DesktopHost.mobile):continue
		for tf: Transform3D in batch[1]:
			if tf.origin.y < -.44 or tf.basis.x.length_squared() < .002:continue
			var cell := Vector2i(floori(tf.origin.x * .5), floori(tf.origin.z * .5))
			if cell.x < 0 or cell.y < 0 or cell.x >= field.w or cell.y >= field.h:continue
			if not cells.has(cell):cells[cell] = []
			var foot := Foot.new(tf, kind)
			# 八幕在顶点上已有大片林荫，只补根颈与碎石的贴地细节。
			if not field.defense:foot.broad = 0.
			cells[cell].append(foot)
			halo = maxi(halo, ceili(foot.area.size.x * .5 / PER_CELL))
	if cells.is_empty():return
	packet.resize(size.x * size.y * STRIDE)
	packet.fill(0)
	# 乘法遮蔽逐次取整。首次生成和后续局部刷新均以行优先，保证复原逐字节相同。
	_draw(Vector2i.ZERO, size, plots.refs if plots else {})
	if plots:plots.contacts79 = self


func _paint(foot: Foot, lower: Vector2i, upper: Vector2i) -> void:
	var centre := foot.centre
	var lo := foot.area.position.max(lower)
	var hi := foot.area.end.min(upper)
	if lo.x >= hi.x or lo.y >= hi.y:return
	var q := foot.form
	for y in range(lo.y, hi.y):
		var dz := y + .5 - centre.y
		var cross := q.y * dz
		var peak := 1. - dz * dz * q.z
		var index := (y * size.x + lo.x) * STRIDE + foot.channel
		for x in range(lo.x, hi.x):
			var dx := x + .5 - centre.x
			var weight := peak - (q.x * dx + cross) * dx
			if weight > 0.:
				packet[index] = maxi(packet[index], roundi(255. * minf(weight, 1.)))
			if foot.broad > 0.:
				var dd := dx * dx + dz * dz
				if dd < foot.broad * foot.broad:
					# BA 各存宽影吸收率的高低八位。保留多棵树交叠的乘积，不增加一次地表采样。
					var loss := .256 * (1. - smoothstep(foot.broad * .214, foot.broad, sqrt(dd)))
					var absorbed := (packet[index + 2] << 8) | packet[index + 3]
					absorbed += roundi((65535 - absorbed) * loss)
					packet[index + 2] = absorbed >> 8
					packet[index + 3] = absorbed & 255
			index += STRIDE


func _draw(lo: Vector2i, hi: Vector2i, refs: Dictionary) -> void:
	var lower := lo / PER_CELL - Vector2i.ONE * halo
	var upper := (hi + Vector2i.ONE * (PER_CELL - 1)) / PER_CELL + Vector2i.ONE * halo
	for y in range(lower.y, upper.y):
		for x in range(lower.x, upper.x):
			var cell := Vector2i(x, y)
			if not cells.has(cell) or refs.has(cell):continue
			for foot: Foot in cells[cell]:_paint(foot, lo, hi)


func _store_levels(image: Image, at: Vector2i) -> void:
	var bytes := image.get_data()
	var span := image.get_size()
	var plane := size
	var source := 0
	var target := 0
	for i in LOCAL_LEVELS:
		source += span.x * span.y * STRIDE
		target += plane.x * plane.y * STRIDE
		plane /= 2
		span /= 2
		at /= 2
		# 原样复制局部 RGBA8 像素，避免每次构造新的四兆字节整包。
		for y in span.y:
			var from_row := source + y * span.x * STRIDE
			var to_row := target + ((y + at.y) * plane.x + at.x) * STRIDE
			for x in range(0, span.x * STRIDE, STRIDE):
				packet.encode_u32(to_row + x, bytes.decode_u32(from_row + x))


func _image(changes: Array[Rect2i] = []) -> Image:
	# 偶数层的 2×2 滤波只受相应子块影响。8 像素对齐保证局部前三层与整图同一采样相位。
	# 不满足对齐条件的地图仍全量生成，避免在奇数行列上改变取样。
	if packet.size() == size.x * size.y * STRIDE:
		var full := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, packet)
		full.generate_mipmaps()
		if size.x % ALIGN == 0 and size.y % ALIGN == 0:packet = full.get_data()
		return full
	var source := Image.create_from_data(size.x, size.y, true, Image.FORMAT_RGBA8, packet)
	var crops: Array[Image] = []
	for rect in changes:
		var lo := (rect.position / ALIGN) * ALIGN
		var hi := ((rect.end + Vector2i.ONE * (ALIGN - 1)) / ALIGN) * ALIGN
		var crop := source.get_region(Rect2i(lo, hi-lo))
		crop.generate_mipmaps()
		crops.append(crop)
	# 先释放共享的只读图像引用，再写入局部层，避免触发整图写时复制。
	source = null
	for i in changes.size():_store_levels(crops[i], (changes[i].position / ALIGN) * ALIGN)
	# 从第三级起直接让 Godot 在原尺寸上生成余下各级，包括 110×115 的奇数边界。
	var span := size
	var offset := 0
	for i in LOCAL_LEVELS:
		offset += span.x * span.y * STRIDE
		span /= 2
	var pixels := packet.slice(offset, offset + span.x * span.y * STRIDE)
	var tail := Image.create_from_data(span.x, span.y, false, Image.FORMAT_RGBA8, pixels)
	tail.generate_mipmaps()
	packet.resize(offset)
	packet.append_array(tail.get_data())
	return Image.create_from_data(size.x, size.y, true, Image.FORMAT_RGBA8, packet)


func bind(field) -> void:
	if cells.is_empty():return
	atlas = ImageTexture.create_from_image(_image())
	field.material.set_shader_parameter("foot_contact79", atlas)
	field.material.set_shader_parameter("foot_contact79_enabled", true)


func invalidate(cell: Vector2i) -> void:
	# 同一预览移动时交叠格会先显后藏，不需要重画接地图。
	if cells.has(cell) and not dirty.erase(cell):dirty[cell] = true


func refresh(refs: Dictionary) -> void:
	if dirty.is_empty():return
	var begin := Time.get_ticks_usec() if timing else 0
	# 引用计数已经由 plots 更新。只重算实际有根的格子附近，不累乘阴影，
	# 不留下被房屋覆盖的树根，也不擦除相邻处仍然存在的树木或石块。
	# 变化范围是地物足迹本身，不含用于查找邻树的 halo。两片相距很远时分开处理。
	var changes: Array[Rect2i] = []
	var region := Rect2i(Vector2i.ZERO, size)
	for cell: Vector2i in dirty:
		for foot: Foot in cells[cell]:
			var bounds := foot.area.intersection(region)
			for i in range(changes.size() - 1, -1, -1):
				var joined := changes[i].merge(bounds)
				if joined.get_area() > changes[i].get_area() + bounds.get_area() + ALIGN * ALIGN:continue
				changes.remove_at(i)
				bounds = joined
			changes.append(bounds)
	for bounds in changes:_rebuild(bounds,refs)
	dirty.clear()
	if atlas:
		var painted := Time.get_ticks_usec() if timing else 0
		var image := _image(changes)
		var prepared := Time.get_ticks_usec() if timing else 0
		atlas.update(image)
		if timing:last_us = Vector3i(painted-begin,prepared-painted,Time.get_ticks_usec()-prepared)
		uploads += 1


func _rebuild(bounds: Rect2i, refs: Dictionary) -> void:
	var lo := bounds.position
	var hi := bounds.end
	for y in range(lo.y, hi.y):
		for k in range((y * size.x + lo.x) * STRIDE, (y * size.x + hi.x) * STRIDE, STRIDE):
			packet.encode_u32(k, 0)
	_draw(lo, hi, refs)
