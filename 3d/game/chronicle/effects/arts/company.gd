extends RefCounted
## Character-specific real-time artwork. This object is attached to ONE stage,
## never saved on units. Geometry comes exclusively from accepted orders,
## active battle records and confirmed contacts, including passive triggers.
signal add_fittings(brushes)
const Moment = preload("res://chronicle/effects/arts/moment.gd")
const Directors = preload("res://chronicle/effects/arts/directors.gd")
const Brushes = preload("res://chronicle/effects/arts/brushes.gd")
const Contact=preload("res://chronicle/effects/arts/impact84.gd")
const Flights = preload("res://chronicle/effects/arts/ballistics.gd")
const Ground = preload("res://chronicle/effects/arts/lasting.gd")
const Lighting = preload("res://chronicle/effects/arts/lanterns.gd")
const DASH_SPEED := SagaUnit.CHARGE_SPEED
const TEMPLATES := ["AbilityProjectileFx","AbilityBeamFx","AbilitySweepFx","AbilityImpactFx",
	"AmpCastFx","StompFx","SilenceFx","WhirlFx","IronStaffSweepFx","WaterSplashFx",
	"SlashArcFx","SpearSweepFx","ShadowWaveFx","SplitMirrorFx","BloodFx","LightningFx",
	"StoneFx","ArrowShotFx","ArmorCrackFx","PinFx","BlinkShotFx"]
# 旧关卡的单招和早期四招表。不能用本关改挂后的槽位反查武将原有动作。
const OLD_ROLES := {
	"lin_charge":"lin_chong", "lin_storm":"lin_chong", "lin_drill":"lin_chong",
	"hua_eye":"hua_rong", "li_whirl":"li_kui", "li_rage":"li_kui",
}
# 这些签名节点由招式本身生成，换将时只保留该节点，不放行同批的通用模板。
const OLD_NODES := {
	"hua_blink":"BlinkShotFx", "hua_shot":"ArrowShotFx", "gongsun_thunder":"LightningFx",
	"wu_kick":"SlashArcFx", "lin_storm":"StompFx", "li_berserk":"StompFx",
	"li_whirl":"WhirlFx", "li_rage":"BloodFx",
}
var impacts := {}
var ignitions:=[]
var art
var host
var battle: SagaBattle
var stage
var list := Directors.new()
var v := Brushes.new()
var flights := Flights.new()
var ground := Ground.new()
var residue := preload("res://chronicle/effects/arts/residue.gd").new()
var lamps := Lighting.new()
var overlap := preload("res://chronicle/effects/arts/overlap.gd").new()
var siphon := preload("res://chronicle/effects/arts/siphon.gd").new()
var tempered := preload("res://chronicle/effects/arts/tempered.gd").new()
var plates := preload("res://chronicle/effects/arts/plates.gd").new()
var conditions := preload("res://chronicle/effects/arts/conditions.gd").new()
var visages := preload("res://chronicle/effects/arts/visages.gd").new()
var pending: Array[Moment] = []
var casting: Dictionary = {}
var _serials: Dictionary = {}
var displayed := 0

# 只记录当前演出这一段。余程属于模拟层，换位、拉拽和进雾都不重新发招。
class DashPath:
	var left: float
	var resume := .0
	var landed_tick := -1
	var shifted_tick := -1

var _dash_paths := {}
var _dash_feet := {}

func setup(owner_fx) -> void:
	art = owner_fx
	host = art.host
	stage = art.stage
	battle = art.battle
	v.setup(art)
	lamps.setup(art)
	plates.setup(self)
	conditions.setup(self)
	battle.art_event.connect(_event)
	ground.restore(self)
	residue.restore(self)
	for unit in battle.units:
		_restore_dash(unit)
	for row: Dictionary in battle._channels:
		var actor = row.get("caster")
		var id := str(row.eff.get("_ability_id", ""))
		if not is_instance_valid(actor) or actor._channel_t <= .0 or not handles(id):
			continue
		var channel := build(id, "release", actor, actor.position, row.center, int(row.rank), {"effect":row.eff,"radius":row.r})
		channel.duration = channel.span
		channel.age = maxf(.0, channel.span - actor._channel_t)
		channel.elapsed_from -= channel.age
		channel.fx = channel.fx.duplicate()
		channel.fx["_last_fire_age"] = channel.age - maxf(.0, row.tick - row.tick_t)
		pending.append(channel)
	for row: Dictionary in battle._pending_casts:
		var unit = row.get("caster")
		var slot := int(row.get("slot", -1))
		if not is_instance_valid(unit) or slot < 0 or slot >= unit.ability_slots.size():
			continue
		if unit._cast_serial != row.serial or unit.hp <= 0.:
			continue
		notice("windup", unit, unit.position, {
			"id":unit.ability_slots[slot].id, "slot":slot, "target":row.lp,
			"duration":unit._cast_dur, "serial":row.serial, "target_unit":row.get("tgt")})

