extends RefCounted
## Each emplacement, storm or orbit follows the actual row of the combat
## ledger. The ledger owns the duration. A read-only row is pinned only while
## it is alive. None of the appearance records is written back to the ledger.
const Moment = preload("res://chronicle/effects/arts/moment.gd")
const Barricade = preload("res://chronicle/effects/arts/barricade.gd")
const WALLS := ["gu_dasao_q","yu_baosi_r","li_zhong_q","xie_zhen_w"]
const Directors = preload("res://chronicle/effects/arts/directors.gd")
var live: Array[Moment] = []
var wards := {}
var walls := {}

func _match_row(rows: Array, e: Moment) -> Dictionary:
	for i in range(rows.size() - 1, -1, -1):
		var row: Dictionary = rows[i]
		if row.get("caster") == e.actor and row.get("ability_id", "") == e.id:
			return row
	return {}

func _bind(show, e: Moment, row: Dictionary) -> bool:
	if row.is_empty():
		return false
	e.link = row
	e.r = float(row.r) / 16.
	e.duration = maxf(.001, e.span)
	match e.kind:
		"ward":
			var point: Vector2 = row.pos
			e.color = row.col
			if e.id == "song_banner":
				if row.banner_kind == "loyalty":
					point += Vector2(-10., 10.)
				elif row.banner_kind == "righteous":
					point += Vector2(10., -10.)
				e.aim = point
				e.target = show.art._at(point)
				e.duration = show.list.seconds(e.id)
				return false
			if not e.id in Directors.EMPLACEMENTS:
				return false
			e.ward_id = int(row.aura_id)
			e.fx = e.fx.duplicate()
			e.fx["_last_fire_age"] = -1.
			e.aim = point
			e.target = show.art._at(point)
			wards[e.ward_id] = e
		"orbit_axes":
			e.follows = true
		"black_rain":
			e.follows = is_instance_valid(row.get("follow"))
			e.aim = row.pos
			e.target = show.art._at(row.pos)
	if e.hidden_at_start:
		e.origin = e.target
	live.append(e)
	return true

func acquire(show, e: Moment) -> bool:
	match e.kind:
		"ward":
			return _bind(show, e, _match_row(show.battle._wards, e))
		"orbit_axes":
			if e.id != "li_axes":
				return _bind(show, e, _match_row(show.battle._orbit_zones, e))
		"black_rain":
			return _bind(show, e, _match_row(show.battle._ground_dots, e))
	return false

func _restore_field(show, row: Dictionary, field: String, claimed: Dictionary) -> void:
	var id := str(row.get("ability_id", ""))
	if not show.handles(id) or id == "song_banner":
		return
	var ad: Dictionary = show.battle.ability_def(id)
	var required: String = {"WardFx":"ward", "OrbitAxesFx":"orbit_axes", "BlackRainFx":"black_rain"}[field]
	if ad.effect.get("kind") != required:
		return
	var actor = row.get("caster")
	var rank := 1
	var origin: Vector2 = row.get("pos", Vector2.ZERO)
	if is_instance_valid(actor):
		origin = actor.position
		for entry in actor.ability_slots:
			if entry.id == id:
				rank = int(entry.rank)
				break
	elif field == "OrbitAxesFx":
		return
	var point: Vector2 = row.get("pos", origin)
	var e: Moment = show.build(id, "release", actor, origin, point, rank)
	e.hidden_at_start = not is_instance_valid(actor) or not show.host.in_sight(actor)
	# No skill rank was stored on a 2D ward. Pair it with the saved visual
	# by position, time and radius to recover the precise original lifetime.
	for fx in show.battle.fx_root.get_children():
		if not fx.has_method("effect_name") or fx.effect_name() != field or claimed.has(fx.get_instance_id()):
			continue
		if absf(fx.rad - row.r) > .05 or absf(fx.t - row.t) > .21:
			continue
		if field == "OrbitAxesFx":
			# 一名武将可以同时挂几种同半径的回旋技能。连同材质色和
			# 原寿命核对，避免把另一种兵器的节点认成这一圈。
			if fx.target != actor or not fx.col.is_equal_approx(ad.color) \
					or not is_equal_approx(fx.dur, float(ad.effect.get("dur", 3.))):
				continue
		if field == "WardFx" and fx.center.distance_to(point) > .05:
			continue
		if field == "BlackRainFx" and not is_instance_valid(row.get("follow")) and fx.position.distance_to(point) > .05:
			continue
		claimed[fx.get_instance_id()] = true
		fx.set_meta("_art_signature", id)
		e.span = fx.dur
		break
	if id == "li_axes":
		# 恢复签名供旧版实体双斧使用，不重新播放离手，也不额外挂持续演出。
		return
	e.span = maxf(e.span, float(row.t))
	_bind(show, e, row)

