extends RefCounted

## 只处理整条来路在界外已经没有一个合法出生格的情况。可登陆但进攻受阻时，
## 仍然由寻路和攻城逻辑处理，不换路、不跳墙，也不因门关着而提前结算。
const Posts := preload("res://chronicle/defense/beachheads.gd")
const RETRY := .5
const CUTOFF := 30.

static func _arriving(level, b, wave: Dictionary, index: int) -> Array:
	var needed := [false, false, false]
	for group in wave.groups:
		var id := String(group[0])
		if id in Posts.TOWER_KEYS or b._defs[id].get("movement_profile", "land") != "land":
			continue
		needed[clampi(int(group[2]), 0, 2)] = true
	if level._cata_for(index) > 0:
		needed[index % 3] = true
	return needed

static func _inside(level, lane: int, cell: Vector2i) -> bool:
	match lane:
		0: return cell.y < level.Layout.RTS_TERRACE.position.y
		1: return cell.x >= level.Layout.RTS_EAST_GATE.x + GameMap.footprint_half_for(float(Defs.UNITS.stockade_gate.radius)) + 1
		2: return cell.y >= level.Layout.RTS_GATE.y + GameMap.footprint_half_for(float(Defs.UNITS.stockade_gate.radius)) + 1
	return false

static func _move_aside(level, b, lane: int) -> bool:
	var towers := []
	for u in b.units:
		if not is_instance_valid(u) or u.hp <= 0. or u.garrisoned or not u.is_building or u.faction != 1 or u.key not in Posts.TOWER_KEYS:
			continue
		var cell: Vector2i = u.get_meta("fcell", b.map.world_to_cell(u.position))
		var where := String(u.get_meta("defense_lane", ""))
		if not where.is_empty() and where != level.LANE_NAMES[lane]:
			continue
		if not _inside(level,lane,cell) or not level._on_approach(b.map,cell,"land") or not u.get_meta("footprint_blocked", false):
			continue
		towers.append(u)
	var front: Vector2 = b.map.cell_to_world(level.HALL)
	towers.sort_custom(func(a,b2):
		var da: float = front.distance_squared_to(a.position)
		var db: float = front.distance_squared_to(b2.position)
		return da < db if da != db else a.entity_id < b2.entity_id)
	for tower in towers:
		# 旧局不能删除实体重抽。保留编号、血量与原波，撤掉实心格和可见模型。
		var at: Vector2i = tower.get_meta("fcell")
		b.unregister_building_footprint(tower)
		if not b.map.is_open_cell(at):
			b.register_building_footprint(tower)
			continue
		tower._target = null
		tower.garrisoned = true
		tower.set_meta("shore_parked", true)
		level.post_orders[lane].push_front({"key":tower.key, "count":1, "wave":int(tower.get_meta("defense_wave",1))-1, "resident":tower.entity_id})
		return true
	return false

static func _short_spell(level, b, lane: int) -> bool:
	for wall in b._ice_walls:
		if float(wall.get("t", 0.)) <= 0. or float(wall.t) > 5.:
			continue
		for cell in wall.get("cells", []):
			if _inside(level,lane,cell):
				return true
	return false

static func ready(level, b, wave: Dictionary, index: int) -> bool:
	if b.time_played < level.shore_check_at:
		return false
	var ready_now := true
	var needed := _arriving(level, b, wave, index)
	for lane in 3:
		if not needed[lane]:
			continue
		var cell: Vector2i = level.landing_cell(b.map,level.GATES[lane],Vector2i.ZERO,"land")
		if cell.x >= 0 or _move_aside(level,b,lane):
			level.shore_since[lane] = -1.
			level.shore_denied[lane] = false
			continue
		if level.shore_since[lane] < 0.:
			level.shore_since[lane] = b.time_played
			b.msg(Localize.format_text("%s全线无处上岸，来军暂缓。",[level.LANE_NAMES[lane]]),3.)
		var age: float = b.time_played - level.shore_since[lane]
		# 冰墙只延长一次短暂宽限，重复施放不能把计时永久拖住。
		if age < CUTOFF or (age < CUTOFF + 5. and _short_spell(level,b,lane)):
			ready_now = false
		else:
			level.shore_denied[lane] = true
	if not ready_now:
		level.shore_check_at = b.time_played + RETRY
		return false
	level.shore_check_at = 0.
	return true

static func completed(level, b) -> void:
	for lane in 3:
		if level.shore_denied[lane]:
			b.msg(Localize.format_text("%s已封守三十秒，本路未上岸的陆军撤回。",[level.LANE_NAMES[lane]]),4.)
		level.shore_since[lane] = -1.
		level.shore_denied[lane] = false
