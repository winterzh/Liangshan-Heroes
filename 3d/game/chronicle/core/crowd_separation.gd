extends RefCounted
## Snapshot a complete synchronous pass over 64-320 densely grouped movers.
## Sparse/small groups and phased crowds use SagaBattle's direct loop. Buffers are local so
## PackedArray updates do not keep a second property-held copy alive.
const ACTIVE := 1
const MOVING := 2
const GOLD_PHASING := 4
const NAV_OPEN := 8  # Current position stays in open navigation during this synchronous solve.
const HOLDING := 16
const NONCOMBAT := 32
const MARCHING := 64
const WALKING := 128

static func solve(units: Array, buckets: Dictionary, map: GameMap, cell_size: float) -> void:
	var sources: Array[SagaUnit] = []
	var indexes: Dictionary = {}
	var order: Array[int] = []
	for u: SagaUnit in units:
		if u.is_building or u.is_resource or u.hp <= 0.0 or u.garrisoned or not u.story_outcome.is_empty() or u.dashing(): continue
		var id := u.entity_id
		var idx: int = indexes.get(id, -1)
		if idx < 0:
			idx = sources.size()
			indexes[id] = idx
			sources.append(u)
		order.append(idx)
	# A queued death/retreat can remain in the grid until the next physics frame.
	# Preserve those neighbor entries and the original ID/active-state tests.
	for bucket in buckets.values():
		for u: SagaUnit in bucket:
			var id := u.entity_id
			if not indexes.has(id):
				indexes[id] = sources.size()
				sources.append(u)
	var count := sources.size()
	if count == 0: return
	var ids := PackedInt64Array()
	var positions := PackedVector2Array()
	var radii := PackedFloat64Array()
	var profiles: Array[String] = []
	var flags := PackedByteArray()
	var nav_x0 := PackedFloat32Array()
	var nav_y0 := PackedFloat32Array()
	# Navigation is read once per source for this call only; no callbacks or
	# terrain mutations occur before the final position writes below.
	var region := Rect2i(0,0,map.w,map.h)
	var land_ready := map.astar != null and map.astar.region.encloses(region)
	var water_ready := map.astar_water != null and map.astar_water.region.encloses(region)
	var map_cell_f := float(GameMap.CELL)
	var inv_map_cell := 1.0 / map_cell_f
	var inv_cell := 1.0 / cell_size
	var width := map.w * map_cell_f
	var height := map.h * map_cell_f
	# 所有单位仍共用陆地碰撞分组。仅查询门洞、墙角时用各自导航层。
	var boards: Array[GameMap] = []
	boards.resize(count)
	var water_nav := map.astar_water
	ids.resize(count);positions.resize(count);radii.resize(count);profiles.resize(count);flags.resize(count)
	nav_x0.resize(count);nav_y0.resize(count)
	var first_profile: String = sources[0].movement_profile
	var single_profile := true
	for i in range(count):
		var u := sources[i]
		boards[i] = map.hero_route if map.hero_route and u.map == map.hero_route else map
		ids[i] = u.entity_id
		var p := u.position
		positions[i] = p
		radii[i] = u.radius
		var prof := u.movement_profile
		profiles[i] = prof
		if single_profile and prof != first_profile:
			single_profile = false
		var st := u._state
		var moving := st == SagaUnit.ST_MOVE or st == SagaUnit.ST_AMOVE or st == SagaUnit.ST_CHASE or st == SagaUnit.ST_FOLLOW
		var phasing := u.is_worker and u._carry_kind == "gold" and (st == SagaUnit.ST_GATHER or st == SagaUnit.ST_RETURN)
		var fl := (ACTIVE if u.story_outcome.is_empty() and not u.dashing() else 0) | (MOVING if moving else 0) | (GOLD_PHASING if phasing else 0)
		if u.stance == SagaUnit.STANCE_HOLD and (st == SagaUnit.ST_IDLE or (st == SagaUnit.ST_CHASE and u._chase_intent == SagaUnit.CHASE_AUTO)):
			fl |= HOLDING
		if u.is_noncombat: fl |= NONCOMBAT
		if moving and u.is_player_marching(): fl |= MARCHING
		if u.walking_route(): fl |= WALKING
		var is_water := prof == "water"
		if (water_ready if is_water else land_ready) and p.x >= 0.0 and p.y >= 0.0 and p.x < width and p.y < height:
			var cx_m := int(p.x * inv_map_cell)
			var cy_m := int(p.y * inv_map_cell)
			var nav := water_nav if is_water else boards[i].astar
			if not nav.is_point_solid(Vector2i(cx_m, cy_m)):
				fl |= NAV_OPEN
				nav_x0[i] = float(cx_m) * map_cell_f
				nav_y0[i] = float(cy_m) * map_cell_f
		flags[i] = fl
	var profile_cells := {}
	var single_cells := {}
	var use_flat := false
	var min_gx := 0
	var max_gx := -1
	var min_gy := 0
	var max_gy := -1
	var flat_w := 0
	var flat_max := PackedInt64Array()
	var flat_arrs: Array = []
	if single_profile:
		var has_bounds := false
		for cell: Vector2i in buckets:
			if not has_bounds:
				min_gx = cell.x; max_gx = cell.x
				min_gy = cell.y; max_gy = cell.y
				has_bounds = true
			else:
				if cell.x < min_gx: min_gx = cell.x
				elif cell.x > max_gx: max_gx = cell.x
				if cell.y < min_gy: min_gy = cell.y
				elif cell.y > max_gy: max_gy = cell.y
		if has_bounds:
			flat_w = max_gx - min_gx + 1
			var flat_h := max_gy - min_gy + 1
			if flat_w <= 256 and flat_h <= 256 and flat_w * flat_h <= 8192:
				use_flat = true
				var flat_sz := flat_w * flat_h
				flat_max.resize(flat_sz)
				flat_max.fill(-1)
				flat_arrs.resize(flat_sz)
		for cell: Vector2i in buckets:
			var max_id := -1
			var arr: Array[int] = []
			for u: SagaUnit in buckets[cell]:
				var id := u.entity_id
				var idx: int = indexes[id]
				if (flags[idx] & ACTIVE) == 0: continue
				if id > max_id: max_id = id
				arr.append(idx)
			if not arr.is_empty():
				if use_flat:
					var fi := (cell.y - min_gy) * flat_w + (cell.x - min_gx)
					flat_max[fi] = max_id
					flat_arrs[fi] = arr
				else:
					single_cells[cell] = [max_id, arr]
	else:
		for cell in buckets:
			var groups := {}
			for u: SagaUnit in buckets[cell]:
				var id := u.entity_id
				var idx: int = indexes[id]
				if (flags[idx] & ACTIVE) == 0: continue
				var profile := profiles[idx]
				if not groups.has(profile): groups[profile] = [id,[]]
				var group: Array = groups[profile]
				if id > int(group[0]): group[0] = id
				group[1].append(idx)
			for profile: String in groups:
				if not profile_cells.has(profile): profile_cells[profile] = {}
				var group: Array = groups[profile]
				profile_cells[profile][cell] = [group[0],PackedInt32Array(group[1])]
	if use_flat:
		var profile := first_profile
		for ai: int in order:
			var aid := ids[ai]
			var orig_ap := positions[ai]
			var ap := orig_ap
			var a_fl := flags[ai]
			var a_open := (a_fl & NAV_OPEN) != 0
			var ax0 := nav_x0[ai]
			var ay0 := nav_y0[ai]
			var ax1 := ax0 + map_cell_f
			var ay1 := ay0 + map_cell_f
			var moving := (a_fl & MOVING) != 0
			var holding := (a_fl & HOLDING) != 0
			var marching := (a_fl & MARCHING) != 0
			var phasing := (a_fl & GOLD_PHASING) != 0
			var a_noncombat := (a_fl & NONCOMBAT) != 0
			var radius := radii[ai]
			var cx := floori(ap.x * inv_cell)
			var cy := floori(ap.y * inv_cell)
			var gy0 := maxi(cy - 1, min_gy)
			var gy1 := mini(cy + 1, max_gy)
			var gx0 := maxi(cx - 1, min_gx)
			var gx1 := mini(cx + 1, max_gx)
			if gy0 > gy1 or gx0 > gx1:
				continue
			for gy in range(gy0, gy1 + 1):
				var row := (gy - min_gy) * flat_w - min_gx
				for gx in range(gx0, gx1 + 1):
					var fi := row + gx
					if flat_max[fi] <= aid: continue
					var bucket_arr: Array[int] = flat_arrs[fi]
					for bi: int in bucket_arr:
						if ids[bi] <= aid: continue
						var b_fl := flags[bi]
						if phasing and (b_fl & GOLD_PHASING) != 0: continue
						var bp := positions[bi]
						var diff := ap - bp
						var d2 := diff.length_squared()
						var min_d := radius + radii[bi] + 2.0
						if d2 >= min_d * min_d or d2 <= 0.0001: continue
						min_d = SagaUnit.press_gap(sources[ai], sources[bi], min_d)
						if d2 >= min_d * min_d: continue
						if (a_noncombat or (b_fl & NONCOMBAT) != 0) and SagaUnit.shares_shore_escort_lane(sources[ai], sources[bi]): continue
						var distance := sqrt(d2)
						var b_moving := (b_fl & MOVING) != 0
						var b_holding := (b_fl & HOLDING) != 0
						var b_marching := (b_fl & MARCHING) != 0
						var aw := 0.5
						var bw := 0.5
						if holding != b_holding:
							aw = SagaUnit.HOLD_SEPARATION_SHARE if holding else 1.0 - SagaUnit.HOLD_SEPARATION_SHARE
							bw = 1.0 - aw
						elif moving and not b_moving:
							bw = SagaUnit.idle_separation_share(sources[bi], bp, -diff) if marching and sources[ai].faction == sources[bi].faction else 0.15
							aw = 1.0 - bw
						elif b_moving and not moving:
							aw = SagaUnit.idle_separation_share(sources[ai], ap, diff) if b_marching and sources[bi].faction == sources[ai].faction else 0.15
							bw = 1.0 - aw
						var direction := diff / distance
						if moving and b_moving and sources[ai]._march_id > 0 and sources[ai]._march_id == sources[bi]._march_id \
								and sources[ai]._state == sources[bi]._state and (sources[ai]._state == SagaUnit.ST_MOVE or sources[ai]._state == SagaUnit.ST_AMOVE):
							min_d *= 0.84
							if distance >= min_d: continue
						elif moving != b_moving and not holding and not b_holding:
							min_d = SagaUnit.march_clearance(sources[ai], sources[bi], min_d) if moving else SagaUnit.march_clearance(sources[bi], sources[ai], min_d)
							if distance >= min_d: continue
						var overlap := min_d - distance
						var next_a := ap + direction * overlap * aw
						var next_b := bp - direction * overlap * bw
						if (a_fl & WALKING) != 0 and (b_fl & WALKING) != 0 and sources[ai].faction == sources[bi].faction:
							var delta := SagaUnit.march_passing_step(sources[ai], ap, sources[bi], bp, direction, overlap, aw, boards[ai] if boards[ai] == boards[bi] else map)
							next_a += Vector2(delta.x,delta.y)
							next_b += Vector2(delta.z,delta.w)
						elif sources[ai].faction == sources[bi].faction and ((a_fl & WALKING) != 0 or sources[ai].closing_on_ally(direction)) and sources[bi].protects_position():
							next_b = bp
							next_a = SagaUnit.separation_yield_position(sources[ai], ap, sources[bi], bp, ap+direction*overlap, overlap, boards[ai], true)
						elif sources[ai].faction == sources[bi].faction and ((b_fl & WALKING) != 0 or sources[bi].closing_on_ally(-direction)) and sources[ai].protects_position():
							next_a = ap
							next_b = SagaUnit.separation_yield_position(sources[bi], bp, sources[ai], ap, bp-direction*overlap, overlap, boards[bi], true)
						elif (holding and not b_holding) or (b_marching and not moving):
							next_b = SagaUnit.separation_yield_position(sources[bi], bp, sources[ai], ap, next_b, overlap, boards[bi])
							next_a = SagaUnit.idle_door_position(sources[ai], ap, sources[bi], bp, next_a, boards[ai])
						elif (b_holding and not holding) or (marching and not b_moving):
							next_a = SagaUnit.separation_yield_position(sources[ai], ap, sources[bi], bp, next_a, overlap, boards[ai])
							next_b = SagaUnit.idle_door_position(sources[bi], bp, sources[ai], ap, next_b, boards[bi])
						# A segment contained in one open cell cannot cross a blocked edge.
						# Bounds checks against finite cell edges reject NaN/INF destinations.
						if a_open and next_a.x >= ax0 and next_a.y >= ay0 and next_a.x < ax1 and next_a.y < ay1:
							ap = next_a
						elif boards[ai]._segment_open(ap, next_a, profile):
							ap = next_a
							ax0 = float(int(ap.x * inv_map_cell)) * map_cell_f
							ay0 = float(int(ap.y * inv_map_cell)) * map_cell_f
							ax1 = ax0 + map_cell_f
							ay1 = ay0 + map_cell_f
							nav_x0[ai] = ax0
							nav_y0[ai] = ay0
						var bx0 := nav_x0[bi]
						var by0 := nav_y0[bi]
						if (b_fl & NAV_OPEN) != 0 and next_b.x >= bx0 and next_b.y >= by0 and next_b.x < bx0 + map_cell_f and next_b.y < by0 + map_cell_f:
							positions[bi] = next_b
						elif boards[bi]._segment_open(bp, next_b, profile):
							positions[bi] = next_b
							nav_x0[bi] = float(int(next_b.x * inv_map_cell)) * map_cell_f
							nav_y0[bi] = float(int(next_b.y * inv_map_cell)) * map_cell_f
			if ap != orig_ap:
				positions[ai] = ap
	else:
		for ai: int in order:
			var aid := ids[ai]
			var orig_ap := positions[ai]
			var ap := orig_ap
			var a_fl := flags[ai]
			var a_open := (a_fl & NAV_OPEN) != 0
			var ax0 := nav_x0[ai]
			var ay0 := nav_y0[ai]
			var ax1 := ax0 + map_cell_f
			var ay1 := ay0 + map_cell_f
			var profile := first_profile if single_profile else profiles[ai]
			var cells: Variant = single_cells if single_profile else profile_cells.get(profile)
			if cells == null: continue
			var moving := (a_fl & MOVING) != 0
			var holding := (a_fl & HOLDING) != 0
			var marching := (a_fl & MARCHING) != 0
			var phasing := (a_fl & GOLD_PHASING) != 0
			var a_noncombat := (a_fl & NONCOMBAT) != 0
			var radius := radii[ai]
			var cx := floori(ap.x * inv_cell)
			var cy := floori(ap.y * inv_cell)
			for gy in range(cy - 1, cy + 2):
				for gx in range(cx - 1, cx + 2):
					var bucket: Variant = cells.get(Vector2i(gx, gy))
					if bucket == null or int(bucket[0]) <= aid: continue
					for bi: int in bucket[1]:
						if ids[bi] <= aid: continue
						var b_fl := flags[bi]
						if phasing and (b_fl & GOLD_PHASING) != 0: continue
						var bp := positions[bi]
						var diff := ap - bp
						var d2 := diff.length_squared()
						var min_d := radius + radii[bi] + 2.0
						if d2 >= min_d * min_d or d2 <= 0.0001: continue
						min_d = SagaUnit.press_gap(sources[ai], sources[bi], min_d)
						if d2 >= min_d * min_d: continue
						if (a_noncombat or (b_fl & NONCOMBAT) != 0) and SagaUnit.shares_shore_escort_lane(sources[ai], sources[bi]): continue
						var distance := sqrt(d2)
						var b_moving := (b_fl & MOVING) != 0
						var b_holding := (b_fl & HOLDING) != 0
						var b_marching := (b_fl & MARCHING) != 0
						var aw := 0.5
						var bw := 0.5
						if holding != b_holding:
							aw = SagaUnit.HOLD_SEPARATION_SHARE if holding else 1.0 - SagaUnit.HOLD_SEPARATION_SHARE
							bw = 1.0 - aw
						elif moving and not b_moving:
							bw = SagaUnit.idle_separation_share(sources[bi], bp, -diff) if marching and sources[ai].faction == sources[bi].faction else 0.15
							aw = 1.0 - bw
						elif b_moving and not moving:
							aw = SagaUnit.idle_separation_share(sources[ai], ap, diff) if b_marching and sources[bi].faction == sources[ai].faction else 0.15
							bw = 1.0 - aw
						var direction := diff / distance
						if moving and b_moving and sources[ai]._march_id > 0 and sources[ai]._march_id == sources[bi]._march_id \
								and sources[ai]._state == sources[bi]._state and (sources[ai]._state == SagaUnit.ST_MOVE or sources[ai]._state == SagaUnit.ST_AMOVE):
							min_d *= 0.84
							if distance >= min_d: continue
						elif moving != b_moving and not holding and not b_holding:
							min_d = SagaUnit.march_clearance(sources[ai], sources[bi], min_d) if moving else SagaUnit.march_clearance(sources[bi], sources[ai], min_d)
							if distance >= min_d: continue
						var overlap := min_d - distance
						var next_a := ap + direction * overlap * aw
						var next_b := bp - direction * overlap * bw
						if (a_fl & WALKING) != 0 and (b_fl & WALKING) != 0 and sources[ai].faction == sources[bi].faction:
							var delta := SagaUnit.march_passing_step(sources[ai], ap, sources[bi], bp, direction, overlap, aw, boards[ai] if boards[ai] == boards[bi] else map)
							next_a += Vector2(delta.x,delta.y)
							next_b += Vector2(delta.z,delta.w)
						elif sources[ai].faction == sources[bi].faction and ((a_fl & WALKING) != 0 or sources[ai].closing_on_ally(direction)) and sources[bi].protects_position():
							next_b = bp
							next_a = SagaUnit.separation_yield_position(sources[ai], ap, sources[bi], bp, ap+direction*overlap, overlap, boards[ai], true)
						elif sources[ai].faction == sources[bi].faction and ((b_fl & WALKING) != 0 or sources[bi].closing_on_ally(-direction)) and sources[ai].protects_position():
							next_a = ap
							next_b = SagaUnit.separation_yield_position(sources[bi], bp, sources[ai], ap, bp-direction*overlap, overlap, boards[bi], true)
						elif (holding and not b_holding) or (b_marching and not moving):
							next_b = SagaUnit.separation_yield_position(sources[bi], bp, sources[ai], ap, next_b, overlap, boards[bi])
							next_a = SagaUnit.idle_door_position(sources[ai], ap, sources[bi], bp, next_a, boards[ai])
						elif (b_holding and not holding) or (marching and not b_moving):
							next_a = SagaUnit.separation_yield_position(sources[ai], ap, sources[bi], bp, next_a, overlap, boards[ai])
							next_b = SagaUnit.idle_door_position(sources[bi], bp, sources[ai], ap, next_b, boards[bi])
						if a_open and next_a.x >= ax0 and next_a.y >= ay0 and next_a.x < ax1 and next_a.y < ay1:
							ap = next_a
						elif boards[ai]._segment_open(ap, next_a, profile):
							ap = next_a
							ax0 = float(int(ap.x * inv_map_cell)) * map_cell_f
							ay0 = float(int(ap.y * inv_map_cell)) * map_cell_f
							ax1 = ax0 + map_cell_f
							ay1 = ay0 + map_cell_f
							nav_x0[ai] = ax0
							nav_y0[ai] = ay0
						var bx0 := nav_x0[bi]
						var by0 := nav_y0[bi]
						if (b_fl & NAV_OPEN) != 0 and next_b.x >= bx0 and next_b.y >= by0 and next_b.x < bx0 + map_cell_f and next_b.y < by0 + map_cell_f:
							positions[bi] = next_b
						elif boards[bi]._segment_open(bp, next_b, profile):
							positions[bi] = next_b
							nav_x0[bi] = float(int(next_b.x * inv_map_cell)) * map_cell_f
							nav_y0[bi] = float(int(next_b.y * inv_map_cell)) * map_cell_f
			if ap != orig_ap:
				positions[ai] = ap
	for i in range(count):
		var pawn:=sources[i]
		if pawn.position==positions[i]:continue
		# The same-cell optimization above is for point navigation. An ally
		# can push a shoulder into a wall without ever leaving the open cell.
		if map.clearance and profiles[i]=="land":
			pawn.position=boards[i].separate_body(pawn.position,positions[i],profiles[i],radii[i])
		else:pawn.position=positions[i]
