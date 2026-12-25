extends RefCounted
## 攻关只影响驻守战的陆军波次。来路和所属关口沿用关卡、存档及守军调度的同一套标记。

static func lane_gate(actor: SagaUnit, within := INF, candidate: SagaUnit = null) -> SagaUnit:
	if not actor.has_meta("defense_lane") or actor.faction != SagaUnit.FACTION_GUAN \
			or actor.movement_profile != "land" or actor.is_building or actor.is_worker or actor.is_noncombat \
			or actor.passive or actor.stance == SagaUnit.STANCE_PASSIVE or actor.stance == SagaUnit.STANCE_HOLD:
		return null
	var b = actor.battle
	if not b or not b.outposts or not b.map.roads:
		return null
	var lane: int = b.outposts.route_index(b, actor)
	if lane < 0:
		return null   # 已入寨的官军继续攻堂，不回头拆其他路的关口。
	# 旧阵图的山前大路与鸭嘴滩同走东山关。三路大图中鸭嘴滩有独立水寨关。
	var id := "main" if lane == 2 else "east"
	if lane == 1 and b.map.has_meta("three_roads"):
		id = "ford"
	var cell: Variant = b.map.stockade_sites.find_key(id)
	if cell == null:
		return null
	if candidate != null:
		if candidate.get_meta("liangshan_gate_id", "") != id:
			return null
	else:
		var center: Vector2 = b.map.cell_to_world(cell)
		if actor.position.distance_squared_to(center) > within * within:
			return null
		# 波次单位共享关口索引。拆门、续战时与地基占用一起更新。
		if b.map.hero_route and b.map.has_meta("three_roads"):
			candidate = b.map.gate_occupants.get(id)
		else:
			for unit in b.enemy_candidates_near(center, 0., actor.faction):
				if unit.key == "stockade_gate" and unit.get_meta("liangshan_gate_id", "") == id:
					candidate = unit
					break
	if not is_instance_valid(candidate) or candidate.hp <= 0. or candidate.faction != SagaUnit.FACTION_LIANG \
			or candidate._pending_build or candidate.garrisoned or candidate.is_captive or candidate.story_outcome != "" \
			or candidate._invis_t > 0. or bool(candidate.get_meta("campaign_no_auto_target", false)) \
			or not bool(candidate.get_meta("footprint_blocked", false)) or actor.chase_blocked(candidate):
		return null
	# 外侧若另有一道完整封锁，保留原静态路线的首个路障判定。禁止隔着建筑近战。
	var origin: Vector2i = b.map.world_to_cell(actor.position)
	if not b.map.roads.accessible(b.map, origin, cell, int(candidate.get_meta("fhalf", 0))):
		return null
	return candidate


## 同一路进攻令的局部重选。站在关外拦路的守军可接战，但不能把近战一路牵离关口。
static func review_contact(actor: SagaUnit) -> void:
	var previous := actor._target
	if previous.key == "stockade_gate":
		# 距离长时间没有缩短才检查贴身阻拦者。复用原有接触范围、隐蔽、剧情
		# 和可达性过滤。没有接触时维持原追击计时，避免重置封路重寻的时限。
		if actor._melee_target_in_range(previous): return
		var progress := actor._chase_best_distance
		actor._acquire(actor.atk_range + actor.radius + 56.0, true, true)
		if actor._target == null:
			actor._target = previous
			actor._chase_best_distance = progress
		elif actor._target != previous:
			actor._chasing_path_blocker = false
			actor._repath = 0.0
		return
	if actor._chasing_path_blocker: return
	var scan := minf(actor.aggro_range, maxf(actor.atk_range + actor.radius + 56.0, 180.0))
	var gate := lane_gate(actor, scan)
	if gate == null: return
	# 近战被贴住时先打挡路者。关隘本身已在刀枪范围内则始终优先拆门。
	if not actor.is_ranged and actor._melee_target_in_range(previous) and not actor._melee_target_in_range(gate):
		return
	actor.engage_path_blocker(gate)
