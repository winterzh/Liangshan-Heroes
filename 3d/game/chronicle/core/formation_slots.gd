extends RefCounted
## 玩家分队的落点分配，只在下令时计算。寻路、碰撞和战役互动仍由原有系统处理。

## 排队转弯时按上一段的终点排队形，避免用出发时的位置反复换排。
static func _formation_start(u: SagaUnit, queued: bool) -> Vector2:
	if queued:
		if not u._queue.is_empty():
			var last: Dictionary = u._queue.back()
			if last.has("pos"):
				return last["pos"]
			if last.has("target") and is_instance_valid(last["target"]):
				return last["target"].position
		elif u._path_i < u._path.size():
			return u._path[-1]
	return u.position


static func targets(map: GameMap, movers: Array, dest: Vector2, spacing: float, queued: bool, mode: String, held = null, gather := false) -> Array:
	var n := movers.size()
	if n <= 1:
		return [dest] if n == 1 else []
	var res: Array = []
	res.resize(n)
	var start := PackedVector2Array()
	var center := Vector2.ZERO
	var hero_group := map.hero_route != null
	for u: SagaUnit in movers:
		var pos := _formation_start(u, queued)
		start.append(pos)
		center += pos
		spacing = maxf(spacing, u.radius * 2.0 + 4.0)
		if hero_group and u.map != map.hero_route: hero_group = false
	if hero_group: map = map.hero_route
	center /= float(n)
	if held != null and held.size() == n:
		# Drag a formation as one piece. Reversing the cursor should not
		# exchange both flanks or repeatedly compress an open formation.
		for i in n:
			res[i] = dest + held[i]
	elif mode == "loose":
		# 短距离反复点地不再把队伍每次压缩 28%。只对分散的队伍限制集结范围。
		var extent := maxf(88.0, spacing * sqrt(float(n)) * 0.72)
		for i in n:
			res[i] = dest + (start[i] - center).limit_length(extent)
	else:
		var fwd := (dest - center).normalized() if dest.distance_squared_to(center) > 1.0 else Vector2.RIGHT
		var right := Vector2(-fwd.y, fwd.x)
		var cols := int(ceil(sqrt(float(n))))
		if mode == "line":
			# 小队排开，大队按约 4:1 的宽深比增加排数，避免横队两翼伸出地图。
			cols = n if n <= 10 else mini(ceili(n * 0.5), maxi(10, ceili(2.0 * sqrt(float(n)))))
		var rows := ceili(float(n) / float(cols))
		# 近战在前，同兵种尽量保持前后顺序；每排按左右位置派位，避免行军时相互穿插。
		# Vector 按分量依次比较。投影仍用原 Vector2 精度，末位保留选区次序，
		# 避免每次比较都回调脚本读取兵种、重算两个投影。
		var order: Array[Vector3] = []
		for i in n:
			order.append(Vector3(_form_rank(movers[i]), -start[i].dot(fwd), i))
		order.sort()
		for row in rows:
			var members: Array[Vector2] = []
			for j in range(row * cols, mini((row + 1) * cols, n)):
				var i := int(order[j].z)
				members.append(Vector2(start[i].dot(right), i))
			members.sort()
			var ahead := (float(rows - 1) * 0.5 - row) * spacing
			for col in members.size():
				var across := (col - float(members.size() - 1) * 0.5) * spacing
				res[int(members[col].y)] = dest + right * across + fwd * ahead
	var compact: bool = gather and not queued and mode in ["loose", "box"] \
			and (held == null or held.is_empty()) and _inside_group(map, movers, start, dest)
	if held != null and held.is_empty():
		# Remember the ideal positions, before a wall or shore distorts them.
		# 开启按住移动时，初次点地可以集合。若继续拖动，仍沿用按下前的阵位。
		for slot: Vector2 in res: held.append(slot - dest)
	if compact:
		_gather_slots(map, movers, start, center, dest, res, spacing * 0.5)
	else:
		_fit_map_edges(map, res, spacing * 0.5)
	_clear_obstacles(map, movers, start, res, dest, center, spacing)
	return res


