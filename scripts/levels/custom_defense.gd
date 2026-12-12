extends "res://scripts/levels/skirmish.gd"
## 自定义据守战：继承据守关卡，按 Campaign.custom_config 覆盖经济/波次/单位与技能数值。
## 地图/部署/出兵口/敌将自动学技能(_arm_boss) 全部继承据守本体。

const Trials := preload("res://scripts/trial_challenges.gd")

var _cfg: Dictionary = {}


func _init() -> void:
	if Campaign.custom_config is Dictionary:
		_cfg = Campaign.custom_config
	# Reuse the exact fixed schedule for scouting. A workshop file may reuse
	# the same id, so don't opt in based on the name alone.
	if _cfg.get("trial_id") == Trials.TWIN_SHOALS_ID \
			and _cfg.get("waves") is Array and _cfg.waves == Trials.twin_shoals_config().waves:
		_wavelist_cache = _cfg.waves


func has_trial_forecast() -> bool:
	return not _wavelist_cache.is_empty()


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
	if OS.get_name() == "Windows":
		message += " " + Localize.text("双击士兵选中同类，右键调防。")
	return message


func intro_lines() -> Array:
	var custom_intro := String(_cfg.get("intro_text", ""))
	if not custom_intro.is_empty():
		return [{"who": "军令", "key": "narrator", "text": Localize.text(custom_intro)}]
	return [{"who": "军令", "key": "narrator",
		"text": Localize.format_text("【自定义据守】%s——守住聚义厅，击退所有来犯的官军！", String(_cfg.get("name", "")), false)}]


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
func _group_rank(g) -> int:
	return int(g[3]) if (g is Array and g.size() > 3) else 2


## 部署前把单位/技能数值覆盖合并进本场 _defs/_abilities（借 battle 的每场深拷贝缝，全局生效）。
func _apply_overrides(b) -> void:
	if not _cfg.is_empty():
		CustomConfig.apply_overrides(_cfg, b._defs, b._abilities)
