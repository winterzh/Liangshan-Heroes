extends RefCounted
## 自定义守寨的预告和实战共用。这里只看当前设计，不实例化关卡，不抽取随机数。
const TOWER_KEYS := ["arrow_tower", "altar_tower", "caltrop_tower", "thunder_tower"]
const SITES := [
	# 山前大路中线保留给行军，成列分置道路两侧。
	[Vector2i(15,1), Vector2i(21,1), Vector2i(12,1), Vector2i(24,1),
	Vector2i(15,5), Vector2i(21,5), Vector2i(12,5), Vector2i(24,5),
	Vector2i(15,9), Vector2i(21,9), Vector2i(12,9), Vector2i(24,9)],
	# 鸭嘴滩出口向西，31 至 33 行都留给从东山关进攻的队伍。
	[Vector2i(35,28), Vector2i(35,35), Vector2i(38,28), Vector2i(38,35),
	Vector2i(35,25), Vector2i(35,38)],
	# 金沙滩外沿是木埠。宽处共五格，只有两翼可设塔。
	[Vector2i(16,49), Vector2i(20,49)]
]

static func is_hero(id: String) -> bool:
	var unit: Dictionary = Defs.UNITS.get(id, {})
	return bool(unit.get("hero", false)) or (id in ["ruan_brother", "bai_sheng"] and bool(unit.get("hero_trainable", false)))

static func has_kit(id: String) -> bool:
	if not is_hero(id):
		return false
	var unit: Dictionary = Defs.UNITS.get(id, {})
	var ids: Array = unit.get("abilities", [])
	if ids.is_empty() and not unit.has("abilities"):
		ids = [unit.get("ability", "")]
	for aid in ids:
		var ad: Dictionary = Defs.ABILITIES.get(aid, {})
		# 进攻方只给非被动槽加点，对应 _arm_boss。
		if not ad.is_empty() and not ad.get("passive", false):
			return true
	return false

static func count_for(id: String, count: int, enemy_scale := 1.) -> int:
	if enemy_scale <= 1. or is_hero(id):
		return count
	return maxi(1, floori(count * enemy_scale))

static func report(cfg: Dictionary, enemy_scale := 1.) -> Dictionary:
	var towers: Array[int] = [0, 0, 0]
	var columns: Array[int] = [0, 0, 0]
	var reserves: Array[int] = [0, 0, 0]
	var caps: Array[int] = [SITES[0].size(), SITES[1].size(), SITES[2].size()]
	var no_kit: Array[String] = []
	var warnings: Array[String] = []
	var waves: Array = cfg.get("waves", [])
	var troops := 0
	# 只做战前提示。以十秒滑窗估计连续抵达的兵力，不分批也不改出兵时间。
	var arrivals := PackedFloat64Array()
	var totals := PackedInt64Array([0])
	var seconds := 0.
	var oldest := 0
	var burst := 0
	var scale := 1. if cfg.get("fixed_scale", false) else clampf(enemy_scale, 1., 5.)
	for i in waves.size():
		var wave: Dictionary = waves[i]
		seconds += float(wave.get("t",0.))
		arrivals.append(seconds)
		var cata := int(wave.get("cata", 1 if i < 10 else 2))
		columns[i % 3] += cata
		troops += cata
		for group in wave.get("groups", []):
			if not group is Array or group.size() < 3:
				continue
			var id := String(group[0])
			var lane := clampi(int(group[2]), 0, 2)
			var n := count_for(id, int(group[1]), scale)
			if id in TOWER_KEYS:
				towers[lane] += n
			else:
				columns[lane] += n
				troops += n
			if is_hero(id) and not has_kit(id) and not no_kit.has(id):
				no_kit.append(id)
		totals.append(troops)
		while oldest < i and seconds - arrivals[oldest] > 10.000001:
			oldest += 1
		burst = maxi(burst, troops - totals[oldest])
	var pure_towers: bool = troops == 0 and towers.max() > 0
	for lane in 3:
		reserves[lane] = maxi(0, towers[lane] - caps[lane])
	if reserves.max() > 0:
		warnings.append("岸防塔按路设位，超额候补，战损后接替。")
	if pure_towers:
		warnings.append("岸防塔不计残敌，纯塔守完末波即结算。")
	if not no_kit.is_empty():
		warnings.append("部分敌将无驻守技能，等级设置不生效。")
	return {"burst":burst, "tower_cap":caps.max(), "tower_caps":caps, "towers":towers, "columns":columns,
		"reserves":reserves, "troops":troops, "pure_towers":pure_towers, "no_kit":no_kit, "warnings":warnings}