# 按余程恢复冲刺，既不重放抬手也不补发命中。剧情冲撞另有已锁定的预警起终点。
func _restore_dash(unit: SagaUnit) -> void:
	if not is_instance_valid(unit) or unit.hp <= 0. or (unit._charge_t <= 0. and unit._charge_dash <= 0.):
		return
	var id := unit._charge_ability_id
	if id == "mengzhou_menshen_rush" or (id.is_empty() and unit.key == "jiang_menshen"):
		# 蒋门神在预警结束时才发一次 charge_boss，途中读档不会再次经过该事件。
		var level = battle.level
		if not unit.dashing() or not is_instance_valid(level) or level.get("charge_running") != true or level.get("menshen") != unit:
			return
		var start: Vector2 = level.rush_from
		var finish: Vector2 = level.rush_end
		var distance_px := start.distance_to(finish)
		if distance_px <= .01:
			return
		var run := _dash_time(unit, distance_px)
		var age := clampf(run - unit._charge_dash, .0, run)
		boss("mengzhou_menshen_rush", unit, start, finish, unit._charge_width, age)
		return
	if id.is_empty() or not handles(id):
		return
	var ad: Dictionary = battle._scaled_ability(battle.ability_def(id), battle._hero_rb(unit), 1.)
	var fx: Dictionary = ad.effect
	if fx.get("kind") != "charge":
		return
	var rank := 1
	for slot in unit.ability_slots:
		if slot.id == id:
			rank = maxi(1, int(slot.rank))
			break
	var distance := _dash_time(unit, float(fx.get("dist", 200.))) * DASH_SPEED
	var walked := clampf(distance - unit._charge_dash * DASH_SPEED, .0, distance)
	var origin := unit.position - unit._charge_dir * walked
	var e := build(id, "release", unit, origin, origin + unit._charge_dir * distance,
		rank, {"effect":fx, "radius":ad.get("radius", 0.)})
	e.hidden_at_start = not host.in_sight(unit)
	_start_dash(e)
	var path: DashPath = _dash_paths[e]
	# 旧战局只存方向、脚点及余程。理论起点仍用于核对计时，不能凭它补全一条
	# 可能曾经换位、转入暗区或穿过墙体的路线。
	path.resume = walked / 16.
	e.dash_unseen = e.hidden_at_start or not host.seen(unit.position)
	# 旧存档尚无模板可见性标记。仅匹配本次冲锋的起点、方向、年龄和 dash 类型。
	for beam in battle.fx_root.get_children():
		if not beam.has_method("effect_name") or beam.effect_name() != "AbilityBeamFx" or not beam.dash:
			continue
		if beam.start_w.distance_squared_to(origin) > .01 or absf((beam.dur - beam.t) - e.age) > .072:
			continue
		if beam.start_w.is_equal_approx(beam.end_w) or beam.start_w.direction_to(beam.end_w).dot(unit._charge_dir) > .999:
			_replace(beam)
	pending.append(e)

func _dash_time(unit: SagaUnit, distance: float) -> float:
	return maxf(.0 if unit._uses_defense_rules() else .18, distance / DASH_SPEED)

func _start_dash(e: Moment) -> void:
	var unit := e.actor
	var run := _dash_time(unit, e.len * 16.)
	e.len = run * DASH_SPEED / 16.
	e.width = unit._charge_width / 16.
	e.end = v.ground(e.origin + e.dir * e.len)
	e.span = maxf(.0, float(e.fx.get("windup", 1.))) + run
	e.duration = e.span + clampf(e.duration - e.span, .06, .35)
	e.age = clampf(e.span - unit._charge_t - unit._charge_dash, .0, e.span)
	e.elapsed_from = battle.effect_clock - e.age
	_open_path(e)

func _open_path(e: Moment) -> void:
	var path := DashPath.new()
	path.left = e.actor._charge_dash * DASH_SPEED / 16.
	_dash_paths[e] = path
	e.dash_unseen = e.hidden_at_start or not host.seen(e.planar(e.origin))

func _trim_path(e: Moment, foot: Vector3, remaining: float) -> void:
	e.lost_trail += e.len - remaining
	e.len = remaining
	e.origin = foot
	var p := e.planar(foot)
	e.seed = fposmod(float(e.id.hash() % 1021) * .000979432 + e.rank * .2279 + p.x * .0132 + p.y * .0733, 1.)

func _check_path(e: Moment, path: DashPath, running: bool) -> void:
	var unit := e.actor
	var remaining := unit._charge_dash * DASH_SPEED / 16.
	var delta := unit.position - e.planar(e.origin)
	var along := delta.dot(unit._charge_dir) / 16.
	# 连续冲锋的实际脚点加余程恒等于本段终点。最后一步撞墙可少走，但
	# 不会倒退、横移或越过原终点。允许一个显示帧跨过多个物理步。
	var changed := absf(delta.cross(unit._charge_dir)) > .32 or along > e.len + .02
	if running:
		changed = changed or absf(along + remaining - e.len) > .02
	else:
		changed = changed or along < e.len - path.left - .02
	if changed:
		if not running:
			var step := clampf(unit.motion_step.dot(unit._charge_dir) / 16., .0, path.left)
			remaining = path.left - step
		_trim_path(e, art._at(unit.position), remaining)
		e.end = v.ground(e.origin + e.dir * e.len)
		e.target = e.end
		path.resume = .0
		path.shifted_tick = battle._ai_tick_frame
	path.left = remaining

