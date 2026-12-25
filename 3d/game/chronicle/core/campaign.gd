extends Node
## 战役进度管理（Autoload "Campaign"）：关卡注册表、当前关、解锁进度、存档。
const VERSION:="3D"

const LEVELS := [
	{"id": "level1", "title": "智取生辰纲", "sub": "三人酒计·分队夺纲", "script": "res://chronicle/core/levels/level1_huangnigang_short.gd"},
	{"id": "level2", "title": "江州劫法场", "sub": "有限补给·分路劫救", "script": "res://chronicle/core/levels/level2_jiangzhou_rts.gd"},
	{"id": "level3", "title": "三打祝家庄", "sub": "扎营扩军·断援攻城", "script": "res://chronicle/core/levels/level3_zhujiazhuang_rts.gd"},
	{"id": "level4", "title": "大破连环马", "sub": "扎营练枪·断粮破骑", "script": "res://chronicle/core/levels/level4_lianhuanma_rts.gd"},
	{"id": "level5", "title": "三败高太尉", "sub": "经营水寨·水陆协同", "script": "res://chronicle/core/levels/level5_gao_rts.gd"},
	{"id": "level6", "title": "大闹野猪林", "sub": "花和尚禅杖·救林冲", "script": "res://chronicle/core/levels/level6_yezhulin.gd"},
	{"id": "level7", "title": "醉打蒋门神", "sub": "择酒练步·诱招反击", "script": "res://chronicle/core/levels/level7_kuaihuolin_short.gd"},
	{"id": "level8", "title": "智取大名府", "sub": "城外经营·翠云楼火号", "script": "res://chronicle/core/levels/level8_daming_rts.gd"},
]

const Tactics := preload("res://chronicle/core/campaign_tactics.gd")
const STORY_ORDER := ["level6", "level1", "level7", "level2", "level3", "level4", "level8", "level5"]

const SAVE_PATH := "user://chronicle_profile.cfg"
const Profile=preload("res://chronicle/archive/profile.gd")
const SAVE_SCHEMA := Profile.VERSION
const WriteGate=preload("res://chronicle/archive/write_gate.gd")
const Ledger=preload("res://chronicle/archive/ledger.gd")
var _disk_stamp:=""
var _observed:Dictionary={}
var _stored_options:Dictionary={}
var _pending_results:Array[Dictionary]=[]

const SKIRMISH_SCRIPT := "res://chronicle/core/levels/skirmish.gd"
const SKIRMISH_AI_SCRIPT := "res://chronicle/core/levels/skirmish_ai.gd"
const CUSTOM_DEFENSE_SCRIPT := "res://chronicle/core/levels/custom_defense.gd"
const SCENARIO_SCRIPT := "res://chronicle/core/levels/scenario.gd"
const PREFERENCE_KEYS := ["ai_difficulty", "campaign_difficulty", "victory_mode", "scale_on",
	"enemy_mult", "hero_mult", "hero_mult_touched", "defense_rand_waves", "defense_interval", "support_preferences"]