## 只在真实发塔时分配实体号和出生随机数。候补只留简短的数量与原波次。
## 各路先到先得，战损、工地或行军让开后重试。不会为超额塔建立隐藏的单位。
static func _clear_posts(level, b, lane: int) -> Array:
	var board = b.map
	var slots := []
	for cell: Vector2i in SITES[lane]:
		if board.is_open_cell(cell) and level._on_approach(board, cell, "land"):
			slots.append(cell)
	if slots.is_empty():
		return slots
	# 若其他建筑已把整条路压到只剩一个格，先保留该格，不让新塔抢最后一处落点。
	var hatch: Vector2i = level.landing_cell(board,level.GATES[lane],Vector2i.ZERO,"land")
	if hatch.x < 0:
		return []
	slots.erase(hatch)
	var on_duty := 0
	for u in b.units:
		if not is_instance_valid(u) or u.hp <= 0. or u.garrisoned or u.story_outcome != "":
			continue
		if u.movement_profile != "land":
			continue
		var p: Vector2i = board.world_to_cell(u.position)
		if u.is_building:
			# 旧版存档的塔可能不在新点位，仍占用该路名额，保留原位置不搬迁。
			if u.key in TOWER_KEYS and u.faction == 1 and String(u.get_meta("defense_lane", "")) == level.LANE_NAMES[lane]:
				on_duty += 1
			var pad := maxi(2, int(u.get_meta("fhalf", 1)) + 1)
			for index in range(slots.size() - 1, -1, -1):
				var diff: Vector2i = abs(slots[index] - p)
				if maxi(diff.x, diff.y) <= pad:
					slots.remove_at(index)
		elif not u.is_resource:
			for index in range(slots.size() - 1, -1, -1):
				# 不把先到的步骑或劳工封在新塔内。预留地基中心与足够的接触距离。
				if p == slots[index] or u.position.distance_to(board.cell_to_world(slots[index])) < u.radius + 15.:
					slots.remove_at(index)
		if slots.is_empty() or on_duty >= SITES[lane].size():
			return []
	if slots.size() > SITES[lane].size() - on_duty:
		slots.resize(SITES[lane].size() - on_duty)
	return slots

static func choose(level, board, gate: Vector2i, offset: Vector2i) -> Vector2i:
	var lane: int = level.GATES.find(gate)
	if lane < 0:
		return Vector2i(-1, -1)
	var goal: Vector2i = level.landing_origin(gate) + offset
	var pool: Array = level._post_sites if not level._post_sites.is_empty() else SITES[lane]
	var best := Vector2i(-1,-1)
	var nearest := INF
	for cell: Vector2i in pool:
		if not board.is_open_cell(cell):
			continue
		var gap := Vector2(cell-goal).length_squared()
		if gap < nearest:
			nearest = gap
			best = cell
	return best

static func _place(level, b, id: String, n: int, lane: int, target: Vector2) -> Array:
	level._post_sites = _clear_posts(level, b, lane)
	if level._post_sites.is_empty():
		return []
	var placed: Array = b.spawn_group(id, mini(n, level._post_sites.size()), 1, level.GATES[lane], target)
	level._post_sites.clear()
	return placed

static func arrive(level, b, id: String, n: int, lane: int, wave: int, target: Vector2) -> Array:
	var todo: Array = level.post_orders[lane]
	var placed := _place(level, b, id, n, lane, target) if todo.is_empty() else []
	var remaining := n - placed.size()
	if remaining > 0 and b.gameplay_rng_fault().is_empty():
		if not todo.is_empty() and todo[-1].key == id and todo[-1].wave == wave:
			todo[-1].count += remaining
		else:
			todo.append({"key":id, "count":remaining, "wave":wave})
	return placed

static func pending(level) -> bool:
	for line: Array in level.post_orders:
		if not line.is_empty():
			return true
	return false

static func _restore(level, b, head: Dictionary, lane: int) -> bool:
	var actor
	for u in b.units:
		if is_instance_valid(u) and u.entity_id == int(head.resident):
			actor = u
			break
	if not actor or actor.hp <= 0. or not actor.get_meta("shore_parked", false):
		return true
	var choices := _clear_posts(level,b,lane)
	if choices.is_empty():
		return false
	var target: Vector2i = choices.front()
	actor.position = b.map.cell_to_world(target)
	actor.set_meta("fcell",target)
	actor.set_meta("fhalf",0)
	actor.remove_meta("shore_parked")
	actor.set_meta("shore_reposted",true)
	actor.garrisoned = false
	b.register_building_footprint(actor)
	level.post_replaced[lane] += 1
	return true

static func advance(level, b, dt: float) -> void:
	if not pending(level) or not level._started or not b.gameplay_rng_fault().is_empty():
		return
	if not is_instance_valid(level.hall) or level.hall.hp <= 0. or not level._rng_owner_matches(b):
		return
	# 纯塔不计残敌，最后一名前线官军退尽后不再派岸上援兵。
	if level._wave >= level._waves().size() and b.enemies_alive() == 0:
		for lane in 3:
			for item: Dictionary in level.post_orders[lane]:
				level.post_recalled[lane] += int(item.count)
			level.post_orders[lane].clear()
		return
	level._post_timer -= dt
	if level._post_timer > 0.:
		return
	level._post_timer = .5
	for lane in 3:
		var orders: Array = level.post_orders[lane]
		while not orders.is_empty():
			var head: Dictionary = orders.front()
			if head.has("resident"):
				if not _restore(level,b,head,lane):
					break
				orders.pop_front()
				continue
			var posted := _place(level, b, head.key, int(head.count), lane, b.map.cell_to_world(level.HALL))
			if not b.gameplay_rng_fault().is_empty():
				return
			if posted.is_empty():
				break
			level.register_lane(posted, lane, int(head.wave))
			for u in posted:
				b.apply_enemy_scale(u)
			head.count -= posted.size()
			level.post_replaced[lane] += posted.size()
			if head.count > 0:
				break
			orders.pop_front()

static func status(level) -> Dictionary:
	var queue := [0,0,0]
	for lane in 3:
		for order: Dictionary in level.post_orders[lane]:
			queue[lane] += int(order.count)
	return {"waiting":queue, "replaced":level.post_replaced.duplicate(), "recalled":level.post_recalled.duplicate(), "repelled":level.shore_repelled.duplicate()}