## 只响应同类地形上的队内点地。两人或共线时也有约一个兵身半径的点选余量。
static func _inside_group(map: GameMap, movers: Array, start: PackedVector2Array, dest: Vector2) -> bool:
	var profile: String = movers[0].movement_profile
	if not map.is_open_world(dest, profile): return false
	var tolerance := 0.0
	for u: SagaUnit in movers:
		if u.movement_profile != profile: return false
		tolerance = maxf(tolerance, u.radius)
	var hull := Geometry2D.convex_hull(start)
	if hull.size() >= 3 and Geometry2D.is_point_in_polygon(dest, hull): return true
	# 建筑净空会把全队推离墙脚。再次点在同一处时，按实际可站立的位置判断。
	if map.clearance and profile == "land": dest = map.clearance.fit(dest)
	for i in hull.size():
		var p := Geometry2D.get_closest_point_to_segment(dest, hull[i-1], hull[i])
		if p.distance_squared_to(dest) <= tolerance * tolerance: return true
	return false


## 取最大的两人半径，加静止分离所需的 2 和 1 像素余量。落点与原队形的尺度无关，
## 两人沿原轴，三人成正三角。大队按离圆心的距离分层，同层依原方位就近入位。
static func _gather_slots(map: GameMap, movers: Array, start: PackedVector2Array, center: Vector2,
		dest: Vector2, slots: Array, margin: float) -> void:
	var n := movers.size()
	var largest := 0.0
	var second := 0.0
	var order: Array[Vector2] = []
	for i in n:
		var r: float = movers[i].radius
		second = maxf(second, minf(r, largest))
		largest = maxf(largest, r)
		order.append(Vector2(start[i].distance_squared_to(center), i))
	var gap := largest + second + 3.0
	var profile: String = movers[0].movement_profile
	if profile == "land" and map.clearance and _gather_in_passage(map, start, dest, slots, gap, margin):
		return
	var inner := 0
	var rings := 1
	if n > 6:
		order.sort()
		slots[int(order[0].y)] = dest
		inner = 1
		# 每圈按周长分配人数，避免多一个人就单独排在队伍一侧。
		while n > maxi(12, 1 + 3 * rings * (rings + 1)):
			rings += 1
	var first := inner
	for layer in range(1, rings + 1):
		var end := inner + roundi(float(n - inner) * layer * (layer + 1) / (rings * (rings + 1)))
		var row: Array[Vector2] = []
		for j in range(first, end):
			var i := int(order[j].y)
			row.append(Vector2((start[i] - center).angle(), i))
		row.sort()
		var step := TAU / row.size()
		var radius := maxf(gap / (2.0 * sin(step * 0.5)), gap * (layer - 1 + inner))
		# 旋转整圈，使各人到本圈落点的距离平方和最小。跨过正负 π 时不换位。
		var alignment := Vector2.ZERO
		for j in row.size():
			alignment += (start[int(row[j].y)] - center).rotated(-step * j)
		var phase := alignment.angle()
		for j in row.size():
			var i := int(row[j].y)
			var target := dest + Vector2.from_angle(phase + step * j) * radius
			# 已在席位上时，消除大队重算圆心和旋转引入的浮点尾差。
			slots[i] = start[i] if start[i].distance_squared_to(target) < 0.0001 else target
		first = end
	_fit_map_edges(map, slots, margin)
	_fit_gather(map, profile, slots, margin)
	if n <= 12: _uncross_slots(start, slots)


## 一格门洞只能走单列。直接沿中心线按来路排位，避免圆形席位被两侧地基推到
## 同一点后各自跳到邻格，导致复点时前后换位。仅在整列都能站下时采用。
static func _gather_in_passage(map: GameMap, start: PackedVector2Array, dest: Vector2,
		slots: Array, gap: float, margin: float) -> bool:
	var lane := map.clearance.passage_centerline(dest)
	if lane.size == Vector2.ZERO: return false
	var axis := lane.size.normalized()
	var depth := (dest - lane.position).dot(axis)
	var length := lane.size.length()
	if depth < 0.0 or depth > length: return false
	var half := (start.size() - 1) * gap * 0.5
	# 首尾可在门口各占一格，避免把大队沿门轴排到远处。
	if depth - half < -GameMap.CELL or depth + half > length + GameMap.CELL: return false
	var line: Array = []
	var order: Array[Vector2] = []
	for i in start.size():
		line.append(lane.position + axis * (depth - half + i * gap))
		order.append(Vector2(start[i].dot(axis), i))
	_fit_map_edges(map, line, margin)
	if not _gather_open(map, "land", line): return false
	order.sort()
	for i in order.size(): slots[int(order[i].y)] = line[i]
	return true


