extends RefCounted
## 人物志按骨骼时间采样同一套招式。无战斗实例，不抽随机数，也不模拟伤害。
## 平台只容纳一人，射程和半径在这里缩入镜内。两手仍取自当前模型的握点。
const Directors = preload("res://chronicle/effects/arts/directors.gd")
const Moment = preload("res://chronicle/effects/arts/moment.gd")
const Tools = preload("res://chronicle/exercise/studio_brushes78.gd")
const Fittings = preload("res://chronicle/exercise/studio_fittings78.gd")
const Echo = preload("res://chronicle/exercise/studio_echo78.gd")
const CONTACTS := ["spear","crit","slow","bash","lifesteal","on_hit","cavalry","cleave","axes","tide"]
const SURFACE := Vector3(0., .018, 0.)
const SIGNATURE := ["song_fire","song_banner","li_axes","li_brawn","hua_rain","hua_pin","gong_icewall"]
# 以台面为基准，共用箭尖、断枝的位置与接触时刻。FarShot 的本体长一米，箭尖指向局部 +Z。
const FAR_MARK := Vector3(.106, 1.566, 2.169)
const FAR_TIME := .576
const RELEASED := 11./30.
const ORIGIN := Vector2(0., 1.)
# 远距离投射物朝舞台左侧，避开镜头近裁面。冲锋仍沿人物脚步运动。
const SIDE_AIM := Vector2(-.43, .90)
const POCKET := {
	"song_fire":[.61,.81,.59], "song_banner":[.72,.84,.72],
	"guan_sheng_w":[.70,.92,1.18],
	"li_fury":[.64,.91,.98], "li_axes":[.73,.92,1.13], "li_brawn":[.81,1.08,.97],
	"hua_rain":[.74,.821,.536], "hua_pin":[.78,1.053,.69], "hua_blade":[.39,1.08,.72], "gong_icewall":[.69,.83,.81],
}
const RESPONSES := {
	"bash_chance":"bash", "crit_chance":"crit", "crit_mult":"crit", "on_hit_slow":"slow",
	"lifesteal":"lifesteal", "on_hit_dmg":"on_hit", "bonus_cav":"cavalry", "evasion":"evade", "regen":"regen",
	"tide_bonus":"tide",
}

var axes := preload("res://chronicle/exercise/studio_axes78.gd").new()
var artists := Directors.new()
var brushes := Tools.new()
var fittings := Fittings.new()
var echo := Echo.new()
var summon_points: Array[Vector3] = []
var id := ""
var hero := ""
var kind := ""
var active: Moment
var count := 0
var copies := 0
var _phases := {}
var _data: Dictionary
var _aura := false
var _targeted := false
var _scale := 1.
var _reach := 1.45
var _passive := false
var _trigger := ""
var _grip := Vector3.ZERO
var _left := Vector3.ZERO
var _cast_time := .43
var _rig: Skeleton3D
var _actor: Node3D

func setup(parent: Node3D) -> void:
	parent.add_child(brushes)
	parent.add_child(echo)

func _empty() -> void:
	axes.reset()
	_actor = null
	active = null
	_rig = null
	count = 0
	copies = 0
	brushes.reset()
	echo.reset()

func clear() -> void:
	_empty()
	axes.clear()
	_phases.clear()
	summon_points = []
	id = ""
	hero = ""
	kind = ""
	_data = {}

func _response(fx: Dictionary) -> String:
	match id:
		"li_brawn": return "axes"
		"lin_predator": return "spear"
		"wu_drunkgod": return "cleave"
	for key in RESPONSES:
		if fx.has(key):return RESPONSES[key]
	return "stance" if id in SagaUnit.TRAIT_STANCES or id == "ruan_xiaoqi_e" else "learn"

func begin(entry: Dictionary, who: String) -> void:
	if not id.is_empty():clear()
	if not artists.handles(entry.id, entry.data):
		return
	id = entry.id
	hero = who
	_data = entry.data
	var fx: Dictionary = _data.effect
	kind = str(fx.get("active_kind", fx.kind))
	_passive = kind == "passive"
	_trigger = _response(fx) if _passive else ""
	_targeted = bool(_data.get("targeted", false)) or _data.get("target","") == "unit" or kind in [
		"line_nuke","global_nuke","chain_nuke","sector_nuke","fissure","pull","hook","charge","bolt",
		"lin_duel","hua_pin_target","blink_shot","ice_wall","ward","channel","swap","blink","fire_line"] or _trigger in CONTACTS
	_aura = id in Directors.EMPLACEMENTS or kind in ["channel","black_rain","orbit_axes"]
	_scale = .79
	if kind in ["black_rain","channel","sector_nuke","fissure","echo","global_nuke","chrono","line_nuke","ice_wall"]:
		_scale = .64
	elif _passive:
		_scale = .92
	if id in POCKET:
		_scale = POCKET[id][0]
	brushes.scale = Vector3.ONE * _scale
	_reach = (.93 if _passive else 1.08) / _scale
	if kind in ["bolt","hook","fire_line","line_nuke","charge","sector_nuke","pull"]:
		_reach = 1.14 / _scale
	if id in POCKET:
		_reach = POCKET[id][1] / _scale

