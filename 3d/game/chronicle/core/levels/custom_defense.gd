extends "res://chronicle/core/levels/skirmish.gd"
## 自定义据守战：继承据守关卡，按 Campaign.custom_config 覆盖经济/波次/单位与技能数值。
## 复用据守地图和部署。自定义兵组的主动技能等级由出征配置锁定。

const Trials := preload("res://chronicle/core/trial_challenges.gd")

const Fleet=preload("res://chronicle/defense/flotilla.gd")
var _cfg: Dictionary = {}
var escorts:Array=[]
const Beachheads := preload("res://chronicle/defense/beachheads.gd")
# 只保存简明的预备队列。旧局缺少这些字段时使用空队列，不重播已派兵组。
var post_orders := [[], [], []]
var post_recalled := [0, 0, 0]
var post_replaced := [0, 0, 0]
var _post_timer := 0.
var _post_sites: Array = []
const ShoreAccess := preload("res://chronicle/defense/shore_access.gd")
var shore_since := [-1., -1., -1.]
var shore_denied := [false, false, false]
var shore_check_at := 0.
var shore_repelled := [0, 0, 0]


func _init() -> void:
	if Campaign.custom_config is Dictionary:
		_cfg = Campaign.custom_config
	# Reuse the exact fixed schedule for scouting. A workshop file may reuse
	# the same id, so don't opt in based on the name alone.
	if _cfg.get("trial_id") == Trials.TWIN_SHOALS_ID \
			and _cfg.get("waves") is Array and _cfg.waves == Trials.twin_shoals_config().waves:
		_wavelist_cache = _cfg.waves


func planned_waves() -> Array:
	# 自定义波表已由选局验证，不需要生成或推进随机数。
	return _cfg.get("waves",WAVES) if not _cfg.get("waves",[]).is_empty() else WAVES

func has_trial_forecast() -> bool:
	return not _wavelist_cache.is_empty()

func _precise_schedule() -> bool:
	return not has_trial_forecast()


func id() -> String: return "custom_defense"
func title() -> String: return String(_cfg.get("name", "自定义据守"))
func subtitle() -> String: return String(_cfg.get("subtitle", "自定义据守战"))
func display_title() -> String:
	var raw := title()
	return Localize.text(raw) if not String(_cfg.get("trial_id", "")).is_empty() else raw

func start_gold() -> int: return int(_cfg.get("start_gold", 250))
func start_wood() -> int: return int(_cfg.get("start_wood", 150))
func base_pop_cap() -> int: return int(_cfg.get("pop_cap", 20))
func hero_cap() -> int: return int(_cfg.get("hero_cap", 4))
func _uses_extended_gold() -> bool: return false
func ignores_defense_scale() -> bool: return bool(_cfg.get("fixed_scale", false))


func deploy_hint() -> String:
	var waves := _waves()
	if waves.is_empty():
		return ""
	var message := Localize.format_text("首波将在 %d 秒后从%s来袭。", [
		ceili(float(waves[0]["t"])), _next_attack_lanes()
	])
	if DesktopHost.supported and not preload("res://scripts/touch_shell.gd").enabled():
		message += " " + Localize.text("双击士兵选中同类，右键调防。")
	return message


func intro_lines() -> Array:
	var custom_intro := String(_cfg.get("intro_text", ""))
	if not custom_intro.is_empty():
		return [{"who": "军令", "key": "narrator", "text": Localize.text(custom_intro)}]
	return [{"who": "军令", "key": "narrator",
		"text": Localize.format_text("【自定义据守】%s——守住忠义堂，击退所有来犯的官军！", String(_cfg.get("name", "")), false)}]


## 波次：用 config 的，空则退回据守本体 WAVES。
func _waves() -> Array:
	var w: Variant = _cfg.get("waves", [])
	if w is Array and not (w as Array).is_empty():
		return w
	return WAVES


func presence_wave_total() -> int: return _waves().size()