func _track_dash(e: Moment, ahead: float, path: DashPath) -> bool:
	var unit := e.actor
	if not is_instance_valid(unit) or unit.hp <= .0:
		return false
	var boss_run := e.kind == "boss"
	if unit._charge_ability_id != e.id and not (boss_run and unit._charge_ability_id.is_empty()):
		return false
	var running := unit._charge_t > .0 or unit._charge_dash > .0
	if e.landed:
		return not running
	_check_path(e, path, running)
	if running:
		if boss_run: return true
		# 以模拟层的计时器为准。硬控停步时，冲锋尾迹也不抢先走到终点。
		var elapsed := clampf(e.span - unit._charge_t - unit._charge_dash, .0, e.span)
		e.elapsed_from = battle.effect_clock - elapsed
		e.age = minf(e.span, elapsed + ahead)
	else:
		# 撞墙也按实际止步点收势。接下来转身、走动不拖走残留的尘土。
		e.landed = true
		path.landed_tick = battle._ai_tick_frame
		e.fixed_pos = art._at(unit.position)
		e.end = e.fixed_pos
		var actual := clampf((e.end - e.origin).dot(e.dir), .0, e.len)
		var missed := (e.len - actual) * 16. / DASH_SPEED
		e.len = actual
		if boss_run: return true
		e.span = maxf(.0, e.span - missed)
		e.duration -= missed
		e.target = e.fixed_pos
		e.elapsed_from = battle.effect_clock - e.span
		e.age = e.span + ahead
	return true

func warmup(room: SubViewport, focus: Vector3) -> void:
	v.warmup(room, focus)
	plates.warmup(room, focus)
	conditions.warmup(room, focus)
	residue.warmup(art, room, focus)

func handles(id: String) -> bool:
	return list.handles(id, battle.ability_def(id))

func native_pair(hero: String, id: String) -> bool:
	if hero not in Directors.SIX:
		return false
	var native: Dictionary = Defs.UNITS[hero]
	return id in native.abilities or id == native.ability or OLD_ROLES.get(id) == hero

func _replace(fx: Node2D) -> void:
	# 元数据不入档。把旧模板的隐藏状态也写回节点，防止读档时再次绘制直线。
	fx.set_meta("_art_replaced", true)
	fx.hide()

func _event(key: String, p: Vector2, data: Dictionary) -> void:
	if stage.released:
		return
	match key:
		"siphon":
			siphon.contact(self, data)
		"tempered":
			tempered.strike(self, data)
		"guard_set":
			plates.granted(data.unit)
		"guard_hit":
			plates.struck(self, data)
		"charge_boss":
			boss("mengzhou_menshen_rush", data.caster, p, data.target, float(data.width))
		"contact":
			flights.contact(self, data.shot, p, data.unit)
		"ward":
			ground.pulse(self, p, data)
		"trait":
			var actor = data.get("caster")
			if is_instance_valid(actor):
				notice(key, actor, p, data)
		"ownership":
			# 2D cues are still created and timed by the original simulator.
			# Mark only nodes born from this individual resolution. Metadata
			# starting with '_' never enters the checkpoint serializer.
			var id: String = data.id
			if not handles(id):
				return
			var keep_native := native_pair(data.caster.key, id)
			var charging: bool = battle.ability_def(id).get("effect", {}).get("kind") == "charge"
			var named: String = OLD_NODES.get(id, "")
			var kept_named := false
			# 原版震地可能同时生成控制模板和签名节点，末尾才是具名的那一份。
			for i in range(battle.fx_root.get_child_count() - 1, int(data.first) - 1, -1):
				var fx = battle.fx_root.get_child(i)
				if not fx.has_method("effect_name"):
					continue
				var kind: String = fx.effect_name()
				if kind in ["WardFx", "BlackRainFx", "ChronoFx", "OrbitAxesFx", "IceWallFx", "GroundFireFx", "EchoSlamFx"]:
					fx.set_meta("_art_signature", id)
				if kind == "EchoSlamFx":
					# 与冰墙一样保留本招已有的色值，恢复时不依赖临时节点或实例号。
					fx.col = battle.ability_def(id).get("color", fx.col)
				if kind == "GroundFireFx":
					art.Area.Hearth.sign_field(self, fx, id, p, data.caster)
				if id in residue.SURROGATES and kind in ["GroundFireFx","FlameburstFx"]:
					_replace(fx)
				if charging and kind == "AbilityBeamFx" and fx.dash:
					_replace(fx)
					continue
				if kind == named:
					if kept_named:
						_replace(fx)
					kept_named = true
				elif kind in TEMPLATES and not keep_native:
					_replace(fx)

func _eligible(actor) -> bool:
	if not is_instance_valid(actor):
		return false
	if actor.garrisoned or not actor.story_outcome.is_empty() or actor.story_assistance_hidden():
		return false
	return actor.faction != SagaUnit.FACTION_GUAN or (actor._invis_t <= .0 and not actor.hidden_in_reeds)

func visible_mark(actor, p: Vector2) -> bool:
	if not host.seen(p):
		return false
	if not is_instance_valid(actor):
		return true
	return _eligible(actor)

func contacts(e: Moment, rows: Array) -> void:
	var joined := e.kind in ["chain_nuke", "heal_wave"]
	var limited := e.phase == "fire" or e.kind in ["global_nuke", "line_nuke", "sector_nuke", "smite",
		"rally_heroes", "rally", "haste", "shield", "atkspeed", "debuff", "blink", "blink_shot"]
	var moved := e.kind in ["pull", "drag", "knockback"]
	for row: Dictionary in rows:
		var point: Vector2 = row.at
		var unit = row.get("unit")
		if not visible_mark(unit, point):
			if joined:
				break
			continue
		if limited and not stage.eye.contains(point, 40.):
			continue
		var landing: Vector3 = art._at(point)
		if moved:
			# 只保留两端和路径均在明处的拖行。暗处被拉入视野时只给落地反馈。
			var foot: Vector2 = row.get("origin", point)
			if not flights.clear_link(self, foot, point):
				foot = point
			var start: Vector3 = art._at(foot) if foot != point else landing
			if not stage.eye.contains_effect(start, landing, 1.4, 88., 2.):
				continue
			e.sight_origins.append(start)
			if e.kind == "pull":
				e.pull_units.append(unit if is_instance_valid(unit) else null)
		e.sight_points.append(landing)
		e.sight_heals.append(row.get("heal", false))
		e.sight_heights.append(clampf(stage.dimensions(unit).y * .67, .8, 1.61) if is_instance_valid(unit) else 1.05)
		if (limited or moved) and e.sight_points.size() == 12:
			break

