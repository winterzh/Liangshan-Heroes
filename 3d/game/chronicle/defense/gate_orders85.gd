extends RefCounted

# A command is addressed to a gate, never to the unit under the HUD.
# Rebuild the party at click time. A stale report must not redirect a worker
# after the last hero dies, or pay any cost for an unavailable route.
const Returns = preload("res://chronicle/defense/returns.gd")
enum Kind { NONE, HEROES, REPAIR }

static func _party(b) -> Array:
	var heroes := []
	var workers := []
	for u in b._selected_movers():
		if u.faction != 0 or u.is_captive or u.is_resource or u.movement_profile != "land" \
				or u.is_queued_for_deletion() or u.story_assistance_hidden():
			continue
		if u.is_hero:
			heroes.append(u)
		elif u.is_worker:
			workers.append(u)
	return heroes if not heroes.is_empty() else workers

static func kind(b) -> int:
	if not b.map.has_meta("three_roads") or b.selection.is_empty() or b.is_armed():
		return Kind.NONE
	var party := _party(b)
	return Kind.NONE if party.is_empty() else (Kind.HEROES if party[0].is_hero else Kind.REPAIR)

static func _positions(b, party: Array, cell: Vector2i, key: String, inward: bool) -> Array:
	var axis := Vector2i.RIGHT if key == "east" else Vector2i.DOWN
	var side := Vector2i(1 - axis.x, 1 - axis.y)
	var way := -1 if inward else 1
	var nav = party[0].map
	var slots := []
	var radius := 0.0
	for hero in party:
		radius = maxf(radius, hero.radius)
	# Keep the arch and its approaches free for the next order. Take the
	# centre of the road first and fan out perpendicular to the gate.
	for depth in [4, 5, 3, 6, 7, 8]:
		for spread in [0, -1, 1, -2, 2, -3, 3]:
			var slot: Vector2i = cell + axis * (way * depth) + side * spread
			if not nav.is_open_cell(slot, "land"):
				continue
			var p: Vector2 = nav.cell_to_world(slot)
			if not nav.body_open(p, p, "land", radius):
				continue
			var blocked := false
			for other in slots:
				if p.distance_squared_to(other) < 4.0 * radius * radius:
					blocked = true
					break
			if blocked:
				continue
			# Do not rally inside a closed construction pocket. Prefer the road
			# but allow approach from either side when the gate has fallen.
			if nav.find_path(b.map.cell_to_world(cell), p, 0, "land").is_empty():
				continue
			slots.append(p)
			if slots.size() == party.size():
				party.sort_custom(func(a, d): return Vector2(side).dot(a.position) < Vector2(side).dot(d.position))
				slots.sort_custom(func(a, d): return Vector2(side).dot(a) < Vector2(side).dot(d))
				return slots
	return []

static func dispatch(b, key: String, inward: bool, queued: bool, expected: int = Kind.NONE) -> Dictionary:
	if b.phase != b.Phase.FIGHT or b.sealed or b.get_tree().paused or b._run_capture_input_closed() \
			or not b._gameplay_rng_issue.is_empty() or not b.map.has_meta("three_roads") or b.is_armed() \
			or key not in Returns.LANE_GATES:
		return {}
	var party := _party(b)
	if party.is_empty():
		return {}
	var mode: int = Kind.HEROES if party[0].is_hero else Kind.REPAIR
	if expected != Kind.NONE and expected != mode:
		return {}
	var cell = b.map.stockade_sites.find_key(key)
	if cell == null:
		return {}
	var point: Vector2 = b.map.cell_to_world(cell)
	if mode == Kind.REPAIR:
		var gate = Returns.defenses(b).get(key)
		if not is_instance_valid(gate) or gate.hp <= 0.0 or gate.is_constructing:
			b.hud.show_order_hint(Localize.text("寨门已失守"), 1.2)
			return {}
		if gate.hp >= gate.max_hp:
			b.hud.show_order_hint(Localize.format_text("%s 完好无损，无需修缮", gate.display_name), 1.2)
			return {}
		b._stamp_manual(party, queued)
		for worker in party:
			worker.order_repair(gate, queued)
		b.hud.show_order_hint(Localize.format_text("工人前去修缮 %s", gate.display_name), 1.3)
		b._mark_order(b.to_screen(point), "repair")
		b._order_sound(queued)
		return {"mode": mode, "count": party.size(), "cell": cell}
	var slots := _positions(b, party, cell, key, inward)
	if slots.is_empty():
		b.hud.show_order_hint(Localize.text("关前无处列阵"), 1.4)
		return {}
	b._stamp_manual(party, queued)
	var cap: float = b._group_speed_cap(party)
	var token: int = b._next_order_token() if party.size() > 1 else 0
	for i in party.size():
		if inward:
			party[i].order_move(slots[i], queued, cap, token)
		else:
			party[i].order_amove(slots[i], queued, cap, token)
	var landing: Vector2 = slots[slots.size() / 2]
	b._mark_order(b.to_screen(landing), "move" if inward else "amove")
	b._order_sound(queued, "order" if inward else "attack_order")
	var label: String = Localize.text(Returns.NAMES[Returns.IDS.find(key)])
	b.hud.show_order_hint("%s  ·  %s  ×%d" % [label, Localize.text("回防" if inward else "出关"), party.size()], 1.3)
	return {"mode": mode, "count": party.size(), "cell": b.map.world_to_cell(landing), "slots": slots}