## 每波投石车数：config 每波带 "cata" 字段则用之，否则沿用本体 1/2 规则。
func _cata_for(i: int) -> int:
	var ws: Array = _waves()
	if i >= 0 and i < ws.size() and ws[i] is Dictionary and (ws[i] as Dictionary).has("cata"):
		return int(ws[i]["cata"])
	return super._cata_for(i)


## 兵组敌将技能等级：config 每组第 4 元 [key,count,gate,rank]；缺省满级 2。
func _arm_boss(spawned: Array, rank := 2) -> void:
	# The economic starting point belongs to recruitable heroes. Without this
	# override, enemy AI spends it on the first tick, even for a rank-zero group.
	super._arm_boss(spawned, rank)
	for u in spawned:
		if not is_instance_valid(u) or not u.is_hero:continue
		u._hero_leveled=false
		u.skill_points=0
		if u.battle.field_talents:u.battle.field_talents.fixed_guest(u)


func _group_rank(g) -> int:
	return int(g[3]) if (g is Array and g.size() > 3) else 2


## 部署前把单位/技能数值覆盖合并进本场 _defs/_abilities（借 battle 的每场深拷贝缝，全局生效）。
func _apply_overrides(b) -> void:
	if not _cfg.is_empty():
		CustomConfig.apply_overrides(_cfg, b._defs, b._abilities)
		# These roster entries have campaign-specific flags outside sieges.
		b._defs.lao_duguan.noncombat=false
		b._defs.guan_zhanchuan.movement_profile="water"


func _is_hero_key(key: String) -> bool:
	return Beachheads.is_hero(key)


func _wave_group_count(key: String, count: int, scale: float) -> int:
	return Beachheads.count_for(key, count, scale)


func _spawn_wave(b, index: int) -> bool:
	var timeline := _waves()
	if index < 0 or index >= timeline.size() or not b.gameplay_rng_fault().is_empty():
		return false
	if not _rng_owner_matches(b):
		return super._spawn_wave(b,index)
	if not ShoreAccess.ready(self,b,timeline[index],index):
		return false
	if not super._spawn_wave(b,index):
		return false
	ShoreAccess.completed(self,b)
	return true


func _dispatch_group(b, key: String, count: int, gate: Vector2i, target: Vector2, index: int) -> Array:
	if key in Beachheads.TOWER_KEYS:
		return Beachheads.arrive(self, b, key, count, GATES.find(gate), index, target)
	var lane := GATES.find(gate)
	if lane >= 0 and shore_denied[lane] and b._defs[key].get("movement_profile","land") == "land":
		shore_repelled[lane] += count
		return []
	return super._dispatch_group(b, key, count, gate, target, index)


func emplacement_cell(board: GameMap, gate: Vector2i, offset: Vector2i) -> Vector2i:
	return Beachheads.choose(self, board, gate, offset)


func emplacement_status() -> Dictionary:
	return Beachheads.status(self)


func escort_entry(gate:Vector2i,serial:int,index:=0)->Vector2i:
	return Fleet.route(maxi(0,GATES.find(gate)),serial,escorts,index)[0]


func register_lane(actors:Array,index:int,wave:int)->void:
	super.register_lane(actors,index,wave)
	for actor in actors:
		if actor.movement_profile=="water":Fleet.join(escorts,actor,index)


func process(b,delta:float)->void:
	if not escorts.is_empty() and b.gameplay_rng_fault().is_empty():
		Fleet.advance(b,self,escorts,delta)
	Beachheads.advance(self, b, delta)
	super.process(b,delta)

func final_message(remaining:int)->String:
	if remaining>0 and remaining<=escorts.size():return "水军未退"
	return super.final_message(remaining)


func fleet_status()->Dictionary:
	var waiting:=0
	for task in escorts:
		if task.get("pending",false):waiting+=1
	return {"waiting":waiting,"active":escorts.size()-waiting,"departed":int(defense_totals.get("recalled_ships",0))}
