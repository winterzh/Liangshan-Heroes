class_name GameMap
extends Node2D
## 通用地形地图（关卡驱动）：尺寸可变，地形种类带通行性/移速/混色规则。
## 关卡通过 paint 原语（fill_ellipse/paint_path/fill_rect/scatter/set_cell）绘制各自布局，
## 再调用 bake() 建立 AStar 寻路。渲染层套等距投影（见 ISO）。

const CELL := 32

# 等距投影（经典RTS式 2:1 菱形格）：逻辑空间(方格) <-> 屏幕空间。
const ISO := Transform2D(Vector2(1.0, 0.5), Vector2(-1.0, 0.5), Vector2.ZERO)
const ISO_INV := Transform2D(Vector2(0.5, -0.5), Vector2(1.0, 1.0), Vector2.ZERO)

# 建筑占地半径（格）：小建筑至少 1，最大 3。视觉/可点半径/放置预览都由它派生，单一来源——
# 改这一处即同步「建造预览虚影、实际建筑贴图、选取/驻军/修理可点范围」三者，永不再错位。
static func footprint_half_for(radius: float) -> int:
	return clampi(int(round(radius / float(CELL))), 1, 3)

# 建筑贴图边长（px）：跟占地走（(2*half+1) 格再放大 1.5，留出屋檐/旗帜超出地基）。
# 建造预览与落成后的实际贴图都用这条，确保「预览多大、建好就多大」。
static func building_visual_px(half: int) -> float:
	return float(2 * half + 1) * float(CELL) * 1.5

enum T {
	WATER, SHORE, MARSH, REEDS, GRASS, ROAD, FOREST, HALL,
	DRYHILL, CLIFF, TOWN, PLAZA, FIELD, PLAIN, DOCK,
}

# 地形属性表：tex(贴图键), color(占位色), solid(不可通行), sl/sg(梁山/官军移速倍率), rank(混色优先级)
const INFO := {
	T.WATER:   {"tex": "water",   "color": "2b5d8a", "solid": true,  "sl": 0.4,  "sg": 0.4,  "rank": 0},
	T.SHORE:   {"tex": "shore",   "color": "5d6e4e", "solid": false, "sl": 0.9,  "sg": 0.7,  "rank": 1},
	T.MARSH:   {"tex": "marsh",   "color": "5d6e4e", "solid": false, "sl": 0.85, "sg": 0.5,  "rank": 2},
	T.REEDS:   {"tex": "reeds",   "color": "7d8f57", "solid": false, "sl": 0.85, "sg": 0.5,  "rank": 3},
	T.GRASS:   {"tex": "grass",   "color": "6f9c54", "solid": false, "sl": 1.0,  "sg": 1.0,  "rank": 4},
	T.ROAD:    {"tex": "road",    "color": "b59a6a", "solid": false, "sl": 1.15, "sg": 1.15, "rank": 6},
	T.FOREST:  {"tex": "forest",  "color": "3f6e3c", "solid": false, "sl": 0.8,  "sg": 0.8,  "rank": 5},
	T.HALL:    {"tex": "grass",   "color": "6f9c54", "solid": true,  "sl": 1.0,  "sg": 1.0,  "rank": 4},
	T.DRYHILL: {"tex": "dryhill", "color": "b59760", "solid": false, "sl": 1.0,  "sg": 1.0,  "rank": 4},
	T.CLIFF:   {"tex": "cliff",   "color": "7a6242", "solid": true,  "sl": 1.0,  "sg": 1.0,  "rank": 7},
	T.TOWN:    {"tex": "town",    "color": "9a8a72", "solid": false, "sl": 1.1,  "sg": 1.1,  "rank": 6},
	T.PLAZA:   {"tex": "plaza",   "color": "a89a7e", "solid": false, "sl": 1.1,  "sg": 1.1,  "rank": 6},
	T.FIELD:   {"tex": "field",   "color": "8a9550", "solid": false, "sl": 0.95, "sg": 0.9,  "rank": 4},
	T.PLAIN:   {"tex": "grass",   "color": "789c52", "solid": false, "sl": 1.05, "sg": 1.05, "rank": 4},
	T.DOCK:    {"tex": "bridge",  "color": "8a6f4d", "solid": false, "sl": 1.1,  "sg": 1.1,  "rank": 6},
}

# 按 enum T 索引的移速倍率查表（与 INFO sl/sg 严格一一对应，直接数组寻址）
const _SPEED_LIANG := [0.4, 0.9, 0.85, 0.85, 1.0, 1.15, 0.8, 1.0, 1.0, 1.0, 1.1, 1.1, 0.95, 1.05, 1.1]
const _SPEED_GUAN := [0.4, 0.7, 0.5, 0.5, 1.0, 1.15, 0.8, 1.0, 1.0, 1.0, 1.1, 1.1, 0.9, 1.05, 1.1]

var w := 60
var h := 60
var theme := "marsh"
var base_fill := T.GRASS