# pull 在一个逻辑步内已经落地。接触物须贴着屏幕上的人，不能再沿旧轨迹飞一遍。
# 位移残影仍使用结算坐标。短暂跟随时不跨雾线，不追踪传送离开的单位或复用模型。
func _grip(e: Moment, i: int, pos: Vector3) -> Vector3:
	if i >= e.pull_units.size() or e.age >= .56:
		return pos
	var target := e.pull_units[i]
	if not is_instance_valid(target) or not host.in_sight(target):
		return pos
	var model = stage.people.get(target.entity_id)
	if not is_instance_valid(model) or not model.visible or model.u != target:
		return pos
	var at: Vector3 = model.global_position
	if at.distance_squared_to(pos) > 7.56 or not flights.clear_link(self, e.planar(pos), e.planar(at)) \
			or not flights.clear_link(self, e.planar(e.hand), e.planar(at)):
		return pos
	return at.lerp(pos, smoothstep(.35, .56, e.age))

func _points(e: Moment) -> void:
	e.points.clear()
	e.heals.clear()
	e.heights.clear()
	e.origins.clear()
	e.grips.clear()
	e.longest_pull = -1
	var farthest := -.1
	for i in e.sight_points.size():
		var pos: Vector3 = e.sight_points[i]
		if not host.seen(e.planar(pos)):
			if e.kind in ["chain_nuke","heal_wave"]:
				break
			continue
		if i < e.sight_origins.size():
			var start := e.sight_origins[i]
			if not flights.clear_link(self, e.planar(start), e.planar(pos)):
				start = pos
			var reach := e.origin.distance_squared_to(start)
			if e.kind == "pull" and reach > farthest and flights.clear_link(self, e.planar(e.hand), e.planar(start)) \
					and (start == pos or flights.clear_link(self, e.planar(e.hand), e.planar(pos))):
				e.longest_pull = e.points.size()
				farthest = reach
			e.origins.append(start)
			if e.kind == "pull":
				e.grips.append(_grip(e, i, pos))
		e.points.append(pos)
		e.heals.append(e.sight_heals[i])
		e.heights.append(e.sight_heights[i])

func build(id: String, phase: String, actor, origin: Vector2, target: Vector2, rank: int, params: Dictionary = {}) -> Moment:
	var e := Moment.new()
	e.id = id
	e.phase = phase
	e.artist = list.artists.get(id, list.chapter)
	e.rank = maxi(1, rank)
	e.elapsed_from = battle.effect_clock
	e.duration = list.seconds(id)
	e.seed = fposmod(float(id.hash() % 1021) * .000979432 + float(rank) * .2279 + origin.x * .0132 + origin.y * .0733, 1.)
	e.origin = art._at(origin)
	e.aim = target
	e.pos = e.origin
	e.target = art._at(target)
	e.fixed_pos = e.pos
	e.hand = e.pos + Vector3.UP * 1.12
	e.left = e.hand
	var ad := battle.ability_def(id)
	var forward := target - origin
	if is_instance_valid(actor):
		e.actor = actor
		e.hero = actor.key
		e.serial = actor._cast_serial
		if phase == "cast":
			ad = battle._scaled_ability(ad, battle._hero_rb(actor), 1.)
		if forward.length_squared() < .001:
			var person = stage.people.get(actor.entity_id)
			forward = Vector2(sin(person.heading), cos(person.heading)) if is_instance_valid(person) else (Vector2.LEFT if actor.face_left else Vector2.RIGHT)
	e.orient(forward)
	e.color = params.get("color", ad.get("color", Color.WHITE))
	e.fx = params.get("effect", ad.get("effect", {}))
	e.kind = str(e.fx.get("active_kind", e.fx.get("kind", ""))) if phase != "passive" else "passive"
	if is_instance_valid(actor):
		if e.kind in ["line_nuke", "pull", "fissure"] and target.distance_squared_to(origin) < 1.:
			e.orient(Vector2.LEFT if actor.face_left else Vector2.RIGHT)
		elif e.kind == "charge" and phase == "release":
			e.orient(actor._charge_dir)
	e.r = maxf(.0, float(params.get("radius", ad.get("radius", .0)))) / 16.
	e.trigger = str(params.get("trigger", ""))
	if e.id=="guan_sheng_w" and e.trigger!="learn":
		e.r = float(e.fx.get("tide_reach",.0)) / 16.
	if e.kind == "chrono" and e.fx.has("radius_ranks"):
		e.r = float(battle._pick(e.fx.radius_ranks, e.rank)) / 16.
	e.span = float(battle._pick(e.fx.get("dur_ranks", e.fx.get("dur", e.fx.get("ward_dur", e.fx.get("dot_dur", e.duration)))), e.rank))
	var span: float = e.fx.get("len", e.fx.get("dist", e.fx.get("range", e.r * 16.)))
	e.width = float(e.fx.get("width", 48. if e.kind == "line_nuke" else 0.)) / 16.
	if e.kind == "ice_wall" and is_instance_valid(actor):
		var wall := battle.ice_geometry(actor, e.fx, e.rank, target)
		e.target = art._at(wall.center)
		e.aim = wall.center
		span = wall.half_len * 2.
		e.span = wall.duration
	elif e.kind == "sector_nuke":
		span = e.fx.get("range", e.r * 16.)
	elif e.kind == "charge":
		span = e.fx.get("dist", 200.)
	e.len = maxf(0., span / 16.)
	e.end = v.ground(e.origin + e.dir * e.len)
	var mark = params.get("target_unit")
	if phase == "fire" and params.get("target") is SagaUnit:
		mark = params.target
	if is_instance_valid(mark):
		e.mark = mark
		e.aim_height = clampf(stage.dimensions(mark).y * .67, .8, 1.61)
	if params.has("contacts"):
		contacts(e, params.contacts)
		if e.kind == "swap" and not e.sight_points.is_empty() and is_instance_valid(actor) and not params.contacts[0].get("anchored",false):
			e.trigger = "exchanged"
			e.target = art._at(actor.position)
			e.aim = actor.position
			e.orient(actor.position - origin)
	return e

