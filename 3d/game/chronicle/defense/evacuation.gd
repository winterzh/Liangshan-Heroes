extends RefCounted

## 首锤落下前一次性清出地基。只看旧地形上直线可达的外沿，绝不借用
## nearest_open 穿越另一道墙。找不到合法落点时保持虚影，整组均不挪动。
const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const Clearance = preload("res://chronicle/defense/clearance.gd")

static func clear_site(battle, bld) -> bool:
	var board = battle.map
	var c: Vector2i = bld.get_meta("fcell", board.world_to_cell(bld.position))
	var half: int = bld.get_meta("fhalf", battle.building_footprint_half(bld.key))
	var size := Vector2i.ONE * (half * 2 + 1)
	var site := Rect2i(c - Vector2i.ONE * half, size)
	var ring := site.grow(1)
	var inside: Array = []
	var reserved := {}
	var occupied := {}
	# 在不改寻路网的前提下预演新墙。中心已在外侧的单位只需退到本格安全线，
	# 不与地基内的人争抢出口，也不能在整组撤离失败时提前改变位置。
	var rim: Array = []
	var preview := Clearance.new(board.w)
	preview.register(bld.entity_id, c, half)
	for u in battle.units:
		if not is_instance_valid(u) or u == bld or u.hp <= 0.0 or u.garrisoned:
			continue
		if u.is_building or u.is_resource:
			if u._pending_build:
				var fc: Vector2i = u.get_meta("fcell", board.world_to_cell(u.position))
				var fh: int = u.get_meta("fhalf", battle.building_footprint_half(u.key))
				var overlap := ring.intersection(Rect2i(fc - Vector2i.ONE * fh, Vector2i.ONE * (fh * 2 + 1)))
				for y in range(overlap.position.y, overlap.end.y):
					for x in range(overlap.position.x, overlap.end.x):
						reserved[Vector2i(x,y)] = true
			continue
		var at: Vector2i = board.world_to_cell(u.position)
		if site.has_point(at):
			inside.append(u)
		elif ring.has_point(at):
			occupied[at] = true
			if u.movement_profile == "land" and u.story_outcome == "":
				var safe := preview.fit(u.position, u.radius)
				if safe != u.position:
					rim.append([u,safe])
	if inside.is_empty() and rim.is_empty():
		return true
	# 靠边者先选近侧出口，正中者可选方向最多。实体号破同分，存读档顺序一致。
	inside.sort_custom(func(a,b):
		var da: float = a.position.distance_squared_to(bld.position)
		var db: float = b.position.distance_squared_to(bld.position)
		return da > db if da != db else a.entity_id < b.entity_id)
	var moves := PackedVector2Array()
	for u in inside:
		var to := _exit(board, u, c, half, occupied, reserved)
		if to.x < 0:
			return false
		moves.append(board.cell_to_world(to))
		occupied[to] = true
	for pair in rim:
		var actor = pair[0]
		var safe: Vector2 = pair[1]
		actor.position = safe
		actor._last_pos = safe
		if actor._has_home:
			if site.has_point(board.world_to_cell(actor._home)):
				actor._home = safe
			else:
				actor._home = preview.fit(actor._home, actor.radius)
		# 外沿仍可通行。保留跨地基的原目标，交由常规绕行重新寻路。
		if actor._state == actor.ST_MOVE and actor._path_i < actor._path.size():
			var end: Vector2 = actor._path[-1]
			actor._path[-1] = safe if site.has_point(board.world_to_cell(end)) else preview.fit(end, actor.radius)
		actor._block_rp = 0.
		actor._repath = 0.
	for i in inside.size():
		var u = inside[i]
		u.position = moves[i]
		# 守备归位点也落在地基内时改驻出口，防止待机每帧重寻已封地格。
		# 只完成这个失效的移动目的地，Shift 队列、外部目标和攻击意图仍由原状态机接续。
		if u._has_home and site.has_point(board.world_to_cell(u._home)):
			u._home = u.position
			if u._state == u.ST_MOVE:
				u._path = PackedVector2Array()
				u._path_i = 0
		u._last_pos = u.position
		u._repath = 0.0
		u._block_rp = 0.0
		u._stuck_t = 0.0
	return true

static func _exit(board, u, center: Vector2i, half: int, occupied: Dictionary, reserved: Dictionary) -> Vector2i:
	var origin: Vector2 = u.position
	var prior: Vector2 = u._last_pos
	var bias := Vector2.ZERO
	if prior != Vector2.ZERO and prior.distance_squared_to(origin) > 0.25:
		bias = origin.direction_to(prior)
	elif u._path_i < u._path.size():
		bias = origin.direction_to(u._path[u._path_i])
	var best := Vector2i(-1, -1)
	var score := INF
	for axis: Vector2i in SIDES:
		var normal := Vector2i(-axis.y, axis.x)
		for shift in range(-half, half + 1):
			var cell := center + axis * (half+1) + normal * shift
			if occupied.has(cell) or not board.is_open_cell(cell,u.movement_profile):
				continue
			var candidate: Vector2 = board.cell_to_world(cell)
			var value := origin.distance_to(candidate) - bias.dot(Vector2(axis)) * 3.0
			# 相邻虚影仍可通行，仅在没有别处可站时才借位。
			if reserved.has(cell):
				value += 1024.0
			if value < score and board.body_open(origin, candidate, u.movement_profile, u.radius):
				best = cell
				score = value
	return best