var grid := PackedInt32Array()
var astar := AStarGrid2D.new()
var astar_guan := AStarGrid2D.new()
var astar_water := AStarGrid2D.new()
# 静态陆路导航只记录烘焙时的天然地形，不随建筑占地改变。
# 官军动态路线失败时用它判断“地图本来有路，只是被玩家建筑封住”。
var astar_static := AStarGrid2D.new()
var astar_static_guan := AStarGrid2D.new()
var _base_solid := PackedByteArray()
var _block_count := PackedInt32Array()
var _navigation_revision := 0
var decor: Array = []   # [tex_key, Vector2i cell, float size]，由关卡设置
var sample_scenery: Node2D = null  # 第5关局部视觉样板；不参与格子、寻路或经济逻辑。
var height_field: RefCounted = null
var environment_style: String = ""
var natural_surface_enabled := false
# Retains ArrayMesh resources emitted by TerrainDrawBatch for the lifetime of
# the current CanvasItem draw command. CanvasItem stores the mesh RID, not a
# script-owned RefCounted reference, so a local-only batch can be freed before
# the renderer consumes it.
var _terrain_draw_cache: RefCounted = null
const TERRAIN_MESH_CACHE_LIMIT := 3
static var _recent_terrain_meshes: Array[Dictionary] = []

# 自然地表只改变最终着色，不改变逻辑格、碰撞、寻路权重或高度场。
# 贴图权重在格心之间连续插值，shader 将可见过渡收窄到 12—24 逻辑像素，
# 并以固定种子的低频位移打散笔直的 32px 格边。
const NATURAL_SURFACE_BLEND_MIN_PX := 12.0
const NATURAL_SURFACE_BLEND_MAX_PX := 24.0
const NATURAL_SURFACE_WARP_PX := 5.0
const NATURAL_SURFACE_SEED := 5088120
const SURFACE_GRASS := 0
const SURFACE_DRY := 1
const SURFACE_WET := 2
const SURFACE_HARD := 3
const SURFACE_FIELD := 4
const SURFACE_CLASS_COUNT := 5


func height_at(p: Vector2) -> float:
	return height_field.at(p) if height_field != null else 0.0


func ground_basis(p: Vector2) -> Transform2D:
	const Height := preload("res://scripts/liangshan_height.gd")
	if height_field == null or (height_field is Height and height_field.level_ground(p)):
		return Transform2D.IDENTITY
	# 地面阴影沿当前位置坡面倾斜；不改变人物自身的直立绘制。
	var dx := (height_at(p + Vector2(8, 0)) - height_at(p - Vector2(8, 0))) / 16.0
	var dy := (height_at(p + Vector2(0, 8)) - height_at(p - Vector2(0, 8))) / 16.0
	return Transform2D(Vector2(1.0 - dx, -dx), Vector2(-dy, 1.0 - dy), Vector2.ZERO)


func project(p: Vector2) -> Vector2:
	var flat := ISO * p
	if height_field == null:
		return flat
	var elevation: float = height_field.at(p)
	return flat - Vector2(0, elevation)


func unproject(screen: Vector2) -> Vector2:
	var flat := ISO_INV * screen
	if height_field == null:
		return flat
	# 沿(1,1)求唯一交点；高度场坡度受限，投影不折叠。
	var low := 0.0
	var high: float = height_field.MAX_HEIGHT
	for i in range(20):
		var mid := (low + high) * 0.5
		if mid < height_at(flat + Vector2.ONE * mid):
			low = mid
		else:
			high = mid
	return flat + Vector2.ONE * ((low + high) * 0.5)


func sync_render_position(node: Node2D) -> void:
	# 仅改RenderingServer绘制变换，Node2D.position仍是原来的寻路坐标。
	var elevation := height_at(node.position)
	var previous: float = node.get_meta("render_height", 0.0)
	if elevation == 0.0 and previous == 0.0:
		return
	var tr := node.transform
	tr.origin -= Vector2.ONE * elevation
	RenderingServer.canvas_item_set_transform(node.get_canvas_item(), tr)
	if elevation != previous:
		node.set_meta("render_height", elevation)


static func projected_delta(node: Node2D, delta: Vector2) -> Vector2:
	# 跨高低地的特效端点也走战场的同一投影；其他关卡等价于原ISO。
	var ancestor: Node = node.get_parent()
	while ancestor != null:
		if ancestor.has_method("to_screen"):
			return ancestor.to_screen(node.position + delta) - ancestor.to_screen(node.position)
		ancestor = ancestor.get_parent()
	return ISO.basis_xform(delta)


func enable_liangshan_sample() -> void:
	if sample_scenery != null or OS.get_environment("LIANGSHAN_VISUAL_BASELINE") == "1":
		return
	natural_surface_enabled = OS.get_environment("CAMPAIGN_NATURAL_TERRAIN") != "0"
	if OS.get_environment("LIANGSHAN_FLAT_SAMPLE") != "1":
		height_field = load("res://scripts/liangshan_height.gd").new()
		height_field.build(w, h, grid)
	sample_scenery = load("res://scripts/liangshan_scenery.gd").new()
	add_child(sample_scenery)
	sample_scenery.setup(self)
	queue_redraw()


func enable_campaign_environment(id: String) -> void:
	var config = load("res://scripts/campaign_environment.gd")
	if sample_scenery != null or not config.enabled(id): return
	config.decorate(self,id)
	# 黄泥冈与梁山样板验收后扩展到全部战役；环境变量保留单次旧材质回退。
	natural_surface_enabled = OS.get_environment("CAMPAIGN_NATURAL_TERRAIN") != "0"
	if OS.get_environment("CAMPAIGN_FLAT")!="1":
		height_field = load("res://scripts/campaign_height.gd").new()
		height_field.style = id
		height_field.build(w,h,grid)
	sample_scenery = load("res://scripts/campaign_scenery.gd").new()
	add_child(sample_scenery)
	sample_scenery.setup(self)
	queue_redraw()


