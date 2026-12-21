extends RefCounted
## 第5关渲染高度场。寻路/射程/伤害仍使用原二维坐标。
## CPU投影和GPU地面共用格点高度，避免人、地面与点击采用不同高度。
const MAX_HEIGHT := 96.0
const CELL := 32.0
var width := 0:
	set(value):
		width = value
		_flat_cells.clear()
var height := 0:
	set(value):
		height = value
		_flat_cells.clear()
# Height grids are assembled before use, including while loading a saved map.
var samples := PackedFloat32Array():
	set(value):
		samples = value
		_rebuild_flat_cells()
var texture: ImageTexture
var _flat_cells := PackedByteArray()

# The four central-difference probes are 8 px from the anchor, less
# than one cell. Adjacent flat cells share corners and hence elevation.
func level_ground(p: Vector2) -> bool:
	if _flat_cells.is_empty(): return false
	var c := p / CELL
	if c.x < 1.0 or c.y < 1.0 or c.x >= width - 2 or c.y >= height - 2:
		return false
	var i := int(c.y) * width + int(c.x)
	return _flat_cells[i] != 0 and _flat_cells[i-1] != 0 and _flat_cells[i+1] != 0 \
			and _flat_cells[i-width] != 0 and _flat_cells[i+width] != 0

func build(w: int, h: int, terrain: PackedInt32Array) -> void:
	width = w + 1
	height = h + 1
	var water_vertices := PackedByteArray()
	water_vertices.resize(width * height)
	# The four corners of each water cell stay at water level.
	for y in range(h):
		var terrain_row := y * w
		var vertex_row := y * width
		for x in range(w):
			if terrain[terrain_row + x] == 0:
				var corner := vertex_row + x
				water_vertices[corner] = 1
				water_vertices[corner + 1] = 1
				water_vertices[corner + width] = 1
				water_vertices[corner + width + 1] = 1
	var height_samples := PackedFloat32Array()
	var pixels := PackedFloat32Array()
	height_samples.resize(water_vertices.size())
	pixels.resize(water_vertices.size())
	for y in range(height):
		var row := y * width
		for x in range(width):
			var index := row + x
			if water_vertices[index] == 0:
				var value := _profile(Vector2(x, y))
				height_samples[index] = value
				pixels[index] = value / MAX_HEIGHT
	samples = height_samples
	var image := Image.create_from_data(width, height, false, Image.FORMAT_RF, pixels.to_byte_array())
	texture = ImageTexture.create_from_image(image)


func _rebuild_flat_cells() -> void:
	_flat_cells.clear()
	if samples.size() != width * height or width < 2 or height < 2:
		return
	_flat_cells.resize(samples.size())
	for y in range(height - 1):
		for x in range(width - 1):
			var i := y * width + x
			var corner := samples[i]
			if corner == samples[i + 1] and corner == samples[i + width] and corner == samples[i + width + 1]:
				_flat_cells[i] = 1

func _profile(p: Vector2) -> float:
	# 寨院位于一整片平地，厅堂仅使用建筑贴图自带的台基。
	# 高差在寨墙以外消化，南侧进寨路为缓坡，不在厅前堆小山。
	var east_west := smoothstep(6.0, 10.0, p.x) * (1.0 - smoothstep(23.0, 27.0, p.x))
	var north_south := smoothstep(22.0, 27.0, p.y) * (1.0 - smoothstep(41.0, 46.0, p.y))
	var courtyard := 18.0 * east_west * north_south
	# 后山用宽缓的连续山脊，绝不抬高院内；与水面相接处提前收至零。
	var north := 92.0 * _hill(p,Vector2(14,13),Vector2(17,14))
	var west := 70.0 * _hill(p,Vector2(3,27),Vector2(7,17))
	var edge_fade := smoothstep(0.0,6.0,p.x) * smoothstep(0.0,6.0,p.y)
	return maxf(courtyard,maxf(north,west)*edge_fade)

func _hill(p: Vector2, center: Vector2, radius: Vector2) -> float:
	var distance := ((p-center)/radius).length()
	return 1.0-smoothstep(0.0,1.0,distance)

func at(p: Vector2) -> float:
	var c := p / CELL
	if c.x < 0.0 or c.x >= width-1 or c.y < 0.0 or c.y >= height-1:
		return 0.0
	var x := int(c.x)
	var y := int(c.y)
	var i := y * width + x
	if not _flat_cells.is_empty() and _flat_cells[i] == 1:
		return samples[i]
	var f := c - Vector2(x, y)
	return lerpf(lerpf(samples[i], samples[i + 1], f.x),
		lerpf(samples[i + width], samples[i + width + 1], f.x), f.y)