var current := 0
var unlocked := 1
var records: Dictionary = {} # stable level id -> best base clear / same-run original-story result
var skirmish := false       # 启动自由「遭遇战」模式而非战役关卡
var skirmish_ai := false    # 启动「AI 对战」1v1 模式
var custom_defense := false # 启动「自定义据守」模式（用 custom_config）
var custom_config := {}     # 自定义据守的配置（编辑器产出 / 存档读入）
var scenario := false       # 启动「数据驱动自定义关卡」（用 scenario_data，见 scenario.gd）
var scenario_data := {}     # 本作内置关卡、本地只读 JSON 或战局快照中已校验的数据
var ai_difficulty := "normal"   # AI 对战难度：easy / normal / hard
const CAMPAIGN_DIFFICULTIES := ["easy", "normal", "hard"]
var support_preferences: Dictionary = {}
var campaign_difficulty := "normal"  # 战役三档难度：easy 简单 / normal 普通 / hard 困难
var victory_mode := "conquest"  # 1v1 胜利条件：conquest 征服 / regicide 斩首
var defense_waves := 30         # 驻守战波数：20 速战 / 30 经典 / 60 史诗
var defense_hero_cap := 4       # 驻守战英雄上限（60 关放宽到 6 员）
# 自定义随机波次：任意波数 + 每波固定间隔秒数；每波随机敌军(数量随波次增长)、受敌方倍率影响
var defense_random := false     # 是否走「随机波次」模式（与三档预设互斥，按下随机开战时置真）
var defense_rand_waves := 30    # 随机模式波数(1~999)
var defense_interval := 25.0    # 每波之前的间隔秒数(1~600)
var ai_friendly := false        # 驻守战「AI友好模式」：全自动（全员托管 + 自动镜头）。与倍率无关、独立开关。
var ai_friendly_mult := 3.0     # 旧字段·保留兼容（敌方数量倍率现走 enemy_mult）
# 「改变倍率」：独立于 AI友好。开后 敌方倍率(放大敌人) + 英雄倍率(放大你方英雄) 生效。
var scale_on := false           # 是否改变倍率
var enemy_mult := 2.0           # 敌方倍率(1~5)：小兵 数量×e、血×(1+(e-1)/3)、攻×(1+(e-1)/4)；大将只乘血/攻
var hero_mult := 2.0            # 英雄倍率(1~3)：你方英雄 范围/CD/伤害/血量按 n 放大；默认=敌方倍率(封顶3)
var hero_mult_touched := false  # 玩家是否手动改过英雄倍率（改过后不再自动跟随敌方倍率）


## 敌方倍率改动 → 英雄倍率默认跟随(=敌方，封顶3)，直到玩家手动改过英雄倍率才脱钩。
func set_enemy_mult(v: float) -> void:
	enemy_mult = clampf(v, 1.0, 5.0)
	if not hero_mult_touched:
		hero_mult = clampf(enemy_mult, 1.0, 3.0)


static func normalize_campaign_difficulty(value: String) -> String:
	var clean := value.strip_edges().to_lower()
	return clean if clean in CAMPAIGN_DIFFICULTIES else "normal"


static func lower_campaign_difficulty(value: String) -> String:
	match normalize_campaign_difficulty(value):
		"hard": return "normal"
		"normal": return "easy"
		_: return ""


static func campaign_difficulty_label(value: String) -> String:
	match normalize_campaign_difficulty(value):
		"easy": return "简单"
		"hard": return "困难"
		_: return "普通"


func set_hero_mult(v: float) -> void:
	hero_mult = clampf(v, 1.0, 3.0)
	hero_mult_touched = true


func implemented(i: int) -> bool:
	return i >= 0 and i < LEVELS.size() and ResourceLoader.exists(LEVELS[i]["script"])


func is_unlocked(i: int) -> bool:
	# 全部关卡从一开始即可选择（不再按通关进度逐关解锁）
	return implemented(i)


func make_level() -> LevelBase:
	if scenario and not scenario_data.is_empty() and ResourceLoader.exists(SCENARIO_SCRIPT):
		var s = load(SCENARIO_SCRIPT).new()
		s.data = scenario_data
		return s
	if custom_defense and not custom_config.is_empty() and ResourceLoader.exists(CUSTOM_DEFENSE_SCRIPT):
		return load(CUSTOM_DEFENSE_SCRIPT).new()
	if skirmish_ai and ResourceLoader.exists(SKIRMISH_AI_SCRIPT):
		return load(SKIRMISH_AI_SCRIPT).new()
	if skirmish and ResourceLoader.exists(SKIRMISH_SCRIPT):
		return load(SKIRMISH_SCRIPT).new()
	var path: String = LEVELS[current]["script"]
	return load(path).new()