## 单圈小队偏心集合时，同侧前后两人有时仍会相交。只交换能缩短总路程的交叉线，
## 多圈大队沿用按距离和方位排序，避免下令时全队两两比较。
static func _uncross_slots(start: PackedVector2Array, slots: Array) -> void:
	for pass_index in slots.size():
		var changed := false
		for i in slots.size():
			for j in i:
				var a: Vector2 = slots[i]
				var b: Vector2 = slots[j]
				if Geometry2D.segment_intersects_segment(start[i], a, start[j], b) == null: continue
				var before := start[i].distance_to(a) + start[j].distance_to(b)
				var after := start[i].distance_to(b) + start[j].distance_to(a)
				if after >= before: continue
				slots[i] = b
				slots[j] = a
				changed = true
		if not changed: break


## 贴岸或贴建筑时，小队优先整体挪开。若没有整队空间，再由原有逐人避障兜底。
static func _fit_gather(map: GameMap, profile: String, slots: Array, margin: float) -> void:
	if slots.size() <= 6 and not _gather_open(map, profile, slots):
		for distance in range(8, GameMap.CELL + 1, 8):
			for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
					Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var shifted: Array = []
				for p: Vector2 in slots: shifted.append(p + axis * distance)
				_fit_map_edges(map, shifted, margin)
				if _gather_open(map, profile, shifted):
					slots.assign(shifted)
					return
	# 路径终点也会按建筑净空推开。先做同样的修正，使占位检查能看见重叠。
	if map.clearance and profile == "land":
		for i in slots.size(): slots[i] = map.clearance.fit(slots[i])


static func _gather_open(map: GameMap, profile: String, slots: Array) -> bool:
	for p: Vector2 in slots:
		if not map.is_open_world(p, profile): return false
		if map.clearance and profile == "land" and map.clearance.fit(p) != p: return false
	return true


## 贴边集合时先整体平移，使侧翼落在界内。避免把半支队伍压在边缘的几个格子里。
static func _fit_map_edges(map: GameMap, slots: Array, margin: float) -> void:
	var lo: Vector2 = slots[0]
	var hi := lo
	for pos: Vector2 in slots:
		lo = lo.min(pos)
		hi = hi.max(pos)
	var lower := Vector2.ONE * margin - lo
	var upper := Vector2(map.w, map.h) * GameMap.CELL - Vector2.ONE * margin - hi
	var shift := Vector2.ZERO
	if lower.x <= upper.x: shift.x = clampf(0.0, lower.x, upper.x)
	if lower.y <= upper.y: shift.y = clampf(0.0, lower.y, upper.y)
	if shift != Vector2.ZERO:
		for i in slots.size(): slots[i] += shift


static func _form_rank(u: SagaUnit) -> int:
	if u.is_worker: return 2
	if u.is_ranged: return 1
	return 0


## 随行席位固定在队长的相对坐标上。就近分层，同一层按方位排，队长转身时不重新洗牌。
static func follow_offsets(movers: Array, leader: SagaUnit, queued: bool) -> PackedVector2Array:
	var offsets := PackedVector2Array()
	offsets.resize(movers.size())
	if movers.size() <= 1: return offsets
	var origins := PackedVector2Array()
	var center := Vector2.ZERO
	var radius := 0.0
	for u: SagaUnit in movers:
		var delta := _formation_start(u, queued) - leader.position
		origins.append(delta)
		center += delta
		radius = maxf(radius, u.radius)
	var order := range(movers.size())
	order.sort_custom(func(a: int, b: int) -> bool: return origins[a].length_squared() < origins[b].length_squared())
	var spacing := radius * 2.0 + 8.0
	var ring := leader.radius + radius + 14.0
	var axis := center.normalized() if center.length_squared() > 1.0 else Vector2.LEFT
	var first := 0
	while first < order.size():
		var angle := 2.0 * asin(minf(1.0, spacing / (2.0 * ring)))
		var slots := 1 + floori(1.5 * PI / angle)
		var row := order.slice(first, mini(order.size(), first + slots))
		row.sort_custom(func(a: int, b: int) -> bool: return axis.angle_to(origins[a]) < axis.angle_to(origins[b]))
		for i in row.size():
			offsets[row[i]] = axis.rotated((i - 0.5 * (row.size() - 1)) * angle) * ring
		first += row.size()
		ring += spacing
	return offsets