# 每种相位只有一个可重采样对象。逐帧只写运动量，重绕不带入上一遍的手、方向和落点。
func _make(phase: String) -> Moment:
	var e := Moment.new()
	e.studio = true
	e.id = id
	e.hero = hero
	e.phase = phase
	e.artist = artists.artists[id]
	e.kind = kind
	e.fx = _data.effect.duplicate(true)
	e.color = _data.get("color", Color.WHITE)
	e.seed = fposmod(float(id.hash() % 1021) * .000979432 + .2279, 1.)
	e.duration = artists.seconds(id)
	e.span = float(e.fx.get("dur",e.fx.get("ward_dur",e.fx.get("dot_dur",e.duration))))
	if e.fx.has("dur_ranks") and not e.fx.dur_ranks.is_empty():
		e.span = float(e.fx.dur_ranks[0])
	e.r = (.89 if _targeted else 1.14) / _scale
	if id in POCKET:e.r = POCKET[id][2] / _scale
	# 把整幅浪弧收进台面。只换算演示副本的长度，保留实战角度和前后两层波峰。
	if _trigger == "tide":
		e.fx.tide_reach = e.r * 16.
	e.width = .63 / _scale
	e.len = 1.32 / _scale
	e.aim_height = .91 / _scale
	var sideways := _targeted and kind not in ["charge","lin_duel","swap","blink","blink_shot"]
	e.orient(SIDE_AIM if sideways else ORIGIN)
	# 站台上把落箭区移向仰射手一侧，避免近景箭雨穿过花荣的脸。
	if id=="hua_rain":e.orient(Vector2(.67,.74))
	elif _trigger=="tide":e.orient(Vector2(-.64,.77))
	elif id=="hua_pin":
		e.orient(Vector2(-.048,.999))
		e.aim_height = 1.159 / _scale
	elif id=="hua_blade":
		e.orient(Vector2(FAR_MARK.x,FAR_MARK.z))
	e.origin = SURFACE
	e.target = SURFACE + e.dir * (_reach if _targeted else .0)
	if id=="hua_blade":
		e.target = Vector3(FAR_MARK.x,0.,FAR_MARK.z) / _scale
		e.aim_height = FAR_MARK.y / _scale
	e.pos = SURFACE
	e.end = SURFACE + e.dir * e.len
	if phase == "cast":
		e.duration = _cast_time
	elif phase == "passive":
		e.trigger = _trigger
	elif phase in ["flight","impact"]:
		e.trigger = "hook" if kind == "hook" else ("bolt" if e.fx.get("homing",true) else "bolt_line")
		e.travel_length = _reach * 16.
		e.duration = .44 if phase == "impact" else .32
	elif phase in ["fire","volley"]:
		e.origin = SURFACE + e.dir * _reach if phase == "fire" else SURFACE
		e.pos = e.origin
		if phase == "fire":
			e.target = e.origin + e.dir * (.48 / _scale) + e.side * (.41 / _scale)
		e.duration = .30 if phase == "fire" else .48
		if e.fx.get("ward_mode") == "heal":
			e.points.assign([SURFACE, e.target])
			e.heals.assign([true,true])
	elif phase == "release":
		if _aura and id != "li_axes":
			# 展示一至两个完整节拍，避免把数十秒的持续技挤在半秒里高速闪烁。
			e.duration = clampf(e.span, .68, 1.46)
			e.fx["_last_fire_age"] = -1.
		match kind:
			"ice_wall":
				e.len = 1.71 / _scale
			"summon":
				var n := clampi(int(e.fx.get("count", 1)), 1, 8)
				for i in n:
					var a := .51 + float(i) * TAU / n
					e.points.append(SURFACE + Vector3(cos(a), .0, sin(a)) * (1.04 / _scale))
			"global_nuke","chain_nuke","heal_wave":
				var center := e.target if _targeted else SURFACE + e.dir * (.59 / _scale)
				for offset in [Vector3.ZERO,Vector3(-.39, .0, -.69),Vector3(.88, .0, -.77)]:
					e.points.append(center + offset / _scale)
					e.heals.append(kind == "heal_wave" and e.points.size() == 2)
			"swap":
				e.trigger = "exchanged"
				e.origin = SURFACE - e.dir * _reach
				e.target = SURFACE
				e.points.append(e.origin)
			"blink", "blink_shot":
				e.origin = SURFACE - e.dir * _reach
				e.target = SURFACE
	e.aim = e.planar(e.target)
	_phases[phase] = e
	return e