func init_map(p_w: int, p_h: int, p_theme: String, p_base: int) -> void:
	w = p_w
	h = p_h
	theme = p_theme
	base_fill = p_base
	grid.resize(w * h)
	for i in range(grid.size()):
		grid[i] = base_fill


func idx(x: int, y: int) -> int:
	return y * w + x


func t_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= w or y >= h:
		return T.WATER
	return grid[idx(x, y)]


func set_cell_t(x: int, y: int, v: int) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	grid[idx(x, y)] = v


## ---------- 绘制原语（关卡布局用） ----------

func fill_ellipse(c: Vector2, rx: float, ry: float, val: int, only: Array = []) -> void:
	for y in range(int(c.y - ry), int(c.y + ry) + 1):
		for x in range(int(c.x - rx), int(c.x + rx) + 1):
			var dx := (x - c.x) / maxf(rx, 0.001)
			var dy := (y - c.y) / maxf(ry, 0.001)
			if dx * dx + dy * dy <= 1.0:
				if only.is_empty() or t_at(x, y) in only:
					set_cell_t(x, y, val)


func fill_rect(x0: int, y0: int, rw: int, rh: int, val: int, only: Array = []) -> void:
	for y in range(y0, y0 + rh):
		for x in range(x0, x0 + rw):
			if only.is_empty() or t_at(x, y) in only:
				set_cell_t(x, y, val)


func paint_path(pts: Array, brush: int, val: int) -> void:
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := int(a.distance_to(b) * 2.0) + 1
		for s in range(steps + 1):
			var p := a.lerp(b, float(s) / float(steps))
			for dy in range(-brush, brush + 1):
				for dx in range(-brush, brush + 1):
					set_cell_t(int(round(p.x)) + dx, int(round(p.y)) + dy, val)


## 在指定地形上按伪随机散布另一种地形（点缀）
func scatter(of_type: int, into: int, density: int, seed_mix: int = 0) -> void:
	for y in range(h):
		for x in range(w):
			if t_at(x, y) == of_type and (x * 13 + y * 7 + x * y + seed_mix) % 19 < density:
				set_cell_t(x, y, into)


## ---------- 寻路烘焙 ----------

func bake() -> void:
	var region := Rect2i(0, 0, w, h)
	var land_grids := [astar, astar_guan, astar_static, astar_static_guan]
	for nav in [astar, astar_guan, astar_water, astar_static, astar_static_guan]:
		nav.region = region
		nav.cell_size = Vector2(CELL, CELL)
		nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
	_base_solid.resize(w * h)
	_block_count.resize(w * h)
	_base_solid.fill(0)
	_block_count.fill(0)
	for y in range(h):
		var row_start := y * w
		var x := 0
		# Equal terrain stays in one row span, so each grid receives one bulk update.
		while x < w:
			var tile := int(grid[row_start + x])
			var end := x + 1
			while end < w and grid[row_start + end] == tile:
				end += 1
			var span := Rect2i(x, y, end - x, 1)
			var info: Dictionary = INFO[tile]
			var solid := bool(info["solid"])
			astar_water.fill_solid_region(span, tile != T.WATER)
			# Keep writing both open and blocked spans when rebaking unchanged dimensions.
			for nav in land_grids:
				nav.fill_solid_region(span, solid)
			if solid:
				for column in range(x, end):
					_base_solid[row_start + column] = 1
			else:
				var liang_weight := clampf(1.4 / maxf(float(info["sl"]), 0.2), 1.0, 4.0)
				var guan_weight := clampf(1.4 / maxf(float(info["sg"]), 0.2), 1.0, 4.0)
				astar.fill_weight_scale_region(span, liang_weight)
				astar_guan.fill_weight_scale_region(span, guan_weight)
				astar_static.fill_weight_scale_region(span, liang_weight)
				astar_static_guan.fill_weight_scale_region(span, guan_weight)
			x = end
	_navigation_revision += 1
	queue_redraw()


func world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x * 0.03125), 0, w - 1), clampi(floori(p.y * 0.03125), 0, h - 1))


func cell_to_world(c: Vector2i) -> Vector2:
	return Vector2(c.x * CELL + CELL * 0.5, c.y * CELL + CELL * 0.5)


func is_open_cell(c: Vector2i, profile: String = "land") -> bool:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return false
	return not (astar_water if profile == "water" else astar).is_point_solid(c)


func is_open_world(p: Vector2, profile: String = "land") -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < w * CELL and p.y < h * CELL and is_open_cell(world_to_cell(p), profile)


func nearest_open(c: Vector2i, profile: String = "land") -> Vector2i:
	return _nearest_nav_open(c, astar_water if profile == "water" else astar)


## 从 target 最近一圈的开放格中选择最靠近 origin 的格子。
func nearest_open_from(target: Vector2i, origin: Vector2i, profile: String = "land") -> Vector2i:
	return _nearest_nav_open(target, astar_water if profile == "water" else astar, Vector2(origin))