func boss(id: String, actor: SagaUnit, p: Vector2, target: Vector2, size: float, resume_age := .0) -> void:
	if not host.in_sight(actor):
		return
	var e := build(id, "release", actor, p, target, 1)
	e.kind = "boss"
	e.r = size / 16.
	e.width = size / 16.
	e.len = p.distance_to(target) / 16.
	e.end = e.target
	if resume_age > .0:
		e.age = resume_age
		e.elapsed_from = battle.effect_clock - resume_age
		e.pos = art._at(actor.position)
	if id == "mengzhou_menshen_rush":
		_open_path(e)
		if resume_age > .0:
			var path: DashPath = _dash_paths[e]
			path.resume = maxf(.0, e.len - path.left)
			e.dash_unseen = not host.seen(actor.position)
	pending.append(e)

func chapter_hit(key: String, actor: SagaUnit, p: Vector2, data: Dictionary) -> void:
	var trigger := key
	if key == "duel_hit":
		if data.signature:
			trigger = "signature"
		elif data.counter:
			trigger = "counter"
	impacts[actor.entity_id] = {"serial":actor._cast_serial, "origin":p, "target":data.target, "trigger":trigger}

func notice(key: String, actor: SagaUnit, p: Vector2, data: Dictionary) -> bool:
	var id := str(data.get("id", ""))
	if not handles(id):
		return false
	var phase: String
	match key:
		"windup": phase = "cast"
		"ability": phase = "release"
		"trait": phase = "passive"
		"volley": phase = "volley"
		_: return false
	if phase == "release" and not data.get("repeat", false):
		casting.erase(actor.entity_id)
	var slot := int(data.get("slot", -1))
	var rank := int(data.get("rank", 1))
	if slot >= 0 and slot < actor.ability_slots.size():
		rank = int(actor.ability_slots[slot].get("rank", 1))
	var target: Vector2 = data.get("target", p)
	var origin: Vector2 = data.get("origin", p)
	if phase == "release" and not data.get("repeat", false) and id in Directors.Chapter.KINDS and impacts.has(actor.entity_id):
		var mark: Dictionary = impacts[actor.entity_id]
		impacts.erase(actor.entity_id)
		if actor._cast_serial == mark.serial:
			origin = mark.origin
			target = mark.target
			data = data.duplicate()
			data.trigger = mark.trigger
	var e := build(id, phase, actor, origin, target, rank, data)
	e.hidden_at_start = not host.in_sight(actor)
	if phase == "passive" and not data.has("rank"):
		for entry in actor.ability_slots:
			if entry.id == id:
				e.rank = maxi(1, int(entry.rank))
				break
	if phase == "cast":
		# 抬手和读档走同一入口，半径已计入本局倍率。只准备真实结算前的几何。
		if e.kind == "echo" and id in ["lu_zhishen_r", "li_jun_r"] and not e.hidden_at_start:
			host.plan_echo(actor, p, e.r * 16.)
		if (e.kind == "summon" or id == "gong_slow") and not e.hidden_at_start and is_instance_valid(stage.beasts):
			stage.beasts.warm_summon(id)
		e.duration = maxf(.001, float(data.get("duration", actor._cast_dur)))
		casting[actor.entity_id] = e
		return true
	if phase == "passive":
		if e.hidden_at_start or (not visible_mark(e.mark, target) and target != p):
			return true
		if e.id=="wu_drunkgod" and e.trigger=="cleave":
			# 分裂落在旁敌身上，时长按一记短击，不能像主动技一样拖过下一次起手。
			e.duration=.32
			if host.get_child_count()<40 and stage.eye.contains(target,38.):
				var to_blade:=target.direction_to(origin)
				host.paint(host.Brush.CONTACT,target,Color("ffcb70"),.154,.56,null,e.aim_height,
					Vector3(to_blade.x,.0,to_blade.y),1.17,6)
	elif phase == "volley":
		e.duration = .48
		for channel in pending:
			if channel.actor == actor and channel.kind == "channel" and channel.phase == "release":
				channel.fx["_last_fire_age"] = battle.effect_clock - channel.elapsed_from
				channel.orient(target - p)
	elif e.kind == "charge":
		_start_dash(e)
	elif e.kind == "channel":
		e.fx = e.fx.duplicate()
		e.fx["_last_fire_age"] = -1.
		e.duration = e.span
	elif id=="jin_dajian_e" and e.kind=="fire_dot":
		# The mechanical trap, including its sliding blades, now follows the
		# actual hazard until expiry. Drawing a second release would double it.
		return true
	elif ground.acquire(self, e):
		return true
	if e.kind in ["blink","blink_shot"] and (data.get("landing_only", false) or (host.seen(p) and not host.seen(origin))):
		# Only the visible landing may be shown. Don't draw a line to an
		# unseen takeoff point or keep the hidden approach direction.
		e.origin = e.target
		e.orient(Vector2.RIGHT)
		e.end = e.target
	if not e.hidden_at_start or e.kind == "charge" or e.id == "ling_zhen_q" or (e.kind == "global_nuke" and not e.sight_points.is_empty()):
		pending.append(e)
	return true