## 只存本次指令的占位。格距、九格邻域和 Vector3 半径精度不变。
## 预留一格边框，空桶索引为零；同格允许多个合法席位，以链表逐一检查。
class Occupancy:
	var spacing: float
	var stride: int
	var heads := PackedInt32Array()
	var links := PackedInt32Array()
	var points := PackedVector3Array()
	var neighbors: PackedInt32Array
	var shift := Vector2.ZERO
	var failed: Dictionary[Vector2i, float] = {}
	var inner: Dictionary[Vector2i, Vector2] = {}
	var hold := false

	func _init(map: GameMap, step: float, count: int) -> void:
		spacing = step
		# 小队直接检查少数圆，免为两名队员分配全图桶表。
		if count <= 8: return
		stride = ceili(map.w * GameMap.CELL / spacing) + 3
		heads.resize(stride * (ceili(map.h * GameMap.CELL / spacing) + 3))
		neighbors = PackedInt32Array([0, -1, 1, -stride, stride, -stride-1, -stride+1, stride-1, stride+1])

	func fits(p: Vector2, radius: float) -> bool:
		if stride == 0:
			# 格距至少为 2×最大半径 + 4，九格以外的点必然大于碰撞距离。
			for point in points:
				var min_d := radius + point.z + 2.0
				if p.distance_squared_to(Vector2(point.x, point.y)) < min_d * min_d:
					return false
			return true
		var cell := Vector2i((p / spacing).floor())
		var bucket := (cell.y + 1) * stride + cell.x + 1
		for delta in neighbors:
			var index := heads[bucket + delta]
			while index:
				var point := points[index - 1]
				var min_d := radius + point.z + 2.0
				if p.distance_squared_to(Vector2(point.x, point.y)) < min_d * min_d:
					return false
				index = links[index - 1]
		return true

	func reserve(p: Vector2, radius: float) -> void:
		points.append(Vector3(p.x, p.y, radius))
		if stride == 0: return
		var cell := Vector2i((p / spacing).floor())
		var bucket := (cell.y + 1) * stride + cell.x + 1
		links.append(heads[bucket])
		heads[bucket] = points.size()


## 从上到下、从左到右，保留同代价时的旧顺序。只生成用到的外圈，不扫描内部。
static var _rings := []

static func _ring(index: int) -> Array:
	while _rings.size() <= index:
		var r := _rings.size()
		var offsets: Array[Vector2i] = []
		for y in range(-r, r + 1):
			if absi(y) == r:
				for x in range(-r, r + 1): offsets.append(Vector2i(x, y))
			else:
				offsets.append(Vector2i(-r, y))
				offsets.append(Vector2i(r, y))
		_rings.append(offsets)
	return _rings[index]


## 和 GameMap.find_march_path 一样，先选通行层、排除实心格，再按半格净空修正陆军终点。
## 不能传人物半径，窄门里寻路仍会把小兵也推到通道中心。
static func _endpoint(map: GameMap, p: Vector2, profile: String) -> Vector2:
	if profile != "land" or not map.clearance: return p
	var fitted := map.clearance.fit(p)
	return fitted if fitted == p or map.is_open_world(fitted, profile) else Vector2.INF


## 同一移动层内占位只增不减。半径不小于上次的单位可跳过已满的内圈；
## 小单位仍可利用大单位放不下的缝隙。原有四圈都满时继续向外，绝不强占格心。
static func _replacement(map: GameMap, occupied: Occupancy, profile: String,
		p: Vector2, start: Vector2, radius: float) -> Vector2:
	var home := map.world_to_cell(start)
	var base := map.nearest_open_from(map.world_to_cell(p), home, profile)
	if base.x < 0: return Vector2.INF
	var roads := map.roads
	# 仅对真正的出发格检查连通性。排队中的上一个目标可能是一个建筑。
	if profile != "land" or (roads and not map.is_open_world(start, profile)): roads = null
	var shared: bool = not map.roads or profile != "land" or (roads != null and roads.same(map, home, base))
	var previous: Vector2 = occupied.inner.get(base, Vector2.ZERO) if shared else Vector2.ZERO
	var first := int(previous.y) if radius >= previous.x else 0
	var last := maxi(maxi(base.x, map.w - 1 - base.x), maxi(base.y, map.h - 1 - base.y))
	for r in range(first, last + 1):
		var best := Vector2.INF
		var best_cost := INF
		for offset: Vector2i in _ring(r):
			var cell := base + offset
			if occupied.failed.get(cell, INF) <= radius or not map.is_open_cell(cell, profile): continue
			var candidate := _endpoint(map, map.cell_to_world(cell), profile)
			if not candidate.is_finite(): continue
			var cost := candidate.distance_squared_to(p) + candidate.distance_to(start)
			if cost >= best_cost: continue
			if not occupied.fits(candidate, radius):
				occupied.failed[cell] = radius
			elif not roads or roads.same(map, home, cell):
				best = candidate
				best_cost = cost
		if best.is_finite():
			if shared and r > 0: occupied.inner[base] = Vector2(radius, r)
			return best
	return Vector2.INF


