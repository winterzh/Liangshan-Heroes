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
const DefenseRoads=preload("res://chronicle/defense/roads.gd")
var roads:DefenseRoads
const Clearance=preload("res://chronicle/defense/clearance.gd")
var clearance:Clearance
# 公共地图的寨门始终占满地基，只有驻守战我方陆上英雄使用独立的动态通行层。
# 它由首次登记关隘时创建，在读档重烘焙时重建，不写入存档也不改动公共寻路。
var stockade_sites: Dictionary[Vector2i, String] = {}
var hero_route: GameMap
var _passages: Dictionary[int, Rect2i] = {}
# Same lifetime as the solid site. Never serialised. Restoring a game
# registers each real building again, including its own persistent id.
var gate_occupants: Dictionary[String, Node] = {}
var decor: Array = []   # [tex_key, Vector2i cell, float size]，由关卡设置

var sample_scenery:=StoryState.new()
var height_field:RefCounted
var environment_style:=""
class StoryState:
	extends RefCounted
	var story:Dictionary={}
	signal changed(key:String,value:String)
	func set_story_object_state(key:String,value:String)->void:
		story[key]=value
		changed.emit(key,value)
	func get_story_object_state(key:String)->String:
		return story.get(key,"")
func height_at(p: Vector2) -> float:
	return height_field.at(p) if height_field != null else 0.0


func ground_basis(p: Vector2) -> Transform2D:
	const Height := preload("res://chronicle/core/liangshan_height.gd")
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


func sync_render_position(node:Node2D) -> void:
	# Canvas transforms are unused. The 3D proxy reads the XZ position each frame.
	node.set_meta("render_height",height_at(node.position))
static func projected_delta(node: Node2D, delta: Vector2) -> Vector2:
	# 跨高低地的特效端点也走战场的同一投影；其他关卡等价于原ISO。
	var ancestor: Node = node.get_parent()
	while ancestor != null:
		if ancestor.has_method("to_screen"):
			return ancestor.to_screen(node.position + delta) - ancestor.to_screen(node.position)
		ancestor = ancestor.get_parent()
	return ISO.basis_xform(delta)


func enable_liangshan_sample()->void:
	height_field=preload("res://chronicle/core/liangshan_height.gd").new()
	height_field.build(w,h,grid)

func enable_campaign_environment(id:String)->void:
	var config=preload("res://chronicle/core/campaign_environment.gd")
	if not config.enabled(id):
		return
	environment_style=id
	config.decorate(self,id)
	height_field=preload("res://chronicle/core/campaign_height.gd").new()
	height_field.style=id
	height_field.build(w,h,grid)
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
	if brush < 0:
		return
	# 每步圆整后最多横、纵各挪一格。第一笔涂满，之后只写新露出的边。
	# 限定在同一条同色路径内复用，后续指令依然按原先次序覆盖。
	var previous := Vector2i.ZERO
	var first := true
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := int(a.distance_to(b) * 2.0) + 1
		for s in range(steps + 1):
			var p := a.lerp(b, float(s) / float(steps))
			var cell := Vector2i(roundi(p.x), roundi(p.y))
			if not first and cell == previous:
				continue
			var shift := cell - previous
			previous = cell
			if brush == 0:
				set_cell_t(cell.x, cell.y, val)
			elif first or absi(shift.x) > 1 or absi(shift.y) > 1:
				for y in range(maxi(0, cell.y - brush), mini(h, cell.y + brush + 1)):
					for x in range(maxi(0, cell.x - brush), mini(w, cell.x + brush + 1)):
						grid[y * w + x] = val
			else:
				var edge := cell + shift * brush
				if shift.x != 0 and edge.x >= 0 and edge.x < w:
					for y in range(maxi(0, cell.y - brush), mini(h, cell.y + brush + 1)):
						grid[y * w + edge.x] = val
				if shift.y != 0 and edge.y >= 0 and edge.y < h:
					for x in range(maxi(0, cell.x - brush), mini(w, cell.x + brush + 1)):
						grid[edge.y * w + x] = val
			first = false


## 在指定地形上按伪随机散布另一种地形（点缀）
func scatter(of_type: int, into: int, density: int, seed_mix: int = 0) -> void:
	for y in range(h):
		for x in range(w):
			if t_at(x, y) == of_type and (x * 13 + y * 7 + x * y + seed_mix) % 19 < density:
				set_cell_t(x, y, into)


## ---------- 寻路烘焙 ----------