func has_next() -> bool:
	return next_index() >= 0 and implemented(next_index())


func on_level_won(result: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	if context.get("mode", "custom") != "campaign":
		return {"accepted":false,"new_story_seal":false}
	var level_id := String(context.get("level_id", ""))
	var index := index_for_id(level_id)
	if index < 0:
		return {"accepted":false,"new_story_seal":false}
	unlocked = maxi(unlocked, index + 2)
	if result.is_empty():
		result = {"core_cleared":true,"story_complete":false,"story_done":0,"story_total":0,
			"done_ids":[],"contract_version":1}
	return record_level_result(level_id, result)


func record_level_result(level_id: String, result: Dictionary) -> Dictionary:
	if index_for_id(level_id) < 0 or not bool(result.get("core_cleared", false)):
		return {"accepted":false,"new_story_seal":false}
	var old: Dictionary = _normalize_record(records.get(level_id, {}), level_id)
	var record := old.duplicate(true)
	var was_story_complete := bool(old.story_complete)
	var run_total := maxi(0, int(result.get("story_total", 0)))
	var run_done := clampi(int(result.get("story_done", 0)), 0, run_total)
	var run_complete := bool(result.get("story_complete", false)) and run_total > 0 and run_done == run_total
	var run_ids := _string_ids(result.get("done_ids", []))
	record.cleared = true
	Tactics.credit_victory(level_id, record, result)
	record.story_complete = was_story_complete or run_complete
	record.contract_version = maxi(int(old.contract_version), maxi(1, int(result.get("contract_version", 1))))
	# Keep the exact goal set from one best run. Never union separate runs: doing so
	# could fabricate an original-story completion that never happened in one battle.
	if run_done > int(old.best_done) or (int(old.story_total) == 0 and run_total > 0) or (run_complete and not was_story_complete):
		record.best_done = run_done
		record.story_total = run_total
		record.best_goal_ids = run_ids
		Tactics.set_best_version(record, int(result.get("contract_version", 1)))
	else:
		Tactics.set_best_version(record, Tactics.best_version(old))
	if level_id == "level2" and is_jiangzhou_rescue(run_ids):
		record["jiangzhou_rescue_memory"] = true
	records[level_id] = _normalize_record(record, level_id)
	_save()
	var response: Dictionary = records[level_id].duplicate(true)
	response.accepted = true
	response.new_story_seal = run_complete and not was_story_complete
	return response


func level_record(level_id: String) -> Dictionary:
	return _normalize_record(records.get(level_id, {}), level_id).duplicate(true)


static func is_jiangzhou_rescue(goal_ids: Variant) -> bool:
	return typeof(goal_ids) in [TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY] \
		and goal_ids.has("bailong_meeting") and goal_ids.has("named_survive")


static func has_jiangzhou_rescue_record(record: Dictionary) -> bool:
	var cleared: Variant = record.get("cleared", false)
	var remembered: Variant = record.get("jiangzhou_rescue_memory", false)
	return cleared is bool and cleared and ((remembered is bool and remembered) \
		or is_jiangzhou_rescue(record.get("best_goal_ids", [])))


func has_story_seal(level_id: String) -> bool:
	return bool(level_record(level_id).story_complete)


func _empty_record() -> Dictionary:
	return {"cleared":false,"story_complete":false,"best_done":0,"story_total":0,
		"best_goal_ids":[],"contract_version":1}


func _normalize_record(raw_value: Variant, level_id := "") -> Dictionary:
	var out := _empty_record()
	if not raw_value is Dictionary:
		return out
	var raw: Dictionary = raw_value
	out.cleared = bool(raw.get("cleared", false))
	out.story_complete = bool(raw.get("story_complete", false))
	out.best_done = maxi(0, int(raw.get("best_done", 0)))
	out.story_total = maxi(out.best_done, int(raw.get("story_total", raw.get("best_total", 0))))
	out.best_goal_ids = _string_ids(raw.get("best_goal_ids", []))
	out.contract_version = maxi(1, int(raw.get("contract_version", 1)))
	Tactics.inherit_record(level_id, out, raw)
	if level_id == "level2" and has_jiangzhou_rescue_record(raw):
		out["jiangzhou_rescue_memory"] = true
	return out


func _string_ids(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array or value is PackedStringArray:
		for item in value:
			var goal_id := String(item).strip_edges()
			if goal_id != "" and not out.has(goal_id): out.append(goal_id)
	return out


func _normalized_records(raw_value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw_value is Dictionary:
		return out
	var raw: Dictionary = raw_value
	for info in LEVELS:
		var level_id := String(info.id)
		if raw.has(level_id):
			out[level_id] = _normalize_record(raw[level_id], level_id)
	return out


func remembered_support(level_id: String) -> String:
	var key := level_id
	var value: Variant = support_preferences.get(key)
	return value if value is String else ""


func remember_support(level_id: String, tactic: String) -> void:
	if tactic not in Tactics.options(level_id, records) or tactic == remembered_support(level_id): return
	support_preferences[level_id] = tactic
	save_prefs(true)

func index_for_id(level_id: String) -> int:
	for i in range(LEVELS.size()):
		if LEVELS[i].id == level_id:
			return i
	return -1

func story_indices() -> Array:
	var out: Array = []
	for level_id in STORY_ORDER:
		out.append(index_for_id(level_id))
	return out

func story_number(index: int) -> int:
	return STORY_ORDER.find(LEVELS[index].id) + 1

func next_index() -> int:
	var order := story_number(current)
	return index_for_id(STORY_ORDER[order]) if order < STORY_ORDER.size() else -1


var rts_training_intel:=false
var local_medals:Dictionary={}
var last_level:="level6"
var last_launch:Dictionary={}
const DefenseSortie=preload("res://chronicle/defense/sortie.gd")
var last_defense:Dictionary={}
var defense_choices:Dictionary={}
var defaults:Dictionary={}
const MODES:=["skirmish","skirmish_ai","custom_defense","scenario"]
const RUN_PREFS:=["ai_difficulty","campaign_difficulty","victory_mode","scale_on","enemy_mult","hero_mult","hero_mult_touched","defense_waves","defense_hero_cap","defense_random","defense_rand_waves","defense_interval","ai_friendly","rts_training_intel"]

func _ready()->void:
	defaults=preferences()
	defense_choices=DefenseSortie.defaults({},defaults.merged({"id":"skirmish","auto_camera":false,"reveal_map":false,"defense_rotation":true}))
	_disk_stamp=Profile.stamp(SAVE_PATH)
	_observed=_values()
	var cfg:=Profile.recover(SAVE_PATH)
	if not cfg:
		return
	var results:Variant=cfg.get_value("play","records",{})
	if results is Dictionary: records=_normalized_records(results)
	var support:Variant=cfg.get_value("play","support",{})
	if support is Dictionary: support_preferences=support
	last_level=String(cfg.get_value("play","last","level6"))
	if index_for_id(last_level)<0:last_level="level6"
	var earned:Variant=cfg.get_value("play","medals",{})
	if earned is Dictionary:local_medals=earned
	var p:Variant=cfg.get_value("play","options",{})
	if p is Dictionary:
		_apply(p)
		defense_choices=DefenseSortie.defaults(defense_choices,preferences().merged({"id":"skirmish"}))
	var choices:Variant=cfg.get_value("play","defense",{})
	if choices is Dictionary:
		for k in DefenseSortie.PREFS:
			if choices.has(k) and typeof(choices[k])==typeof(defense_choices.get(k)):
				defense_choices[k]=choices[k]
	var previous:Variant=cfg.get_value("play","last_defense",{})
	if previous is Dictionary and DefenseSortie.active(previous):
		if previous.id=="skirmish" or (previous.get("custom_config") is Dictionary and not previous.custom_config.is_empty()):
			last_defense=DefenseSortie.remember(previous)
	_observed=_values()

func menu_preferences()->Dictionary:
	return preferences().merged(defense_choices,true)

func preferences()->Dictionary:
	var p:={}
	for key in RUN_PREFS:
		p[key]=get(key)
	return p

func _apply(p:Dictionary)->void:
	for key in RUN_PREFS:
		if p.has(key) and typeof(get(key))==typeof(p[key]):
			set(key,p[key])
		elif p.has(key) and (p[key] is float or p[key] is int):
			if get(key) is float:set(key,float(p[key]))
			if get(key) is int:set(key,int(p[key]))
	ai_difficulty=normalize_campaign_difficulty(ai_difficulty)
	campaign_difficulty=normalize_campaign_difficulty(campaign_difficulty)
	if victory_mode!="regicide":victory_mode="conquest"
	defense_waves=clampi(defense_waves,1,999)
	defense_rand_waves=clampi(defense_rand_waves,1,999)
	defense_interval=clampf(defense_interval,1.,600.)
	enemy_mult=clampf(enemy_mult,1.,5.)
	hero_mult=clampf(hero_mult,1.,3.)

func configure(request:Dictionary,persist:=true)->bool:
	var key:=String(request.get("id",""))
	var i:=index_for_id(key)
	if i<0 and key not in MODES:return false
	if key=="custom_defense":
		if not request.get("custom_config") is Dictionary or request.custom_config.is_empty():return false
		request=request.duplicate(true)
		if DefenseSortie.trial(request.custom_config):
			request.custom_config=DefenseSortie.TRIALS.twin_shoals_config()
			request.fixed_scale=true
		else:
			var design=load("res://chronicle/core/custom_config.gd")
			var checked:Dictionary=design.prepare(request.custom_config)
			if not checked.ok or not design.deployment_error(checked.config).is_empty():return false
			request.custom_config=checked.config
			request.fixed_scale=false
	if key=="scenario":
		# A restored run owns its full data. It never reopens a local file by name.
		var prepared:Dictionary=load("res://chronicle/scenarios/schema.gd").prepare(request.get("scenario_data"))
		if prepared.is_empty():return false
		request=request.duplicate()
		request.scenario_data=prepared
	for mode in MODES:set(mode,key==mode)
	custom_config=request.get("custom_config",{}).duplicate(true)
	scenario_data=request.get("scenario_data",{}).duplicate(true)
	current=maxi(0,i)
	if i>=0:last_level=key
	_apply(request)
	ai_friendly=bool(request.get("ai_friendly",false)) and i<0
	var locked:bool=bool(request.get("fixed_scale",false)) or (custom_defense and bool(custom_config.get("fixed_scale",false)))
	scale_on=bool(request.get("scale_on",false)) and DefenseSortie.active(request) and not locked
	if locked:
		enemy_mult=1.
		hero_mult=1.
	rts_training_intel=bool(request.get("rts_training_intel",false)) and skirmish_ai
	set_meta("rts_training_intel",rts_training_intel)
	if skirmish:
		defense_random=bool(request.get("defense_random",false))
		if defense_random:defense_waves=defense_rand_waves
		elif defense_waves not in [20,30,60]:defense_waves=30
		defense_hero_cap=6 if defense_random or defense_waves==60 else 4
	var battle_prefs:=preferences()
	last_launch=request.duplicate(true)
	last_launch.merge(battle_prefs,true)
	if DefenseSortie.active(last_launch):
		var micro:=3 if ai_friendly else clampi(int(request.get("auto_micro_level",Settings.manual_micro_level)),0,2)
		last_launch.reveal_map=request.get("reveal_map",false) is bool and request.get("reveal_map",false)
		last_launch.auto_micro_level=micro
		last_launch.auto_camera=bool(request.get("auto_camera",ai_friendly)) and (ai_friendly or micro>0)
		last_launch.fixed_scale=locked
	if persist:confirm_launch()
	return true

func confirm_launch()->void:
	if DefenseSortie.active(last_launch):
		defense_choices=DefenseSortie.defaults(defense_choices,last_launch)
		last_defense=DefenseSortie.remember(last_launch)
	_save()

func save_prefs(_soon:=false)->bool:
	return _save()

# Commit a terminal event exactly once, even if the same in-memory
# profile is saved multiple times after a failed disk write.
func record_finish(info:Dictionary,session:String,prepare_report:=Callable())->bool:
	var entry:={"info":info.duplicate(true),"session":session,"finished":Time.get_unix_time_from_system()}
	Ledger.post(local_medals,entry)
	_pending_results.append(entry)
	return _save(prepare_report)

func _values()->Dictionary:
	return {"records":records,"support":support_preferences,"options":preferences(),
		"defense":defense_choices,"last_defense":last_defense,"last":last_level}.duplicate(true)

func _save(prepare_report:=Callable())->bool:
	if not WriteGate.claim(SAVE_PATH):return false
	var ok:=_write_locked(prepare_report)
	WriteGate.release(SAVE_PATH)
	return ok

func _write_locked(prepare_report:=Callable())->bool:
	var stamp:=Profile.stamp(SAVE_PATH)
	var local:=_values()
	var merged:=local.duplicate(true)
	var book:=local_medals
	# Do not change a running battle when another window changes options.
	# Carry those disk values across later local saves until edited here.
	var prior_options:Dictionary=_observed.get("options",{})
	for field in _stored_options:
		if local.options.get(field)==prior_options.get(field):
			merged.options[field]=_stored_options[field]
	# Another window may have completed a game while this one was open.
	# Preserve its receipts, replay only our uncommitted events, and retain
	# unrelated records/preferences. An older window may still write v2.
	if stamp!=_disk_stamp:
		var disk:=Profile.read(SAVE_PATH)
		if disk:
			book=disk.get_value("play","medals").duplicate(true)
			for entry in _pending_results:Ledger.post(book,entry)
			for key in ["records","support","options","defense"]:
				var prior:Dictionary=_observed.get(key,{})
				var other:Dictionary=disk.get_value("play",key,{})
				for field in other:
					if local[key].get(field)==prior.get(field):
						merged[key][field]=other[field]
			for key in ["last_defense","last"]:
				if local[key]==_observed.get(key) and disk.has_section_key("play",key):
					merged[key]=disk.get_value("play",key)
	# The writer receives its own values. Never let the worker access the
	# live ledger, UI, preferences or lock table, even for a read.
	var detached:=prepare_report.is_valid()
	var contents:=merged.duplicate(true) if detached else merged
	var file:=ConfigFile.new()
	file.set_value("play","version",SAVE_SCHEMA)
	for key in contents:file.set_value("play",key,contents[key])
	file.set_value("play","medals",book.duplicate(true) if detached else book)
	if not _publish(file,stamp,prepare_report):return false
	_pending_results.clear()
	local_medals=book
	_stored_options=merged.options.duplicate(true)
	records=merged.records
	support_preferences=merged.support
	last_defense=merged.last_defense
	last_level=merged.last
	defense_choices=merged.defense
	_disk_stamp=Profile.stamp(SAVE_PATH)
	_observed=_values()
	return true

func _publish(file:ConfigFile,stamp:String,prepare_report:Callable)->bool:
	# Stay in this call, with the gate held, until the exact same verified
	# writer finishes. Only the hidden report is assembled in parallel.
	if prepare_report.is_valid():
		var worker:=Thread.new()
		if worker.start(Profile.write.bind(SAVE_PATH,file,stamp))==OK:
			prepare_report.call()
			return worker.wait_to_finish()==true
	return Profile.write(SAVE_PATH,file,stamp)