func _draw(phase: String, value: float, drag := false) -> void:
	var e: Moment = _phases.get(phase)
	if e == null:e = _make(phase)
	var u := clampf(value, .0, 1.)
	e.age = e.duration * u
	e.hand = _grip
	e.left = _left
	if id in ["lu_fang_r","xu_ning_e","lin_thrust"]:e.polearm(_rig, _scale)
	if phase == "release":
		if id in Echo.PALETTES:
			e.points.clear()
			for anchor in echo.anchors:
				var local := brushes.to_local(anchor)
				local.y = SURFACE.y
				e.points.append(local)
		elif kind == "summon" and not summon_points.is_empty():
			e.points.clear()
			for anchor in summon_points:
				var mat := anchor / _scale
				mat.y = SURFACE.y
				e.points.append(mat)
		elif kind == "charge":
			# 身位不平移。只让身后已走过的路程逐渐增加，手上兵器不会脱开。
			var windup := float(e.fx.get("windup", .0))
			e.len = 1.73 / _scale
			var traveled := smoothstep(.17, .78, u) * e.len
			# 舞台只展示数步。按真实步程重算年龄，避免冲刺尚未到台前就进入刹停。
			e.age = windup * minf(1., u / .17) + traveled * 16. / SagaUnit.CHARGE_SPEED
			e.age += .18 * smoothstep(.78, 1., u)
			e.origin = SURFACE - e.dir * traveled
			e.end = e.origin + e.dir * e.len
		elif _aura:
			e.fx["_last_fire_age"] = e.duration * .4 if u >= .4 else -1.
	elif phase == "flight":
		var start := SURFACE + e.dir * _reach
		if kind == "hook":
			e.trigger = "hook_drag" if drag else "hook"
		e.target = start.lerp(SURFACE, u * .69) if drag else start
		var head := e.target + Vector3.UP * e.aim_height
		e.pos = head if drag else _grip.lerp(head, u)
	elif phase == "impact":
		e.pos = e.target + Vector3.UP * e.aim_height
	active = e
	if phase=="flight" and id in ["hua_rain","hua_pin"]:
		fittings.draw(brushes.v,e,u)
		return
	if (id == "li_axes" and phase == "release") or (id == "li_brawn" and phase == "passive"):
		if axes.drive(_actor, brushes, brushes.v, e, u):
			if id == "li_brawn":e.artist.draw(brushes.v, e, u)
			return
	elif axes.active:
		axes.reset()
	e.artist.draw(brushes.v, e, u)
	if id in SIGNATURE:
		fittings.draw(brushes.v, e, u)

func sample(actor: Node3D, t: float, contact: float, hand: Vector3, other: Vector3) -> int:
	if id.is_empty():return 0
	if t <= .0001 or t >= .9999:
		if active != null or count > 0:_empty()
		return 0
	if id in ["hua_rain","hua_pin"]:contact=RELEASED/actor.duration
	elif id=="hua_blade":contact=FAR_TIME
	_cast_time = maxf(.01, contact * actor.duration)
	_actor = actor
	_rig = actor.rig
	_grip = hand / _scale
	_left = other / _scale
	var u := clampf((t - contact) / (1. - contact), .0, 1.)
	copies = echo.sync(actor, id, u)
	brushes.begin()
	brushes.v.new_stroke(true)
	if _trigger=="tide":
		# 模型已持刀。等实际劈下再起浪，反向拖回抬手段时也清空水面。
		if t>=contact:_draw("passive",u)
		else:active=null
	elif _passive:
		# 杜迁的闪避只占前段，后半段为回血分支。延展前一段供逐帧观察。
		var pace := .565 if id == "du_qian_e" and _trigger == "evade" else 1.
		_draw("passive", pace * smoothstep(.08, .94, t))
	elif t < contact:
		_draw("cast", t / contact)
	elif id in ["hua_rain","hua_pin"]:
		# 第十帧弦松开，第十一帧手上箭隐去后才接实体箭。灰烬或绊索在落点出现。
		var flight:=.36 if id=="hua_rain" else .26
		if u<flight:_draw("flight",u/flight)
		else:_draw("release",(u-flight)/(1.-flight))
	elif kind in ["bolt","hook"]:
		if u <= .32:_draw("release", u / .32)
		if u >= .055 and u <= .63:_draw("flight", (u - .055) / .575)
		if u >= .63:
			_draw("impact", (u - .63) / .37)
			if kind == "hook":_draw("flight", (u - .63) / .37, true)
	else:
		_draw("release", u)
		if u >= .4:
			if id in Directors.EMPLACEMENTS:_draw("fire", (u - .4) / .6)
			elif kind == "channel":_draw("volley", (u - .4) / .6)
	count = brushes.commit() + copies
	return count