func bake() -> void:
	if hero_route:
		hero_route.free()
		hero_route = null
	_passages.clear()
	gate_occupants.clear()
	roads=DefenseRoads.new() if has_meta("liangshan_rts_court") else null
	clearance=Clearance.new(w) if roads or has_meta("exercise_shore") else null
	var region := Rect2i(0, 0, w, h)
	var land_grids := [astar, astar_guan, astar_static, astar_static_guan]
	for nav in [astar, astar_guan, astar_water, astar_static, astar_static_guan]:
		nav.region = region
		nav.cell_size = Vector2(CELL, CELL)
		# 让原生点路径直接给出 cell_to_world 的格心。寻路、权重与对角规则仍用原格网。
		nav.offset = Vector2(CELL * 0.5, CELL * 0.5)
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


## 起点和直达判定需要“原点在界内且可走”。只检查一次并保留已判定的格子；
## 不把越界点直接夹入地图。加权寻路的终点仍允许寻找最近可达格。
func _open_endpoint(p: Vector2, nav: AStarGrid2D) -> Vector2i:
	if p.x >= 0.0 and p.y >= 0.0 and p.x < w * CELL and p.y < h * CELL:
		var cell := Vector2i(p * 0.03125)
		if not nav.is_point_solid(cell): return cell
	return Vector2i(-1, -1)


## 编队改向及开阔地集合。只允许平坦、同种地表直达，不跨慢地、障碍、岸线或封角。
## 重试、绕行和地表变化仍走原有的加权寻路。
func find_march_path(from_w: Vector2, to_w: Vector2, faction: int, profile: String) -> PackedVector2Array:
	var nav := astar_water if profile == "water" else astar
	var cell := _open_endpoint(from_w, nav)
	if cell.x < 0: return PackedVector2Array()
	var end := _open_endpoint(to_w, nav)
	if end.x >= 0 and clearance and profile == "land":
		var fitted := clearance.fit(to_w)
		if fitted != to_w: end = _open_endpoint(fitted, nav)
		to_w = fitted
	if end.x >= 0:
		var tile := grid[cell.y * w + cell.x]
		var speed: float = _SPEED_LIANG[tile] if faction == 0 else _SPEED_GUAN[tile]
		if (profile == "water" or speed >= 1.0) and grid[end.y * w + end.x] == tile \
				and _trace_open_cells(from_w, to_w, cell, end, nav, tile) \
				and (not clearance or profile != "land" or clearance.clear(from_w, to_w)):
			return PackedVector2Array([to_w])
	return _path_from_open(from_w, to_w, cell, faction, profile)


func find_path(from_w: Vector2, to_w: Vector2, faction := 0, profile: String = "land") -> PackedVector2Array:
	var cell := _open_endpoint(from_w, astar_water if profile == "water" else astar)
	if cell.x < 0: return PackedVector2Array()
	return _path_from_open(from_w, to_w, cell, faction, profile)