func restore(show) -> void:
	var claimed := {}
	for w in show.battle._wards:
		_restore_field(show, w, "WardFx", claimed)
	for storm in show.battle._ground_dots:
		_restore_field(show, storm, "BlackRainFx", claimed)
	for ring in show.battle._orbit_zones:
		_restore_field(show, ring, "OrbitAxesFx", claimed)
	if not show.battle._chrono_zones.is_empty():
		_restore_zones(show)
	if show.battle.fx_root.get_child_count() > 0:
		_restore_echoes(show)

func _restore_echoes(show) -> void:
	# 存档只记原有的颜色、半径、年龄和先后顺序。读档只补材质来源，
	# 不重放起手和伤害，也不改变命中时已记录的 visible。
	var river: Dictionary = show.battle.ability_def("li_jun_r")
	var monk: Dictionary = show.battle.ability_def("lu_zhishen_r")
	if not river.has_all(["radius","color"]) or not monk.has_all(["radius","color"]):return
	var distinct: bool = not is_equal_approx(float(river.radius), float(monk.radius))
	var source := ""
	var time_left := -1.
	for fx in show.battle.fx_root.get_children():
		if not fx.has_method("effect_name") or fx.effect_name() != "EchoSlamFx":continue
		# 70803 及以前两招都用土色。原战斗依次添加主圈、该次命中的 48 半径小圈。
		# 旧小圈只能跟随同一时刻、最近一组半径明确的主圈。
		if not is_equal_approx(fx.rad, 48.):
			source = ""
			time_left = fx.t
			if distinct:
				if is_equal_approx(fx.rad, float(river.radius)):source = "li_jun_r"
				elif is_equal_approx(fx.rad, float(monk.radius)):source = "lu_zhishen_r"
		var id := ""
		if fx.col.is_equal_approx(river.color) and not fx.col.is_equal_approx(monk.color):
			id = "li_jun_r"
		elif fx.col.is_equal_approx(monk.color):
			id = source if is_equal_approx(fx.t, time_left) else ""
		if not id.is_empty() and not fx.has_meta("_art_signature"):
			fx.set_meta("_art_signature", id)

func track_wall(show, fx) -> bool:
	var id := str(fx.get_meta("_art_signature", ""))
	if id.is_empty():
		# Old checkpoints record the wall clock, geometry and colour.
		# Matching both lifetime and tint keeps the two blue walls distinct.
		for key in WALLS:
			var data: Dictionary = show.battle.ability_def(key)
			if show.handles(key) and data.has("color") and data.color.is_equal_approx(fx.col) and is_equal_approx(float(data.effect.get("dur", 0.)), fx.dur):
				if not id.is_empty():
					return false
				id = key
	if id not in WALLS:
		return false
	fx.set_meta("_art_signature", id)
	walls[fx.get_instance_id()] = [fx,id]
	return true

func _restore_zones(show) -> void:
	for fx in show.battle.fx_root.get_children():
		if not fx.has_method("effect_name") or fx.effect_name() != "ChronoFx":
			continue
		var match_id := ""
		for id in ["wu_yong_r","zhang_heng_r","zheng_tianshou_r","sun_erniang_r"]:
			var data: Dictionary = show.battle.ability_def(id)
			if data.is_empty() or not show.handles(id):
				continue
			var eff: Dictionary = data.get("effect", {})
			# The old save has a float radius, the authored ranks can be ints.
			# Variant array membership is type sensitive, especially after load.
			var same_radius := false
			for rank_radius in eff.get("radius_ranks", []):
				if is_equal_approx(fx.rad, float(rank_radius)):
					same_radius = true
					break
			if same_radius and data.color.is_equal_approx(fx.col) and is_equal_approx(fx.dur, float(eff.get("dur", .0))):
				if not match_id.is_empty():
					match_id = ""
					break
				match_id = id
		if not match_id.is_empty():
			fx.set_meta("_art_signature", match_id)

