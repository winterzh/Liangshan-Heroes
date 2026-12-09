extends RefCounted
## Snapshot a complete synchronous pass over 64-320 densely grouped movers.
## Sparse/small groups and phased crowds use Battle's direct loop. Buffers are local so
## PackedArray updates do not keep a second property-held copy alive.
const ACTIVE := 1
const MOVING := 2
const GOLD_PHASING := 4
const NAV_OPEN := 8  # Current position stays in open navigation during this synchronous solve.
const HOLDING := 16
const NONCOMBAT := 32

static func solve(units: Array, buckets: Dictionary, map: GameMap, cell_size: float) -> void:
	var sources: Array[Unit] = []
	var indexes: Dictionary = {}
	var order: Array[int] = []
	for u: Unit in units:
		if u.is_building or u.is_resource or u.hp <= 0.0 or u.garrisoned or not u.story_outcome.is_empty(): continue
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
		for u: Unit in bucket:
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
	var land_nav := map.astar
	var water_nav := map.astar_water
	ids.resize(count);positions.resize(count);radii.resize(count);profiles.resize(count);flags.resize(count)
	nav_x0.resize(count);nav_y0.resize(count)
	var first_profile: String = sources[0].movement_profile
	var single_profile := true
	for i in range(count):
		var u := sources[i]
		ids[i] = u.entity_id
		var p := u.position
		positions[i] = p
		radii[i] = u.radius
		var prof := u.movement_profile
		profiles[i] = prof
		if single_profile and prof != first_profile:
			single_profile = false
		var st := u._state
		var moving := st == Unit.ST_MOVE or st == Unit.ST_AMOVE or st == Unit.ST_CHASE
		var phasing := u.is_worker and u._carry_kind == "gold" and (st == Unit.ST_GATHER or st == Unit.ST_RETURN)
		var fl := (ACTIVE if u.story_outcome.is_empty() else 0) | (MOVING if moving else 0) | (GOLD_PHASING if phasing else 0)
		if u.stance == Unit.STANCE_HOLD and (st == Unit.ST_IDLE or (st == Unit.ST_CHASE and u._chase_intent == Unit.CHASE_AUTO)):
			fl |= HOLDING
		if u.is_noncombat: fl |= NONCOMBAT
		var is_water := prof == "water"
		if (water_ready if is_water else land_ready) and p.x >= 0.0 and p.y >= 0.0 and p.x < width and p.y < height:
			var cx_m := int(p.x * inv_map_cell)
			var cy_m := int(p.y * inv_map_cell)
			var nav := water_nav if is_water else land_nav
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
			for u: Unit in buckets[cell]:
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
			for u: Unit in buckets[cell]:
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
						if (a_noncombat or (b_fl & NONCOMBAT) != 0) and Unit.shares_shore_escort_lane(sources[ai], sources[bi]): continue
						var distance := sqrt(d2)
						var b_moving := (b_fl & MOVING) != 0
						var b_holding := (b_fl & HOLDING) != 0
						var aw := 0.5
						var bw := 0.5
						if holding != b_holding:
							aw = Unit.HOLD_SEPARATION_SHARE if holding else 1.0 - Unit.HOLD_SEPARATION_SHARE
							bw = 1.0 - aw
						elif moving and not b_moving:
							aw = 0.85; bw = 0.15
						elif b_moving and not moving:
							aw = 0.15; bw = 0.85
						var direction := diff / distance
						var overlap := min_d - distance
						var next_a := ap + direction * overlap * aw
						var next_b := bp - direction * overlap * bw
						if holding and not b_holding:
							next_b = Unit.separation_yield_position(sources[bi], bp, sources[ai], ap, next_b, overlap, map)
						elif b_holding and not holding:
							next_a = Unit.separation_yield_position(sources[ai], ap, sources[bi], bp, next_a, overlap, map)
						# A segment contained in one open cell cannot cross a blocked edge.
						# Bounds checks against finite cell edges reject NaN/INF destinations.
						if a_open and next_a.x >= ax0 and next_a.y >= ay0 and next_a.x < ax1 and next_a.y < ay1:
							ap = next_a
						elif map._segment_open(ap, next_a, profile):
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
						elif map._segment_open(bp, next_b, profile):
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
						if (a_noncombat or (b_fl & NONCOMBAT) != 0) and Unit.shares_shore_escort_lane(sources[ai], sources[bi]): continue
						var distance := sqrt(d2)
						var b_moving := (b_fl & MOVING) != 0
						var b_holding := (b_fl & HOLDING) != 0
						var aw := 0.5
						var bw := 0.5
						if holding != b_holding:
							aw = Unit.HOLD_SEPARATION_SHARE if holding else 1.0 - Unit.HOLD_SEPARATION_SHARE
							bw = 1.0 - aw
						elif moving and not b_moving:
							aw = 0.85; bw = 0.15
						elif b_moving and not moving:
							aw = 0.15; bw = 0.85
						var direction := diff / distance
						var overlap := min_d - distance
						var next_a := ap + direction * overlap * aw
						var next_b := bp - direction * overlap * bw
						if holding and not b_holding:
							next_b = Unit.separation_yield_position(sources[bi], bp, sources[ai], ap, next_b, overlap, map)
						elif b_holding and not holding:
							next_a = Unit.separation_yield_position(sources[ai], ap, sources[bi], bp, next_a, overlap, map)
						if a_open and next_a.x >= ax0 and next_a.y >= ay0 and next_a.x < ax1 and next_a.y < ay1:
							ap = next_a
						elif map._segment_open(ap, next_a, profile):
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
						elif map._segment_open(bp, next_b, profile):
							positions[bi] = next_b
							nav_x0[bi] = float(int(next_b.x * inv_map_cell)) * map_cell_f
							nav_y0[bi] = float(int(next_b.y * inv_map_cell)) * map_cell_f
			if ap != orig_ap:
				positions[ai] = ap
	for i in range(count):
		if sources[i].position != positions[i]: sources[i].position = positions[i]