func sample(e: Moment, at: Vector3, hands: bool = true) -> void:
	e.pos = at
	e.weapon_tip = Vector3.ZERO
	e.weapon_grip = Vector3.ZERO
	if hands and is_instance_valid(e.actor) and host.in_sight(e.actor):
		var model = stage.people.get(e.actor.entity_id)
		if is_instance_valid(model) and model.visible:
			var path: DashPath = _dash_paths.get(e)
			if path and model.u == e.actor:
				# 1.5 倍速每步可达 1.75 米。按真实步幅夹限，不能套常速下的一帧距离。
				var limit := clampf((at - e.origin).dot(e.dir), .0, e.len)
				var travelled := e.actor.motion_step.length() / 16.
				var along := clampf((model.global_position - e.origin).dot(e.dir), maxf(.0, limit - travelled - .02), limit)
				var shown: Vector3 = model.global_position if path.shifted_tick == battle._ai_tick_frame else e.origin + e.dir * along
				e.pos = v.ground(shown)
			if model.body and (e.id == "lu_fang_r" or (e.id == "lin_thrust" and e.actor.key == "lin_chong")):
				e.polearm(model.body.rig)
				# 雾线上的枪头遵循与 spear77 相同的可见限制。无效时由画笔走手部回退。
				if e.id == "lin_thrust" and e.weapon_tip != Vector3.ZERO and not host.seen(e.planar(e.weapon_tip)):
					e.weapon_tip = Vector3.ZERO
					e.weapon_grip = Vector3.ZERO
			e.hand = model.joint("Hand.R")
			e.left = model.joint("Hand.L")
			return
		if e.actor._form_t > .0 and is_instance_valid(stage.beasts):
			var animal = stage.beasts.herd.get(e.actor.entity_id)
			if animal and animal.u == e.actor and animal.sight and animal.model.visible:
				e.hand = animal.model.joint("Jaw").origin
				e.left = animal.model.joint("Fore3.L" if animal.model.kind == "tiger" else "Wisp.L").origin
				return
	e.hand = at + e.side * .3 + Vector3.UP * 1.18
	e.left = at - e.side * .3 + Vector3.UP * 1.18

func paint(e: Moment) -> void:
	# 持续环绕由 ground.tick 在冲锋之后提交。共用同一显示脚点，判定中心
	# e.target 仍是当前物理位置。模型尚在暗格时，不能先亮出环绕招。
	if e.follows and e.kind in ["orbit_axes", "black_rain"] and e.actor in _dash_feet:
		var foot: Vector3 = _dash_feet[e.actor]
		if not host.seen(e.planar(foot)): return
		e.pos = foot
	if not e.sight_points.is_empty():
		_points(e)
	var u := clampf(e.age / maxf(.0001, e.duration), 0., 1.)
	var illumination := e.phase in ["release","impact","fire","volley"] and e.age < .68
	v.new_stroke(illumination)
	v.set_mix(overlap.weight(e, is_instance_valid(e.actor) and e.actor == battle._active))
	var before := v.used
	if e.kind == "boss":
		e.artist.boss(v, e, u)
	elif e.kind == "pull" and battle.fog:
		# 空索同样不能穿过两个明区间的暗格。仅在绘制期间截短空放线，判定长度不变。
		var stop := e.end
		var span := e.len
		var open := flights.visible_fraction(self, e.planar(e.origin), e.planar(stop))
		if open < 1.:
			e.len = maxf(.0, span * open - .64)
			e.end = v.ground(e.origin + e.dir * e.len)
		e.artist.draw(v, e, u)
		e.end = stop
		e.len = span
	else:
		e.artist.draw(v, e, u)
	if v.mix > .0:v.set_mix(.0)
	if v.used > before:
		overlap.note(e)
		e.drawn_tick = battle._ai_tick_frame
		displayed += 1
		if v.lamp_power > .18:
			lamps.offer(e, v)

# 多人同时抬手时，一次扫描当前待结算表，保留实体身份与序号的双重校验。
# 单人仍走原来的查询，不为普通施法分配临时表。
func _index_casts() -> void:
	_serials.clear()
	for record: Dictionary in battle._pending_casts:
		var actor = record.get("caster")
		if is_instance_valid(actor) and int(record.get("serial",-1)) == actor._cast_serial:
			_serials[actor] = actor._cast_serial