func pulse(show, p: Vector2, data: Dictionary) -> void:
	var row: Dictionary = data.ward
	var rune: Moment = wards.get(int(row.aura_id))
	if rune == null:
		return
	if is_instance_valid(data.get("beam")):
		show._replace(data.beam)
	if not show.host.seen(p):
		return
	var target = data.get("target")
	var endpoint: Vector2 = p
	if is_instance_valid(target):
		if not show.visible_mark(target, target.position):
			return
		endpoint = target.position
		rune.orient(endpoint - p)
	var e: Moment = show.build(rune.id, "fire", rune.actor, p, endpoint, rune.rank, data)
	e.duration = .3
	e.color = row.col
	e.r = rune.r
	if data.has("contacts") and e.sight_points.is_empty():
		return
	rune.fx["_last_fire_age"] = rune.duration - float(row.t)
	show.pending.append(e)

func replaces_orbit(fx) -> bool:
	if not is_instance_valid(fx.target):
		return false
	var id := str(fx.get_meta("_art_signature", ""))
	for e in live:
		if e.kind == "orbit_axes" and e.id == id and e.actor == fx.target and absf(e.r * 16. - fx.rad) < .01:
			return true
	return false

func tick(show, ahead: float) -> void:
	if not walls.is_empty():
		for key in walls.keys():
			var fx = walls[key][0]
			if is_instance_valid(fx) and not fx.is_queued_for_deletion():
				Barricade.draw(show.v, show.art, fx, walls[key][1])
			else:
				walls.erase(key)
	for i in range(live.size() - 1, -1, -1):
		var e := live[i]
		var left := float(e.link.get("t", .0))
		var alive: bool = is_instance_valid(e.actor) and e.actor.hp > 0.
		if left <= 0. or (e.kind == "orbit_axes" and not alive):
			if e.ward_id >= 0:
				wards.erase(e.ward_id)
			live.remove_at(i)
			continue
		var here: Vector2 = e.aim
		if e.kind == "black_rain":
			# Rain remains damaging on the last valid tile after its owner
			# dies. It may start following the owner again on resurrection.
			here = e.link.pos
		elif e.follows:
			here = e.actor.position + e.link.get("shift",Vector2.ZERO)
		if not show.host.seen(here):
			continue
		# 和地面圈共用显形条件。跟随型黑雨失去施法者后仍留在最后一次判定处。
		if e.follows and alive and not show.art.Area.follower_visible(show.host, e.actor):
			continue
		var base: Vector3 = show.art._at(here) if e.follows else e.target
		var top := base
		var reach := float(e.link.r)/16. if e.kind=="orbit_axes" else e.r
		if e.kind=="orbit_axes":e.r=reach
		# 两类火雨的烟尾在落点上方偏向来路，镜头外的地面仍可能向画面中落箭。
		if e.id == "meng_kang_r":
			top += (Vector3.UP - e.dir * .39) * 12.5
			reach += .9
		elif e.id == "yue_he_r":
			top += (Vector3.UP - e.dir * .58 - e.side * .12) * 10.5
		if not show.stage.eye.contains_effect(base, top, reach, 104., 5.5 if e.id == "li_yun_r" else 3.5):
			continue
		e.age = clampf(e.duration - left + ahead, .0, e.duration)
		if e.follows:
			e.target = base
		var visible: bool = is_instance_valid(e.actor) and show.host.in_sight(e.actor)
		var foot: Vector3 = e.target
		if visible and not e.follows:
			foot = show.art._at(e.actor.position)
		show.sample(e, foot, visible)
		show.paint(e)
