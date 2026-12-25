extends RefCounted

# The commander sees the published wave plan and enemies actually in sight.
# Never infer pressure from hidden attack orders or future spawn positions.
const Returns = preload("res://chronicle/defense/returns.gd")
const SIGHT := 6.5 * 32.0
const LEAD := 15.0
const DIM := Color("f5cf8485")
const NEAR := Color("ffb44e")
const HIT := Color("ff7351")
var counts := {}
var lamps := {}
var clocks := {}
var planned := {}
var centers := {}
var _next := -1
var _scale := -1.0
var _preview := []
var _roads := []
var _projection := Vector2.ZERO
var _seen := {}
var _alert := {}
var fronts := []

func setup(w) -> void:
	for lane in Returns.LANE_GATES.size():
		var key: String = Returns.LANE_GATES[lane]
		centers[key] = w.b.map.cell_to_world(w.cells[key])
		var tile: Button = w.tiles[w.TILES.find(key)]
		lamps[key] = _light(tile, "Threat")
		clocks[key] = _light(w.tiles[2], "Front" + str(lane))

func _light(tile: Button, id: String) -> ColorRect:
	var lamp := ColorRect.new()
	lamp.name = id
	lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lamp.hide()
	tile.add_child(lamp)
	return lamp

func _pressure(b) -> void:
	_seen.clear()
	counts.clear()
	for key in Returns.LANE_GATES:
		counts[key] = 0
	for key in Returns.LANE_GATES:
		for u in b.units_near(centers[key], SIGHT):
			if not is_instance_valid(u) or u.faction != 1 or u.hp <= 0.0 or u.garrisoned or u.is_resource \
					or u.is_building or u.is_worker or u.is_captive or u._invis_t > 0.0 or u.hidden_in_reeds \
					or (b.fog and not u.fog_visible) or u.story_outcome != "" \
					or _seen.has(u) or u.story_assistance_hidden():
				continue
			var nearest := ""
			var d := SIGHT * SIGHT
			for id in Returns.LANE_GATES:
				var dist: float = u.position.distance_squared_to(centers[id])
				if dist < d:
					nearest = id
					d = dist
			_seen[u] = true
			if nearest != "" and b.is_visible_world(u.position):
				counts[nearest] += 1
	_seen.clear()

func _foretell(w) -> void:
	var b = w.b
	var n: int = b.level.presence_wave() + 1
	var arriving: bool = w.marker_end > b.time_played
	planned.clear()
	fronts = []
	if arriving:
		fronts = w.last_fronts
	elif b.level._wave_t <= LEAD and n <= b.level.presence_wave_total() and b.gameplay_rng_fault().is_empty():
		var scale: float = b.enemy_count_mult()
		if n != _next or _scale != scale or _preview.is_empty():
			_next = n
			_scale = scale
			_preview = b.level.next_wave_forecast(scale)
		fronts = _preview
	for row in fronts:
		if row.groups.is_empty():
			continue
		var lane: int = b.level.LANE_NAMES.find(row.name)
		if lane >= 0 and lane < Returns.LANE_GATES.size():
			planned[Returns.LANE_GATES[lane]] = lane

func refresh(w) -> void:
	var b = w.b
	_foretell(w)
	_pressure(b)
	var clock: Button = w.tiles[2]
	_alert.clear()
	for i in Returns.LANE_GATES.size():
		var key: String = Returns.LANE_GATES[i]
		var tile: Button = w.tiles[w.TILES.find(key)]
		var lamp: ColorRect = lamps[key]
		var mark: ColorRect = clocks[key]
		var hit: bool = b.level.gate_warnings.get(key, 0.0) > b.time_played
		var count: int = counts[key]
		var active := hit or count > 0 or planned.has(key)
		_alert[key] = hit
		var color := HIT if hit else (NEAR if count > 0 else DIM)
		lamp.visible = active
		lamp.color = color
		var width := roundf(minf(tile.size.x - 18.0, 15.0 + minf(12.0, count) * 3.0))
		lamp.position = Vector2(roundf((tile.size.x - width) * 0.5), 1.0)
		lamp.size = Vector2(width, 3.0 if count > 0 or hit else 2.0)
		mark.visible = w._touch != null and not w.panel.visible and active
		mark.color = color
		mark.position = Vector2(roundf(clock.size.x * (0.32 + 0.18 * i)) - 10.0, clock.size.y - 7.0)
		mark.size = Vector2(20.0, 3.0)

func draw_roads(w, chart: Control, scale_to_map: Vector2) -> void:
	if planned.is_empty():
		return
	if _projection != scale_to_map:
		_projection = scale_to_map
		_roads.clear()
		for trail in w.b.level.Roads.TRAILS:
			var points := PackedVector2Array()
			for cell in trail:
				points.append(w.b.map.cell_to_world(Vector2i(cell)) * scale_to_map)
			var length := 0.0
			for i in points.size() - 1:
				length += points[i].distance_to(points[i + 1])
			_roads.append({"points": points, "length": length})
	var arriving: bool = w.marker_end > w.b.time_played
	for key in planned:
		var road: Dictionary = _roads[planned[key]]
		var points: PackedVector2Array = road.points
		var ink := HIT if arriving else NEAR
		var center: float = road.length * fposmod(w.b.time_played * 0.34, 1.0)
		for i in points.size() - 1:
			var a := points[i]
			var z := points[i + 1]
			var length := a.distance_to(z)
			chart.draw_dashed_line(a, z, Color(ink, 0.62 if arriving else 0.42), 1.15, 3.5)
			if center >= 0.0 and center < length and length > 0.1:
				var p := a.lerp(z, center / length)
				var d := a.direction_to(z)
				var s := d.orthogonal() * 1.9
				chart.draw_line(p - s - 2.5 * d, p, ink, 1.55, true)
				chart.draw_line(p + s - 2.5 * d, p, ink, 1.55, true)
			center -= length

func draw_pressure(w, chart: Control, key: String, p: Vector2) -> void:
	if counts.get(key, 0) <= 0 or _alert.get(key, false):
		return
	var start := -0.25 * PI if key == "east" else 0.25 * PI
	chart.draw_arc(p, 7.9 + sin(w.blink * 4.0), start, start + 0.5 * PI, 12, NEAR, 1.6, true)