func _cast(e: Moment, ahead: float, indexed: bool) -> bool:
	var unit := e.actor
	if not is_instance_valid(unit) or unit.hp <= 0. or unit._cast_serial != e.serial:
		return false
	if (_serials.get(unit, -1) != e.serial if indexed else not battle.is_cast_pending(unit, -1)):
		return false
	if not host.in_sight(unit) or not stage.eye.contains(unit.position, 269.):
		return true
	sample(e, art._at(unit.position))
	e.age = clampf(e.duration - unit._cast_t + ahead, .0, e.duration)
	if e.id=="hua_pin" or e.id=="hua_rain":
		e.age=maxf(.0,e.duration-art.until_release(unit,ahead))
	if is_instance_valid(e.mark) and host.in_sight(e.mark):
		e.target = art._at(e.mark.position)
		e.orient(e.mark.position - unit.position)
		e.end = v.ground(e.origin + e.dir * e.len)
	paint(e)
	return true

func _within_view(e: Moment) -> bool:
	# 逻辑半径、宽度都是米，屏幕余量只用于小粒子。近镜下还须考虑长线两端都在屏外。
	var center := e.target
	var start := e.origin
	var extent := maxf(e.r, e.width)
	var rise := 3.8
	if e.kind in ["line_nuke","pull","fire_line","charge","fissure","sector_nuke"]:
		center = e.end
	elif e.kind == "ice_wall":
		start = e.target - e.side * (.5 * e.len)
		center = e.target + e.side * (.5 * e.len)
	elif e.kind in ["black_rain","channel","fire_dot"]:
		rise = 10.
	return stage.eye.contains_effect(start, center, extent, 88., rise)

func _draw_dash(e: Moment, path: DashPath) -> void:
	# 区分可见路程与完整计时。读档和首次播放共用本路径，禁止补画雾内的冲程。
	if not host.in_sight(e.actor):
		e.dash_unseen = true
		return
	var anchor: Vector3 = e.fixed_pos if e.landed else art._at(e.actor.position)
	# 最后一物理步结束时，人物还在进入落点。仅此步按插值骨架提交，
	# 下一步无论转身还是走开，收势都钉在已经结算的落点。
	var follow := not e.landed or path.landed_tick == battle._ai_tick_frame
	sample(e, anchor, follow)
	if follow: _dash_feet[e.actor] = e.pos
	if path.shifted_tick == battle._ai_tick_frame:
		# 短击退时模型仍在两条路之间插值。这一帧只画贴身部分，
		# 不能把斜向受击当作冲锋路程，也不能让脚下装饰先到新路。
		var cut := e.origin
		e.origin = e.pos
		_paint_path(e, path)
		e.origin = cut
	else:
		_paint_path(e, path)
	if e.landed or e.kind == "boss":
		e.pos = anchor

func _paint_path(e: Moment, path: DashPath) -> void:
	var position := e.planar(e.pos)
	if not host.seen(position):
		e.dash_unseen = true
		return
	var entry := e.origin
	if path.resume > .0:
		entry = v.ground(e.origin + e.dir * minf(path.resume, e.len))
	if battle.fog and not e.dash_unseen:
		# 切到另一片明区时，即使两端同帧可见，也不能画一条穿过中间暗格的完整尾迹。
		var x := e.planar(entry)
		var steps := maxi(1, ceili(x.distance_to(position) / 13.))
		for i in steps:
			if not host.seen(x.lerp(position, float(i) / steps)):
				e.dash_unseen = true
				break
	if e.dash_unseen:
		var skip := clampf((e.pos - e.origin).dot(e.dir), .0, e.len)
		_trim_path(e, e.pos, e.len - skip)
		path.resume = .0
		entry = e.pos
		e.dash_unseen = false
	if not stage.eye.contains_effect(entry, e.pos, e.width, 120., 3.3):
		return
	if path.resume <= .0:
		paint(e)
		return
	# 只把读档后确认走过的这一段交给画笔。外部查询仍可拿到理论起点与冲程。
	var origin := e.origin
	var length := e.len
	var lost := e.lost_trail
	var clip := minf(path.resume, length)
	e.origin = entry
	e.len -= clip
	e.lost_trail += clip
	paint(e)
	e.origin = origin
	e.len = length
	e.lost_trail = lost

func _draw_cannon(e: Moment, active: bool) -> void:
	# 炮架与逐发炮击分别查视野。允许看见落地的爆焰，但不连到当时看不见的炮口。
	if not host.seen(e.planar(e.target)):
		return
	e.remote = e.remote or e.hidden_at_start or not active or not host.in_sight(e.actor) or not host.seen(e.planar(e.origin))
	if e.remote:
		if not stage.eye.contains_effect(e.target, e.target, e.r, 72., 3.8):return
		e.pos = e.target
		e.orient(Vector2.RIGHT)
	else:
		if not _within_view(e):return
		sample(e, art._at(e.actor.position))
	paint(e)