func _nearest_nav_open(target: Vector2i, nav: AStarGrid2D, origin := Vector2.INF) -> Vector2i:
	var c := Vector2i(clampi(target.x, 0, w - 1), clampi(target.y, 0, h - 1))
	if not nav.is_point_solid(c):
		return c
	for radius in range(1, maxi(w, h)):
		var left := c.x - radius
		var right := c.x + radius
		var top := c.y - radius
		var bottom := c.y + radius
		var best := Vector2i(-1, -1)
		var best_distance := INF
		# Preserve row-major tie breaking while visiting only in-bounds ring edges.
		for y in range(maxi(0, top), mini(h - 1, bottom) + 1):
			var horizontal := y == top or y == bottom
			var first_x := maxi(0, left) if horizontal else (left if left >= 0 else right)
			var stride := 1 if horizontal else 2 * radius
			for x in range(first_x, mini(w - 1, right) + 1, stride):
				var cell := Vector2i(x, y)
				if nav.is_point_solid(cell):
					continue
				if origin == Vector2.INF:
					return cell
				var distance := Vector2(cell).distance_squared_to(origin)
				if distance < best_distance:
					best_distance = distance
					best = cell
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


func find_path(from_w: Vector2, to_w: Vector2, faction := 0, profile: String = "land") -> PackedVector2Array:
	var out := PackedVector2Array()
	if not is_open_world(from_w, profile):
		return out
	var a := world_to_cell(from_w)
	var target_cell := world_to_cell(to_w)
	var b := nearest_open_from(target_cell, a, profile)
	if b.x < 0:
		return out
	if a == b:
		out.append(to_w if target_cell == b and is_open_world(to_w, profile) else cell_to_world(b))
		return out
	var nav := astar_water if profile == "water" else (astar if faction == 0 else astar_guan)
	var ids := nav.get_id_path(a, b)
	if ids.is_empty():
		return out   # 不可达就明确失败；单位状态机负责结束/重试，绝不伪造穿墙直线
	for i in range(1, ids.size()):
		out.append(cell_to_world(ids[i]))
	var smooth := _smooth_path(from_w, out, profile)
	if target_cell == b and is_open_world(to_w, profile) and not smooth.is_empty():
		var prev := from_w if smooth.size() == 1 else smooth[smooth.size() - 2]
		if _segment_open(prev, to_w, profile):
			smooth[smooth.size() - 1] = to_w
	return smooth


func navigation_revision() -> int:
	return _navigation_revision


## Ranged fallback only: reaching the target tile is unnecessary if a legal
## reachable endpoint is already in weapon range. Ordinary movement still
## rejects partial paths, and this never smooths through a wall or shoreline.
func find_firing_path(from_w: Vector2, target_w: Vector2, reach: float, faction := 0, profile := "land") -> PackedVector2Array:
	var out := PackedVector2Array()
	if reach<=0 or not is_open_world(from_w,profile): return out
	var a := world_to_cell(from_w)
	var b := nearest_open_from(world_to_cell(target_w),a,profile)
	if b.x<0: return out
	var nav := astar_water if profile=="water" else astar if faction==0 else astar_guan
	# b is deliberately open: partial queries against solid destinations can
	# cause exceptionally long searches in AStarGrid2D.
	var ids := nav.get_id_path(a,b,true)
	if ids.is_empty() or cell_to_world(ids[-1]).distance_to(target_w)>reach-4.0: return out
	for i in range(1,ids.size()): out.append(cell_to_world(ids[i]))
	return _smooth_path(from_w,out,profile)


