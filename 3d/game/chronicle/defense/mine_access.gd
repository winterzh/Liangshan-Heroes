extends RefCounted
## 驻守的金矿是一格实心矿口。普通地图的矿点与原有伐木范围保持原样。
## 采集、自动分派、恢复旧档和挥镐动画使用同一组边界。
const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const INVALID := Vector2i(-1, -1)

static func _solid_gold(node) -> bool:
	return node.res_kind == "gold" and bool(node.get_meta("resource_footprint", false))

static func _touches(board, from: Vector2i, mine: Vector2i) -> bool:
	var d := (from - mine).abs()
	if maxi(d.x,d.y) != 1 or not board.is_open_cell(from):
		return false
	# 斜向邻格能沿任一空侧边抵达矿口。两面都封住时不可穿墙作业。
	return d.x == 0 or d.y == 0 or board.is_open_cell(Vector2i(from.x,mine.y)) \
		or board.is_open_cell(Vector2i(mine.x,from.y))

static func can_gather(worker, node) -> bool:
	if not is_instance_valid(node) or node.res_left <= 0.:
		return false
	var reach: float = node.radius + worker.radius + 6.
	if node.res_kind == "wood" and bool(node.get_meta("resource_footprint", false)):
		reach = maxf(reach, float(GameMap.CELL) * sqrt(2.) + worker.radius + 2.)
	elif _solid_gold(node):
		# 斜邻格中心相距 45.25。必须小于 gold_busy 的矿口占用半径（50），
		# 否则下一位排队者会把仍在挥镐的工人误判为已离场。
		reach = maxf(reach, float(GameMap.CELL) * sqrt(2.) + 2.)
		if worker.position.distance_squared_to(node.position) > reach * reach:
			return false
		var board = worker.map
		return _touches(board, board.world_to_cell(worker.position), board.world_to_cell(node.position))
	return worker.position.distance_squared_to(node.position) <= reach * reach

static func _face(board, from: Vector2i, mine: Vector2i) -> Vector2i:
	# 只找同一连通分量内的四个侧边。若当前路径已能到达斜邻格，不会改道。
	var best := INVALID
	var cost := INF
	for side: Vector2i in SIDES:
		var p := mine + side
		if not board.roads.same(board, from, p):
			continue
		var distance := Vector2(p - from).length_squared()
		if distance < cost:
			best = p
			cost = distance
	return best

static func accessible(worker, node) -> bool:
	var board = worker.map
	var from: Vector2i = board.world_to_cell(worker.position)
	var dest: Vector2i = board.world_to_cell(node.position)
	if _solid_gold(node):
		return _face(board, from, dest) != INVALID
	return board.roads.accessible(board, from, dest, 0)

## 采金中途封路时，原矿工只有仍能接触矿口才继续持有。队首可能正在绕行，
## 只要通往任一侧边的路线还在，仍保留先到顺序。
static func guard(worker, node, waiting := false) -> bool:
	if not _solid_gold(node) or can_gather(worker, node):
		return true
	return waiting and accessible(worker, node)

static func path(worker, node) -> PackedVector2Array:
	var board = worker.map
	var route: PackedVector2Array = board.find_path(worker.position, node.position, worker.faction, worker.movement_profile)
	if not _solid_gold(node) or not board.roads or worker.movement_profile != "land":
		return route
	var dest: Vector2i = board.world_to_cell(node.position)
	if not route.is_empty() and _touches(board, board.world_to_cell(route[-1]), dest):
		return route
	var door := _face(board, board.world_to_cell(worker.position), dest)
	if door == INVALID:
		return PackedVector2Array()
	return board.find_path(worker.position, board.cell_to_world(door), worker.faction, worker.movement_profile)

## 旧档的资源保存了金量与队列，但没有矿口占地。只给缺少登记的活矿补一层，
## 不覆盖同格上独立的冰墙计数。随后 battle.rebuild_clearance 重建全场边界。
static func repair(b) -> void:
	var board = b.map
	if not board.clearance:
		return
	var added := {}
	for node in b.units:
		if not is_instance_valid(node) or not node.is_resource or node.res_kind != "gold" or node.res_left <= 0.:
			continue
		var c: Vector2i = board.world_to_cell(node.position)
		if not node.get_meta("footprint_blocked", false) or not board.is_dynamic_blocked(c):
			board.block_footprint(c, 0, true)
			added[c] = node
		node.set_meta("fcell", c)
		node.set_meta("fhalf", 0)
		node.set_meta("resource_footprint", true)
		node.set_meta("footprint_blocked", true)
	if added.is_empty():
		return
	for u in b.units:
		if not b._wall_actor(u):
			continue
		var at: Vector2i = board.world_to_cell(u.position)
		var displaced := added.has(at)
		if displaced:
			var door := _landing(board, u, at)
			if door.x < 0:
				continue
			u.position = preload("res://chronicle/defense/evacuation_gate.gd").origin(u,door)
			u._last_pos = u.position
			u._stuck_t = 0.
		var home_in_mine: bool = u._has_home and added.has(board.world_to_cell(u._home))
		if home_in_mine:
			var goal: PackedVector2Array = board.find_path(u.position, u._home, u.faction, u.movement_profile)
			u._home = u.position if goal.is_empty() else goal[-1]
		var old_goal: bool = u._path_i < u._path.size() and added.has(board.world_to_cell(u._path[-1]))
		if not displaced and not home_in_mine and not old_goal:
			continue
		u._block_rp = 0.
		u._repath = 0.
		if u._state == u.ST_GATHER and is_instance_valid(u._gather_node):
			u._path = path(u, u._gather_node)
			u._path_i = 0
		elif u._path_i < u._path.size():
			u._path = board.find_path(u.position, u._path[-1], u.faction, u.movement_profile)
			u._path_i = 0

static func _landing(board, u, cell: Vector2i) -> Vector2i:
	# 老档中本来允许站在矿内。优先退向最近一边，四面封死才走旧档兜底。
	var best := INVALID
	var cost := INF
	for side: Vector2i in SIDES:
		var p := cell + side
		if not board.is_open_cell(p):
			continue
		var distance: float = u.position.distance_squared_to(board.cell_to_world(p))
		if distance < cost:
			best = p
			cost = distance
	return best if best != INVALID else board.nearest_open(cell)