func _play(e: Moment, ahead: float) -> bool:
	e.age = maxf(0., battle.effect_clock - e.elapsed_from + ahead)
	var path: DashPath = _dash_paths.get(e)
	if path and not _track_dash(e, ahead, path):
		return false
	if e.age >= e.duration:
		return false
	if e.phase == "recover" and e.kind == "hook":
		return flights.recover(self, e)
	var active := is_instance_valid(e.actor) and e.actor.hp > 0.
	var independent := e.phase in ["fire","impact"]
	if path:
		_draw_dash(e, path)
		return true
	if e.id == "ling_zhen_q" and e.phase == "volley":
		_draw_cannon(e, active)
		return true
	if e.kind == "global_nuke":
		e.remote = e.hidden_at_start or not host.seen(e.planar(e.origin)) or (active and not host.in_sight(e.actor))
		if e.remote:
			if not e.sight_points.is_empty():
				e.orient(Vector2.RIGHT)
				paint(e)
			return true
	if active and not independent and not host.in_sight(e.actor):
		return true
	if not active and not independent and (e.phase == "passive" or e.kind in ["charge","channel","self_buff"]):
		return false
	if e.kind == "channel" and e.phase == "release" and e.actor._channel_t <= .0:
		return false
	if e.phase == "fire" and not host.seen(e.planar(e.origin)):
		return true
	if not host.seen(e.planar(e.target)) and (independent or e.phase in ["volley","passive"]):
		return true
	if not independent and not host.seen(e.planar(e.origin)):
		return true
	var point: Vector2 = e.actor.position if active and not independent else e.planar(e.origin)
	if e.sight_points.is_empty() and not stage.eye.contains(point, 145.) and not _within_view(e):
		return true
	if independent or e.landed:
		sample(e, e.fixed_pos, false)
	else:
		sample(e, art._at(point), active)
	paint(e)
	return true

func _ignition(ahead:float)->void:
	# 落箭、刀锋和炮火都是整条同时命中。余焰立在实际接触处，禁止随帧横向滑动。
	var keep:=0
	v.new_stroke(false)
	var previous:float=v.mix
	v.set_mix(.0)
	for fx in ignitions:
		if not is_instance_valid(fx) or fx.is_queued_for_deletion():continue
		ignitions[keep]=fx
		keep+=1
		var age:=clampf((fx.dur-fx.t+ahead)/fx.dur,.0,1.)
		var n:=clampi(ceili(fx.length/(13. if host.quality else 18.)),4,64)
		var axis:Vector2=fx.dir
		var dir:=Vector3(axis.x,.0,axis.y)
		var side:=Vector3(-axis.y,.0,axis.x)
		var width:=float(fx.get_meta(&"ignition"))
		var seed:float=fposmod(fx.position.x*.084+fx.position.y*.073,TAU)
		# 离地一线的焦烟沿弹道卷起，明暗与火舌错开。窄长火线中间保留断口。
		var length:float=art._at(fx.position+axis*fx.length).distance_to(art._at(fx.position))
		var stride:=length/n
		for i in n:
			var j:=seed+float(i)*2.396
			var q:Vector2=fx.position+axis*((i+.41+.29*sin(j))*fx.length/n)
			if not stage.eye.contains(q,68.):continue
			var at:Vector3=art._at(q,.125)+side*(width*.295*sin(j*1.34))
			var lift:=.5+.5*sin(j*3.61)
			var wind:=dir*(.57+.87*lift)+side*(.51*cos(j))
			var t:=clampf(age*(1.09+.21*sin(j*4.3))+.045*sin(j),.0,1.)
			var hot:=1.-smoothstep(.16,.89,t)
			var reach:=dir*stride*(1.15+.42*lift)
			var line_root:Vector3=art._at(q,.26)+side*(.12*width*cos(j))
			var braid:Vector3=line_root+wind*(.17+.58*t)
			var trail:=1.-smoothstep(.52,1.,t)
			var haze:Vector3=braid+Vector3.UP*t*.37
			if lift>.19:
				v.ribbon(haze-reach,haze+reach,.97+lift*.93,Color("331d1b"),trail*.83,1,.21*lift+.54*t)
			v.ribbon(line_root-reach,braid+reach*.8,.71+.81*lift,Color("e7400c"),.89*hot,3,.12*lift+.59*t)
			Contact.ember(v,at,wind,t,Color("ffddb1"),Color("ff7823"),Color("624634"))
			if i%2==0:
				var crown:=at+wind*(.25+.78*t)+Vector3.UP*(.45+(1.1+lift)*t)
				v.ribbon(at.lerp(crown,t*.82),crown,.795+.29*lift,Color("ff631b"),.91*hot,3,t+.11*lift)
				v.glow(at+Vector3.UP*.23,.86+lift,Color("ff7e31"),.32*hot,1.27)
			var spark:=at+wind*t+Vector3.UP*(.14+t*(1.-t)*(.91+6.9*lift))
			v.line(spark,spark+(wind+Vector3.UP)*.174,.038,Color("ffe187"),sin(PI*t),1.44)
	ignitions.resize(keep)
	v.set_mix(previous)

func tick(ahead: float) -> void:
	v.begin()
	overlap.begin()
	displayed = 0
	lamps.begin()
	if not casting.is_empty():
		var indexed := casting.size() >= 4
		if indexed:_index_casts()
		for id in casting.keys():
			if not _cast(casting[id], ahead, indexed):
				casting.erase(id)
		if indexed:_serials.clear()
	if not pending.is_empty():
		var keep := 0
		for e in pending:
			if _play(e, ahead):
				pending[keep] = e
				keep += 1
			elif not _dash_paths.is_empty():
				_dash_paths.erase(e)
		pending.resize(keep)
	ground.tick(self, ahead)
	if not _dash_feet.is_empty(): _dash_feet.clear()
	flights.tick(self, ahead)
	residue.tick(self, ahead)
	visages.tick(self, ahead)
	plates.tick(self, ahead)
	conditions.tick(self, ahead)
	siphon.tick(self, ahead)
	tempered.tick(self, ahead)
	if not ignitions.is_empty():_ignition(ahead)
	# 扩展招式最后使用剩余实例，避免大批符文挤掉正常招式的真身。
	add_fittings.emit(v)
	v.commit()
	lamps.commit(art)