func is_dynamic_blocked(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h \
		and _base_solid[idx(c.x, c.y)] == 0 and _block_count[idx(c.x, c.y)] > 0


func _static_open(c: Vector2i, faction := 0) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return false
	return not (astar_static if faction == 0 else astar_static_guan).is_point_solid(c)


func _nearest_static_open(c: Vector2i, faction := 0) -> Vector2i:
	return _nearest_nav_open(c, astar_static if faction == 0 else astar_static_guan)


func _nearest_static_open_from(target: Vector2i, origin: Vector2i, faction := 0) -> Vector2i:
	return _nearest_nav_open(target, astar_static if faction == 0 else astar_static_guan, Vector2(origin))


## 返回忽略动态建筑后的静态地形格路线。仅供堵路识别/异常恢复使用，
## 正常移动仍必须走 find_path，不能借此穿过建筑。
func find_static_cell_path(from_w: Vector2, to_w: Vector2, faction := 0, profile: String = "land") -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if profile != "land":
		return out
	var a := _nearest_static_open(world_to_cell(from_w), faction)
	var b := _nearest_static_open_from(world_to_cell(to_w), a, faction)
	if a.x < 0 or b.x < 0:
		return out
	var nav := astar_static if faction == 0 else astar_static_guan
	var ids := nav.get_id_path(a, b)
	for id in ids:
		out.append(Vector2i(id))
	return out


## AStar 保证可达；这里把相邻同向/可直达路点合并，减少单位沿网格折线左右摆。
func _smooth_path(from_w: Vector2, raw: PackedVector2Array, profile: String = "land") -> PackedVector2Array:
	if raw.size() <= 2:
		return raw
	var out := PackedVector2Array()
	var anchor := from_w
	var i := 0
	while i < raw.size():
		var best := i
		# 直连窗口封顶 +14 格：全量回看是 O(n²) 段采样，长路/迷宫地形批量重寻路时会掉帧；14 格已够拉直大多数折线
		for j in range(mini(raw.size() - 1, i + 14), i - 1, -1):
			if _segment_open(anchor, raw[j], profile):
				best = j
				break
		out.append(raw[best])
		anchor = raw[best]
		i = best + 1
	return out


## 线段可直达判定：Amanatides-Woo 网格遍历——走线段真正扫过的每一格，斜穿格角时两侧邻格都查。
## 之前按 0.45 格步长采样会漏掉贴角的实心格 → 平滑出「穿墙线」，单位每帧移动(2~3px)又过不去，
## 表现为撞上建筑原地来回抖动（用户反馈）。精确遍历后平滑绝不产出被封线段。
func _segment_open(a: Vector2, b: Vector2, profile: String = "land") -> bool:
	# Separation and movement often query sub-cell segments. Validate the bounds
	# once, then reuse endpoint cells instead of converting each endpoint twice.
	var max_x := float(w * CELL)
	var max_y := float(h * CELL)
	if not (a.x >= 0.0 and a.y >= 0.0 and a.x < max_x and a.y < max_y \
			and b.x >= 0.0 and b.y >= 0.0 and b.x < max_x and b.y < max_y):
		return false
	# Bounds above imply finite non-negative coordinates: truncation equals floor,
	# and endpoint cells need neither clamping nor another bounds check.
	var c := Vector2i(int(a.x * 0.03125), int(a.y * 0.03125))
	var cb := Vector2i(int(b.x * 0.03125), int(b.y * 0.03125))
	var nav := astar_water if profile == "water" else astar
	if nav.is_point_solid(c):
		return false
	if c == cb:
		return true
	if nav.is_point_solid(cb):
		return false
	var dx := b.x - a.x
	var dy := b.y - a.y
	var sx := 1 if dx > 0.0 else -1
	var sy := 1 if dy > 0.0 else -1
	var tmx := INF
	var tdx := INF
	if absf(dx) > 0.0001:
		tmx = (float((c.x + (1 if sx > 0 else 0)) * CELL) - a.x) / dx
		tdx = float(CELL) / absf(dx)
	var tmy := INF
	var tdy := INF
	if absf(dy) > 0.0001:
		tmy = (float((c.y + (1 if sy > 0 else 0)) * CELL) - a.y) / dy
		tdy = float(CELL) / absf(dy)
	var guard := 0
	while (c.x != cb.x or c.y != cb.y) and guard < 512:
		guard += 1
		if absf(tmx - tmy) < 0.0001:   # 恰好穿过格角：斜向两侧任一实心即视为堵（防贴角穿缝）
			var nx := c.x + sx
			var ny := c.y + sy
			if nx < 0 or nx >= w or ny < 0 or ny >= h or nav.is_point_solid(Vector2i(nx, c.y)) or nav.is_point_solid(Vector2i(c.x, ny)):
				return false
			c.x = nx
			c.y = ny
			tmx += tdx
			tmy += tdy
		elif tmx < tmy:
			c.x += sx
			tmx += tdx
		else:
			c.y += sy
			tmy += tdy
		if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h or nav.is_point_solid(c):
			return false
	return true


## 建造占地：把 (2*half+1)² 范围内格子在寻路网格里设/清 solid（建筑挡路）
func block_footprint(c: Vector2i, half: int, solid: bool) -> void:
	var changed := false
	for dy in range(-half, half + 1):
		for dx in range(-half, half + 1):
			var n := c + Vector2i(dx, dy)
			if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h:
				var i := idx(n.x, n.y)
				var before := _block_count[i]
				_block_count[i] = maxi(0, before + (1 if solid else -1))
				changed = changed or before != _block_count[i]
				var blocked := _base_solid[i] == 1 or _block_count[i] > 0
				astar.set_point_solid(n, blocked)
				astar_guan.set_point_solid(n, blocked)
				astar_water.set_point_solid(n, t_at(n.x, n.y) != T.WATER or _block_count[i] > 0)
	if changed:
		_navigation_revision += 1


## 该范围能否建造：全部在界内且当前可通行（非水/崖/已占建筑）
func area_buildable(c: Vector2i, half: int) -> bool:
	for dy in range(-half, half + 1):
		for dx in range(-half, half + 1):
			var n := c + Vector2i(dx, dy)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				return false
			if not is_open_cell(n):
				return false
	return true


func t_world(p: Vector2) -> int:
	var c := world_to_cell(p)
	return t_at(c.x, c.y)


## 地形移速倍率（按阵营）
func speed_mult_at(p: Vector2, faction: int, profile: String = "land") -> float:
	if profile == "water":
		return 1.0 if is_open_world(p, profile) else 0.0
	var cx := clampi(floori(p.x * 0.03125), 0, w - 1)
	var cy := clampi(floori(p.y * 0.03125), 0, h - 1)
	var cell_idx := cy * w + cx
	var t: int = T.WATER if (cx < 0 or cy < 0 or cx >= w or cy >= h or cell_idx >= grid.size()) else grid[cell_idx]
	return _SPEED_LIANG[t] if faction == Unit.FACTION_LIANG else _SPEED_GUAN[t]


## ---------- 渲染 ----------

const TILE_SPAN := 8
const TerrainDrawBatch := preload("res://scripts/terrain_draw_batch.gd")


## Stop forced movement at the first wall or shoreline, rather than snapping across it.
func limit_displacement(origin: Vector2, desired: Vector2, profile: String = "land") -> Vector2:
	if _segment_open(origin, desired, profile): return desired
	var steps := maxi(1, int(ceil(origin.distance_to(desired) / 8.0)))
	var legal := origin
	for i in range(1, steps + 1):
		var point := origin.lerp(desired, float(i) / steps)
		if not _segment_open(legal, point, profile): break
		legal = point
	return legal

func _blend_color(t: int) -> Color:
	var info: Dictionary = INFO[t]
	return Art.terrain_avg_color(info["tex"], Color(info["color"]))


func natural_surface_class_at(x: int, y: int) -> int:
	return _natural_surface_class(x, y, t_at(x, y), natural_hard_edge_cell(x, y))


func _natural_surface_class(x: int, y: int, terrain: int, hard_edge: bool) -> int:
	# 城墙、庄墙、台阶和码头属于人工结构；先锁定硬质地面，再处理普通地貌。
	if hard_edge:
		return SURFACE_HARD
	# 建筑占地只负责阻挡；视觉地基继承周围地面，避免每座屋舍留下 3x3 方框。
	if terrain == T.HALL:
		terrain = _nearest_non_hall_terrain(x, y)
	# 城镇主路用泥土类材质从广场/街坊中读出来；城市本身仍保持平地。
	if terrain == T.ROAD and environment_style in ["level2", "level7", "level8"]:
		return SURFACE_DRY
	match terrain:
		T.DRYHILL:
			return SURFACE_DRY
		T.WATER, T.SHORE, T.MARSH, T.REEDS:
			return SURFACE_WET
		T.ROAD, T.PLAZA, T.TOWN, T.DOCK:
			return SURFACE_HARD
		T.FIELD:
			return SURFACE_FIELD
	return SURFACE_GRASS


func _nearest_non_hall_terrain(x: int, y: int) -> int:
	for radius in range(1, 5):
		var counts := {}
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var terrain := t_at(x + dx, y + dy)
				if terrain == T.HALL or terrain == T.WATER:
					continue
				counts[terrain] = int(counts.get(terrain, 0)) + 1
		if not counts.is_empty():
			var best := T.GRASS
			var best_count := -1
			for terrain in counts:
				var count: int = counts[terrain]
				if count > best_count or (count == best_count and int(terrain) < best):
					best = int(terrain)
					best_count = count
			return best
	return T.GRASS


func natural_hard_edge_cell(x: int, y: int) -> bool:
	# 只保护人工结构的几何边：码头、桥面、台阶和明确登记的庄墙/城墙基线。
	# 山路、林缘、院地、普通岸坡不得进入白名单，否则会恢复方格轮廓。
	return t_at(x, y) == T.DOCK or _is_authored_wall_base(x, y) or _is_authored_step_base(x, y)


func natural_surface_maps() -> Dictionary:
	var weights := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var land := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var class_counts := [0, 0, 0, 0, 0]
	var protected_cells := 0
	# A one-cell border preserves the original authored-edge checks outside the map.
	var stride := w + 2
	var hard_edges := PackedByteArray()
	hard_edges.resize(stride * (h + 2))
	for y in range(-1, h + 1):
		var row := (y + 1) * stride + 1
		for x in range(-1, w + 1):
			hard_edges[row + x] = int(natural_hard_edge_cell(x, y))
	for y in range(h):
		var row := (y + 1) * stride + 1
		for x in range(w):
			var terrain := t_at(x, y)
			var cell := row + x
			var hard_edge := hard_edges[cell] != 0
			var surface_class := _natural_surface_class(x, y, terrain, hard_edge)
			class_counts[surface_class] += 1
			var packed := Color(0, 0, 0, 0)
			match surface_class:
				SURFACE_GRASS: packed.r = 1.0
				SURFACE_DRY: packed.g = 1.0
				SURFACE_WET: packed.b = 1.0
				SURFACE_HARD: packed.a = 1.0
				# FIELD 是第五类：RGBA 全零，shader 用 1-sum(RGBA) 还原。
			weights.set_pixel(x, y, packed)
			# 显式关闭自然地表时沿用旧岸线保护（ROAD/DOCK），便于同局回退比较；
			# 启用后只保留人工结构白名单，普通道路和地貌边缘继续自然过渡。
			var protected := terrain == T.ROAD or terrain == T.DOCK
			if natural_surface_enabled:
				protected = hard_edge or hard_edges[cell - 1] != 0 or hard_edges[cell + 1] != 0 \
					or hard_edges[cell - stride] != 0 or hard_edges[cell + stride] != 0
			if protected:
				protected_cells += 1
			land.set_pixel(x, y, Color(0.0 if terrain == T.WATER else 1.0,
				1.0 if protected else 0.0, 0.0, 1.0))
	var weight_hash := weights.get_data().hex_encode().sha256_text()
	var land_hash := land.get_data().hex_encode().sha256_text()
	return {"weights": weights, "land": land, "class_counts": class_counts,
		"protected_cells": protected_cells, "weight_sha256": weight_hash,
		"land_sha256": land_hash, "blend_min_px": NATURAL_SURFACE_BLEND_MIN_PX,
		"blend_max_px": NATURAL_SURFACE_BLEND_MAX_PX, "warp_px": NATURAL_SURFACE_WARP_PX,
		"seed": NATURAL_SURFACE_SEED}


func _near_lower_water(x: int, y: int) -> bool:
	return t_at(x - 1, y) == T.WATER or t_at(x + 1, y) == T.WATER \
		or t_at(x, y - 1) == T.WATER or t_at(x, y + 1) == T.WATER


func _terrain_atlas_identity(texture: Texture2D) -> Array:
	var atlas := texture as AtlasTexture
	if atlas == null or atlas.atlas == null:
		return []
	return [atlas.atlas.get_rid(), atlas.atlas.get_size(), atlas.region]


func _reuse_prepared_terrain_meshes() -> RefCounted:
	for entry in _recent_terrain_meshes:
		if entry.size != Vector2i(w, h) or entry.style != environment_style or entry.tiles != grid:
			continue
		var matches := true
		for key in entry.atlases:
			if _terrain_atlas_identity(Art.terrain_texture(key)) != entry.atlases[key]:
				matches = false
				break
		if matches:
			return entry.batch
	return null


func _remember_prepared_terrain_meshes(batch: RefCounted, textures: Dictionary[String, Texture2D]) -> void:
	var atlases := {}
	for key in textures:
		var identity := _terrain_atlas_identity(textures[key])
		if identity.is_empty():
			return
		atlases[key] = identity
	if atlases.is_empty():
		return
	# Keep the tile snapshot separate from maps that can be edited after drawing.
	_recent_terrain_meshes.push_front({
		"size": Vector2i(w, h), "style": environment_style, "tiles": grid.duplicate(),
		"atlases": atlases, "batch": batch,
	})
	if _recent_terrain_meshes.size() > TERRAIN_MESH_CACHE_LIMIT:
		_recent_terrain_meshes.pop_back()


func _draw() -> void:
	# 战役原来每格交替提交贴图与纯色色罩，导致数千次材质/纹理批次切换。
	# 对照采样可设CAMPAIGN_TERRAIN_BATCH=0；自由模式始终保留原提交顺序。
	var batch_enabled := sample_scenery != null and OS.get_environment("CAMPAIGN_TERRAIN_BATCH") != "0"
	var can_reuse := batch_enabled and natural_surface_enabled and OS.get_name() == "Windows" \
		and OS.get_environment("CAMPAIGN_TERRAIN_MESH_BATCH") != "0"
	if can_reuse:
		var prepared := _reuse_prepared_terrain_meshes()
		if prepared != null:
			_terrain_draw_cache = prepared
			prepared.draw_prepared_meshes(self)
			return
	var terrain_batch: RefCounted = TerrainDrawBatch.new() if batch_enabled else null
	# The texture and its atlas cells stay constant for one map draw.
	var textures: Dictionary[String, Texture2D] = {}
	var source_cells: Dictionary[String, Array] = {}
	for y in range(h):
		var source_row := (y % TILE_SPAN) * TILE_SPAN
		for x in range(w):
			var t := t_at(x, y)
			var info: Dictionary = INFO[t]
			var rect := Rect2(x * CELL, y * CELL, CELL, CELL)
			var key: String = info["tex"]
			var ground_tint := Color.WHITE
			if sample_scenery != null and t == T.DRYHILL:
				# v6院地复用土路纹理，不能把DRYHILL图中的土坡画进平整院落。
				key = "road"
				ground_tint = Color(0.80,0.79,0.71)
			if sample_scenery != null and t == T.FOREST:
				# 树冠由独立的直立树木绘制，这里只保留林下地面。
				key = "grass2"
				ground_tint = Color(0.68, 0.76, 0.63)
			var hv := (x * 31 + y * 17 + x * y) % 15
			if (t == T.GRASS or t == T.HALL) and hv % 3 == 0:
				key = "grass2"
			elif t == T.MARSH:
				key = "marsh" if (hv == 0 and not _near_lower_water(x, y)) else "shore"
			if sample_scenery != null and t in [T.CLIFF, T.DOCK]:
				# 样板台地/码头由场景层画连续立面和木板，不重复铺整张物件图。
				key = "grass2" if t == T.CLIFF else "road"
				if t == T.CLIFF and (x<10 or y<27):
					key = "shore"
					ground_tint = Color(0.72,0.72,0.65)
			if not environment_style.is_empty():
				# 野林、村庄、城市各用自己的地面，梁山v7保持原配置。
				if t in [T.GRASS,T.PLAIN]: key = "grass2"
				if t == T.HALL: key = "plaza"; ground_tint = Color(0.83,0.82,0.76)
				if t == T.TOWN: ground_tint = Color(0.77,0.77,0.68)
				if t in [T.MARSH,T.REEDS]: key = "shore"; ground_tint = Color(0.73,0.78,0.65)
				if t == T.CLIFF:
					key = "grass2" if environment_style in ["level1","level6"] else "plain"
					ground_tint = Color(0.67,0.72,0.59)
				if t == T.REEDS and environment_style in ["level1","level6"]:
					key = "grass2"; ground_tint = Color(0.66,0.72,0.58)
				if t == T.DRYHILL:
					key = "plain"; ground_tint = Color(0.89,0.81,0.62) if environment_style=="level1" else Color(0.81,0.80,0.67)
				if t == T.CLIFF and _is_authored_wall_base(x,y):
					# 庄墙/城墙的CLIFF只承担不可通行标记；基底画夯土，墙由Stockade承担。
					key = "road"; ground_tint = Color(0.72,0.67,0.54)
			if not textures.has(key):
				textures[key] = Art.terrain_texture(key)
			var tex := textures[key]
			if tex != null:
				var at := tex as AtlasTexture
				# 地基(T.HALL)虽 solid，渲染上当草地无缝铺，避免营前出现一块突兀方块
				if at != null and (not bool(info["solid"]) or t == T.HALL or sample_scenery != null):
					if not source_cells.has(key):
						var cells: Array[Rect2] = []
						var sub := at.region.size / float(TILE_SPAN)
						for row in range(TILE_SPAN):
							for column in range(TILE_SPAN):
								cells.append(Rect2(at.region.position + Vector2(column, row) * sub, sub))
						source_cells[key] = cells
					var src: Rect2 = source_cells[key][source_row + x % TILE_SPAN]
					if terrain_batch != null:
						terrain_batch.add_region(at.atlas,rect,src,ground_tint)
					else:
						draw_texture_rect_region(at.atlas, rect, src, ground_tint)
				else:
					var rot := 0 if (t == T.ROAD or info["solid"]) else (x * 7 + y * 13 + x * y) % 4
					if rot == 0:
						draw_texture_rect(tex, rect, false)
					else:
						draw_set_transform(rect.position + Vector2(CELL * 0.5, CELL * 0.5), rot * PI * 0.5, Vector2.ONE)
						draw_texture_rect(tex, Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL), false)
						draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				var c: Color = Color(info["color"])
				if (x + y) % 2 == 0:
					c = c.darkened(0.04)
				c = c.lightened(float((x * 7 + y * 13) % 5) * 0.012)
				draw_rect(rect, c)
				if t == T.REEDS:
					var rc := Color("a8b86a")
					for k in range(3):
						var ox := float((x * 31 + y * 17 + k * 11) % 22) + 5.0
						var oy := float((x * 19 + y * 23 + k * 7) % 18) + 8.0
						draw_line(rect.position + Vector2(ox, oy + 6), rect.position + Vector2(ox, oy - 4), rc, 1.5)

			if sample_scenery != null and not natural_surface_enabled:
				# 压低地面细纹的对比度，留出人物和建筑轮廓。
				var tint := Color.TRANSPARENT
				if not environment_style.is_empty() and t in [T.TOWN,T.HALL,T.FIELD]:
					tint = Color(0.36,0.35,0.26,0.34)
				elif t in [T.GRASS, T.FOREST, T.HALL, T.CLIFF] or (environment_style!="" and t==T.PLAIN):
					tint = Color(0.25, 0.30, 0.15, 0.43)
				elif t in [T.MARSH, T.REEDS]:
					tint = Color(0.25, 0.29, 0.19, 0.30)
				elif t in [T.ROAD, T.PLAZA]:
					tint = Color(0.39, 0.34, 0.24, 0.25)
				if tint.a > 0.0:
					if terrain_batch != null: terrain_batch.add_tint(rect,tint)
					else: draw_rect(rect,tint)

	if terrain_batch != null:
		terrain_batch.flush(self)
		_terrain_draw_cache = terrain_batch
		if can_reuse:
			_remember_prepared_terrain_meshes(terrain_batch, textures)
	else:
		_terrain_draw_cache = null
	if not natural_surface_enabled:
		_draw_blends()

	if sample_scenery != null:
		return  # 样板装饰使用独立节点，与人物共享屏幕深度排序。
	for d in decor:
		var dtex: Texture2D = Art.terrain_texture(d[0])
		if dtex != null:
			var c := cell_to_world(d[1])
			var s: float = d[2]
			var tr := ISO_INV
			tr.origin = c
			draw_set_transform_matrix(tr)
			draw_texture_rect(dtex, Rect2(-s * 0.5, -s * 0.8, s, s), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _is_authored_wall_base(x: int, y: int) -> bool:
	if environment_style == "level3":
		return (x in [19,20] and y>=14 and y<43) or (x>=18 and x<54 and y in [8,9,46,47])
	if environment_style == "level8":
		var outer := (x in [7,52] and y>=4 and y<=39) or (y in [4,39] and x>=7 and x<=52)
		var jail := (x in [15,21] and y>=13 and y<=20) or (y in [13,20] and x>=15 and x<=21)
		return outer or jail
	return false


func _is_authored_step_base(x: int, y: int) -> bool:
	# 江州州衙正门的三层台阶；只锁台基层，不把相连街道重新方格化。
	return environment_style == "level2" and x>=27 and x<=33 and y>=7 and y<=9


const BLEND_W := 11.0
const BLEND_A := 0.5


func _draw_blends() -> void:
	for y in range(h):
		for x in range(w):
			var t := t_at(x, y)
			var rank: int = INFO[t]["rank"]
			var x0 := float(x * CELL)
			var y0 := float(y * CELL)
			for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
				var nt := t_at(x + d[0], y + d[1])
				if nt == t or INFO[nt]["rank"] <= rank:
					continue
				var c := _blend_color(nt)
				var ca := Color(c.r, c.g, c.b, BLEND_A)
				var c0 := Color(c.r, c.g, c.b, 0.0)
				var pts: PackedVector2Array
				if d[0] == -1:
					pts = PackedVector2Array([Vector2(x0, y0), Vector2(x0, y0 + CELL), Vector2(x0 + BLEND_W, y0 + CELL), Vector2(x0 + BLEND_W, y0)])
				elif d[0] == 1:
					pts = PackedVector2Array([Vector2(x0 + CELL, y0), Vector2(x0 + CELL, y0 + CELL), Vector2(x0 + CELL - BLEND_W, y0 + CELL), Vector2(x0 + CELL - BLEND_W, y0)])
				elif d[1] == -1:
					pts = PackedVector2Array([Vector2(x0, y0), Vector2(x0 + CELL, y0), Vector2(x0 + CELL, y0 + BLEND_W), Vector2(x0, y0 + BLEND_W)])
				else:
					pts = PackedVector2Array([Vector2(x0, y0 + CELL), Vector2(x0 + CELL, y0 + CELL), Vector2(x0 + CELL, y0 + CELL - BLEND_W), Vector2(x0, y0 + CELL - BLEND_W)])
				draw_polygon(pts, PackedColorArray([ca, ca, c0, c0]))