## 最近方环以队伍来路打破平局，沿岸接近时常挑中斜角。若命令正落在另一移动层，
## 沿同一段岸线对齐点击处，避免把沿岸偏移也计入队形纵深。拐角有歧义或中途断岸时
## 保持原来路。建筑、山崖等两层均不能通行的目标不参与修正。
static func _approach_edge(map: GameMap, dest: Vector2, center: Vector2, profile: String) -> Vector2:
	var edge := map.nearest_open_from(map.world_to_cell(dest), map.world_to_cell(center), profile)
	if edge.x < 0: return Vector2.INF
	var at := map.cell_to_world(edge)
	if not map.is_open_world(dest, "water" if profile == "land" else "land"): return at
	var across := Vector2(at.x, dest.y)
	var along := Vector2(dest.x, at.y)
	var horizontal := map.body_open(at, across, profile, GameMap.CELL * .5)
	var vertical := map.body_open(at, along, profile, GameMap.CELL * .5)
	if horizontal == vertical: return at
	return across if horizontal else along


## 整队点到障碍物时先把队形移到来路一侧，避免所有人挤到同一个最近可走格。
static func _clear_obstacles(map: GameMap, movers: Array, start: PackedVector2Array, slots: Array,
		dest: Vector2, center: Vector2, spacing: float) -> void:
	var layers: Dictionary[String, Occupancy] = {}
	var retry: Array[int] = []
	for i in movers.size():
		var profile: String = movers[i].movement_profile
		if not layers.has(profile):
			layers[profile] = Occupancy.new(map, spacing, movers.size())
			var shift := Vector2.ZERO
			if not map.is_open_world(dest, profile):
				var edge := _approach_edge(map, dest, center, profile)
				if edge.is_finite():
					shift = edge - dest
					var away := shift.normalized()
					var depth := 0.0
					for j in movers.size():
						if movers[j].movement_profile == profile:
							depth = maxf(depth, (dest - slots[j]).dot(away))
					shift += away * minf(depth, 96.0)
			layers[profile].shift = shift
		# 混编仍共用占位桶，只有我方英雄可在门洞里取得席位。
		var nav: GameMap = map.hero_route if map.hero_route and movers[i].map == map.hero_route else map
		var occupied: Occupancy = layers[profile]
		var p: Vector2 = slots[i]
		if nav == map or not nav.is_open_world(dest, profile): p += occupied.shift
		slots[i] = p
		if nav.is_open_world(p, profile):
			p = _endpoint(nav, p, profile)
			if p.is_finite():
				slots[i] = p
				if occupied.fits(p, movers[i].radius):
					occupied.reserve(p, movers[i].radius)
					continue
		retry.append(i)
	# 正常席位先定，避免靠墙者先挪走时抢占下一排本能站稳的位置。
	for i in retry:
		var profile: String = movers[i].movement_profile
		var occupied: Occupancy = layers[profile]
		if occupied.hold: continue
		var radius: float = movers[i].radius
		var nav: GameMap = map.hero_route if map.hero_route and movers[i].map == map.hero_route else map
		var p := _replacement(nav, occupied, profile, slots[i], start[i], radius)
		if p.is_finite():
			occupied.reserve(p, radius)
			slots[i] = p
			continue
		# 极小孤岛可能连一个格心都放不下。若本人的旧位置也已被借用，
		# 保留此移动层的原队列终点，避免在无解时命令两人互相挤压。
		if nav.is_open_world(start[i], profile):
			p = _endpoint(nav, start[i], profile)
			if p.is_finite() and occupied.fits(p, radius):
				occupied.reserve(p, radius)
				slots[i] = p
				continue
		occupied.hold = true
		for j in movers.size():
			if movers[j].movement_profile == profile: slots[j] = start[j]
