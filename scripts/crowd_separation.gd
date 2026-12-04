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
		if not indexes.has(id):
			indexes[id] = sources.size()
			sources.append(u)
		order.append(indexes[id])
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
	var nav_rects: Array[Rect2] = []
	nav_rects.resize(count)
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
	var cell_size_vec := Vector2(map_cell_f, map_cell_f)
	ids.resize(count);positions.resize(count);radii.resize(count);profiles.resize(count);flags.resize(count)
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
		if u.is_holding_ground(): fl |= HOLDING
		if u.is_noncombat: fl |= NONCOMBAT
		if (water_ready if prof == "water" else land_ready) and p.x >= 0.0 and p.y >= 0.0 and p.x < width and p.y < height:
			var cell := Vector2i(int(p.x * inv_map_cell), int(p.y * inv_map_cell))
			var nav := map.astar_water if prof == "water" else map.astar
			if not nav.is_point_solid(cell):
				fl |= NAV_OPEN
				nav_rects[i] = Rect2(Vector2(cell) * map_cell_f, cell_size_vec)
		flags[i] = fl
	var profile_cells := {}
	var single_cells := {}
	if single_profile:
		for cell in buckets:
			var max_id := -1
			var arr: Array[int] = []
			for u: Unit in buckets[cell]:
				var id := u.entity_id
				var idx: int = indexes[id]
				if (flags[idx] & ACTIVE) == 0: continue
				if id > max_id: max_id = id
				arr.append(idx)
			if not arr.is_empty():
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
	for ai: int in order:
		var aid := ids[ai]
		var ap := positions[ai]
		var a_nav := nav_rects[ai]
		var a_fl := flags[ai]
		var a_open := (a_fl & NAV_OPEN) != 0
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
		for gy in range(cy-1,cy+2):
			for gx in range(cx-1,cx+2):
				var bucket: Variant = cells.get(Vector2i(gx,gy))
				if bucket == null or int(bucket[0]) <= aid: continue
				for bi: int in bucket[1]:
					if ids[bi] <= aid: continue
					var b_fl := flags[bi]
					if phasing and (b_fl & GOLD_PHASING) != 0: continue
					var bp := positions[bi]
					var diff := ap-bp
					var d2 := diff.length_squared()
					var min_d := radius+radii[bi]+2.0
					if d2 >= min_d*min_d or d2 <= 0.0001: continue
					if (a_noncombat or (b_fl & NONCOMBAT) != 0) and Unit.shares_shore_escort_lane(sources[ai],sources[bi]): continue
					var distance := sqrt(d2)
					var b_moving := (b_fl & MOVING) != 0
					var b_holding := (b_fl & HOLDING) != 0
					var aw := 0.5
					var bw := 0.5
					if holding != b_holding:
						aw = Unit.HOLD_SEPARATION_SHARE if holding else 1.0 - Unit.HOLD_SEPARATION_SHARE
						bw = 1.0 - aw
					elif moving and not b_moving:
						aw=0.85;bw=0.15
					elif b_moving and not moving:
						aw=0.15;bw=0.85
					var direction := diff/distance
					var overlap := min_d-distance
					var next_a := ap+direction*overlap*aw
					var next_b := bp-direction*overlap*bw
					if holding and not b_holding:
						next_b = Unit.separation_yield_position(sources[bi],bp,sources[ai],ap,next_b,overlap,map)
					elif b_holding and not holding:
						next_a = Unit.separation_yield_position(sources[ai],ap,sources[bi],bp,next_a,overlap,map)
					# A segment contained in one open cell cannot cross a blocked edge.
					# Reject nonfinite destinations before Rect2.has_point.
					if a_open and next_a.is_finite() and a_nav.has_point(next_a):
						ap=next_a
					elif map._segment_open(ap,next_a,profile):
						ap=next_a
						a_nav=Rect2(Vector2(int(ap.x * inv_map_cell), int(ap.y * inv_map_cell)) * map_cell_f, cell_size_vec)
					var b_nav: Rect2 = nav_rects[bi]
					if (b_fl & NAV_OPEN) != 0 and next_b.is_finite() and b_nav.has_point(next_b):
						positions[bi]=next_b
					elif map._segment_open(bp,next_b,profile):
						positions[bi]=next_b
						nav_rects[bi]=Rect2(Vector2(int(next_b.x * inv_map_cell), int(next_b.y * inv_map_cell)) * map_cell_f, cell_size_vec)
		positions[ai]=ap
		nav_rects[ai]=a_nav
	for i in range(count):
		if sources[i].position != positions[i]: sources[i].position=positions[i]