func _path_from_open(from_w: Vector2, to_w: Vector2, a: Vector2i, faction: int, profile: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var target_cell := world_to_cell(to_w)
	var b := target_cell
	if not is_open_cell(target_cell, profile):
		b = nearest_open_from(target_cell, a, profile)
	elif clearance and profile == "land":
		to_w = clearance.fit(to_w)
	if roads and profile=="land" and b.x>=0:b=roads.approach(self,a,target_cell,b)
	if b.x < 0:
		return out
	if a == b:
		out.append(to_w if target_cell == b and is_open_world(to_w, profile) else cell_to_world(b))
		return out
	var nav := astar_water if profile == "water" else (astar if faction == 0 else astar_guan)
	var points := nav.get_point_path(a, b)
	if points.is_empty():
		return out   # 不可达就明确失败；单位状态机负责结束/重试，绝不伪造穿墙直线
	var smooth := _smooth_path(from_w, points.slice(1), profile)
	# 格心已经是目标时，末点重写不会产生新路径，无需重复遍历末段。
	if not smooth.is_empty() and smooth[-1] != to_w and target_cell == b and is_open_world(to_w, profile):
		var prev := from_w if smooth.size() == 1 else smooth[smooth.size() - 2]
		if body_open(prev, to_w, profile,16.):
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
			if body_open(anchor, raw[j], profile,16.):
				best = j
				break
		out.append(raw[best])
		anchor = raw[best]
		i = best + 1
	return out


## 线段可直达判定：Amanatides-Woo 网格遍历——走线段真正扫过的每一格，斜穿格角时两侧邻格都查。
## 之前按 0.45 格步长采样会漏掉贴角的实心格 → 平滑出「穿墙线」，单位每帧移动(2~3px)又过不去，
## 表现为撞上建筑原地来回抖动（用户反馈）。精确遍历后平滑绝不产出被封线段。
func body_open(a:Vector2,b:Vector2,profile:String,radius:float)->bool:
	if not _segment_open(a,b,profile):return false
	return not clearance or profile!="land" or radius<=0. or clearance.clear(a,b,radius)

# 短距离拳脚。中心连线被实墙截断时禁止命中。若只有肩膀擦到方柱，
# 允许从一处外角错步。两段都须容得下整个人，不能绕墙追击。
# 返回逻辑坐标中的折点。可直行时为起点，不可达时为 INF。
func strike_pivot(a: Vector2, b: Vector2, radius: float) -> Vector2:
	if not _segment_open(a,b,"land"):return Vector2.INF
	if not clearance or clearance.clear(a,b,radius):return a
	var best := a.distance_to(b)+CELL*.49
	var pivot := Vector2.INF
	for plot: Rect2 in clearance.plots.values():
		var margin := plot.grow(minf(radius,16.)+3.)
		if not margin.has_point(a) and not margin.has_point(b) and not margin.intersects(Rect2(a.min(b),(b-a).abs()).grow(.01)):continue
		for x: float in [margin.position.x,margin.end.x]:
			for y: float in [margin.position.y,margin.end.y]:
				var p := Vector2(x,y)
				var length := a.distance_to(p)+p.distance_to(b)
				if length>=best or not body_open(a,p,"land",radius) or not body_open(p,b,"land",radius):continue
				best=length
				pivot=p
	return pivot


func strike_open(a: Vector2, b: Vector2, radius: float) -> bool:
	# 贴身时无需踏到对方脚下。一米一以内只检查攻击连线，迈步时再算全身宽度。
	return _segment_open(a,b,"land") and strike_pivot(a,b.move_toward(a,17.6),radius).is_finite()


func separate_body(a:Vector2,b:Vector2,profile:String,radius:float)->Vector2:
	if clearance and profile=="land":
		b=clearance.fit(b,radius)
	return b if body_open(a,b,profile,radius) else a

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
	return _trace_open_cells(a, b, c, cb, nav)


## 起终点已在同一张导航网内且可走。只有编队直达校验要求沿途地表一致。
func _trace_open_cells(a: Vector2, b: Vector2, c: Vector2i, cb: Vector2i, nav: AStarGrid2D, same_tile := -1) -> bool:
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
		if same_tile >= 0 and grid[c.y * w + c.x] != same_tile:
			return false
	# A ray that exhausts the guard before reaching its endpoint is not a verified shortcut.
	return c == cb


## 驻守战英雄沿用普通陆军的所有寻路与碰撞代码。仅把可通行的格子、
## 净空索引和连通区分开，保留原本的地形花费、对角规则与高度采样。
func _make_hero_route() -> void:
	hero_route = GameMap.new()
	hero_route.name = "HeroRoute"
	hero_route.visible = false
	add_child(hero_route, false, Node.INTERNAL_MODE_BACK)
	hero_route.w = w
	hero_route.h = h
	hero_route.grid = grid
	hero_route.theme = theme
	hero_route.height_field = height_field
	hero_route._base_solid = _base_solid
	hero_route._block_count = _block_count.duplicate()
	hero_route._navigation_revision = _navigation_revision
	hero_route.astar_static = astar_static
	hero_route.astar_static_guan = astar_static_guan
	hero_route.astar_water = astar_water
	hero_route.astar_guan = astar_guan
	hero_route.roads = DefenseRoads.new()
	hero_route.clearance = Clearance.new(w)
	for id: int in clearance.plots:
		var rect: Rect2 = clearance.plots[id]
		hero_route.clearance.register_cells(id, Rect2i(Vector2i(rect.position / CELL), Vector2i(rect.size / CELL)))
	var nav := hero_route.astar
	nav.region = astar.region
	nav.cell_size = astar.cell_size
	nav.offset = astar.offset
	nav.diagonal_mode = astar.diagonal_mode
	nav.update()
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			nav.set_point_solid(c, astar.is_point_solid(c))
			nav.set_point_weight_scale(c, astar.get_point_weight_scale(c))


func _sync_hero_cell(cell: Vector2i, i: int) -> void:
	var count := _block_count[i]
	if count > 0:
		for id: int in _passages:
			if _passages[id].has_point(cell):
				count -= 1
				break
	hero_route._block_count[i] = count
	hero_route.astar.set_point_solid(cell, count > 0 or _base_solid[i] != 0)


func _sync_passage(cells: Rect2i) -> void:
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			_sync_hero_cell(Vector2i(x, y), idx(x, y))
	hero_route.roads.revision = -1


## 地图可由工具在自动加载之前读取，保留对战斗实体的单向依赖，避免静态引用 SagaUnit。
## 由建造与读档复用。实体编号为正，英雄通行层用其负值索引另一侧门垛。
func register_clearance(building, cell: Vector2i, half: int) -> void:
	var id: int = building.entity_id
	var gate: bool = roads != null and half == 2 and stockade_sites.has(cell) \
			and building.key == "stockade_gate" and building.faction == building.FACTION_LIANG
	if gate and not hero_route:
		_make_hero_route()
	clearance.register(id, cell, half)
	if not hero_route: return
	if not gate:
		hero_route.clearance.register(id, cell, half)
		return
	var gate_id := stockade_sites[cell]
	building.set_meta("liangshan_gate_id", gate_id)
	gate_occupants[gate_id] = building
	var plot := Rect2i(cell - Vector2i.ONE * half, Vector2i.ONE * (2 * half + 1))
	var side := Vector2i.DOWN if gate_id == "east" else Vector2i.RIGHT
	var wall := plot.size - side * (2 * half)
	hero_route.clearance.register_cells(id, Rect2i(plot.position, wall))
	hero_route.clearance.register_cells(-id, Rect2i(plot.end - wall, wall))
	_passages[id] = Rect2i(plot.position + side, plot.size - 2 * side)
	_sync_passage(_passages[id])


func remove_clearance(id: int) -> void:
	clearance.remove(id)
	if not hero_route: return
	hero_route.clearance.remove(id)
	if _passages.has(id):
		hero_route.clearance.remove(-id)
		var cells := _passages[id]
		_passages.erase(id)
		for key in gate_occupants.keys():
			var gate = gate_occupants[key]
			if not is_instance_valid(gate) or gate.get("entity_id") == id:
				gate_occupants.erase(key)
		_sync_passage(cells)


## 门扇由附近英雄驱动，整段通行不改变官军碰撞，也不逐帧重建连通区。
## 行进中的英雄提前两格触发，停在门洞内时保持开启，离开后自动关闭。
func passage_open(gate) -> bool:
	if not is_instance_valid(gate) or gate.hp <= 0.0 or not _passages.has(gate.entity_id):
		return false
	var cells := _passages[gate.entity_id]
	var east := cells.size.x > cells.size.y
	for actor in gate.battle.units_near(gate.position, 5.0 * CELL):
		if not is_instance_valid(actor) or not actor.is_hero or actor.hp <= 0.0 or actor.garrisoned \
				or not actor.story_outcome.is_empty() or actor.map != hero_route:
			continue
		var distance: Vector2 = (actor.position - gate.position).abs()
		var along := distance.x if east else distance.y
		var across := distance.y if east else distance.x
		if across <= 1.7 * CELL and along <= (4.5 if actor.walking_route() else 3.1) * CELL:
			return true
	return false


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
				if hero_route: _sync_hero_cell(n, i)
	if changed:
		_navigation_revision += 1
		if hero_route: hero_route._navigation_revision = _navigation_revision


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
	return _SPEED_LIANG[t] if faction == 0 else _SPEED_GUAN[t]


## ---------- 渲染 ----------

const TILE_SPAN := 8


## Stop forced movement at the first wall or shoreline, rather than snapping across it.
func limit_displacement(origin: Vector2, desired: Vector2, profile: String = "land", radius:=0.) -> Vector2:
	if body_open(origin, desired, profile,radius):return desired
	var steps := maxi(1, int(ceil(origin.distance_to(desired) / 8.0)))
	var legal := origin
	for i in range(1, steps + 1):
		var point := origin.lerp(desired, float(i) / steps)
		if not body_open(legal,point,profile,radius):
			if clearance and profile=="land" and radius>0.:
				var far:=point
				for j in 9:
					var test:=legal.lerp(far,.5)
					if body_open(legal,test,profile,radius):legal=test
					else:far=test
			break
		legal = point
	return legal
